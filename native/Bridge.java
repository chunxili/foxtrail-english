package org.chunxili.foxtrail;
import android.app.*;
import android.content.*;
import android.graphics.*;
import android.os.*;
import android.speech.*;
import android.speech.tts.TextToSpeech;
import android.provider.MediaStore;
import java.io.*;
import java.util.*;
import com.googlecode.tesseract.android.TessBaseAPI;

public class Bridge extends Fragment {
    static volatile String output="";
    static volatile TextToSpeech voice;
    static volatile boolean ready=false;
    static String report;
    public static String poll(){String s=output;output="";return s;}
    public static void init(Activity a){
        a.runOnUiThread(()->{
            if(a.getFragmentManager().findFragmentByTag("trail")==null)
                a.getFragmentManager().beginTransaction().add(new Bridge(),"trail").commitAllowingStateLoss();
            voice=new TextToSpeech(a.getApplicationContext(),status->ready=status==TextToSpeech.SUCCESS);
        });
    }
    public static boolean speak(String text,String locale,float speed){
        if(!ready)return false;
        Locale target=Locale.forLanguageTag(locale);
        Set<android.speech.tts.Voice> voices=voice.getVoices();
        if(voices==null)return false;
        for(int pass=0;pass<2;pass++)for(android.speech.tts.Voice v:voices){
            Locale l=v.getLocale();
            if(v.isNetworkConnectionRequired()||!l.getLanguage().equals(target.getLanguage()))continue;
            if(pass==0&&!l.getCountry().equals(target.getCountry()))continue;
            if(voice.setVoice(v)!=TextToSpeech.SUCCESS)continue;
            voice.setSpeechRate(speed);
            return voice.speak(text,TextToSpeech.QUEUE_FLUSH,null,"fox")==TextToSpeech.SUCCESS;
        }
        return false;
    }
    public static void open(Activity a,String kind,String data){
        a.runOnUiThread(()->{
            Bridge b=(Bridge)a.getFragmentManager().findFragmentByTag("trail");
            if(b==null){output="!请稍后再试";return;}
            try{
                if(kind.equals("mic")){b.listen(data);return;}
                Intent i=new Intent(Intent.ACTION_OPEN_DOCUMENT);
                i.addCategory(Intent.CATEGORY_OPENABLE);
                int id=1;
                if(kind.equals("camera")){i=new Intent(MediaStore.ACTION_IMAGE_CAPTURE);id=2;}
                else if(kind.equals("image"))i.setType("image/*");
                else if(kind.equals("csv")){i.setType("*/*");id=3;}
                else {report=data;i.setAction(Intent.ACTION_CREATE_DOCUMENT);i.setType("text/csv");i.putExtra(Intent.EXTRA_TITLE,"FoxTrail.csv");id=4;}
                b.startActivityForResult(i,id);
            }catch(Exception e){output="!设备不支持该功能";}
        });
    }
    public void onActivityResult(int id,int result,Intent data){
        if(result!=Activity.RESULT_OK||data==null){output="!已取消";return;}
        Context ctx=getActivity().getApplicationContext();
        new Thread(()->{
            try{
                ContentResolver cr=ctx.getContentResolver();
                if(id==4){
                    try(OutputStream out=cr.openOutputStream(data.getData(),"wt")){out.write(("\ufeff"+report).getBytes("UTF-8"));}
                    output="!报告已保存";return;
                }
                if(id==3){
                    try(BufferedInputStream src=new BufferedInputStream(cr.openInputStream(data.getData()))){
                        src.mark(4);int magic=src.read()*256+src.read();src.reset();
                        if(magic==0x504b){output="csv:"+table(src);return;}
                        BufferedReader r=new BufferedReader(new InputStreamReader(src,"UTF-8"));
                        StringBuilder text=new StringBuilder();String line;
                        while((line=r.readLine())!=null&&text.length()<32000)text.append(line).append("\n");
                        output="csv:"+text;
                    }return;
                }
                Bitmap image;
                if(id==2){
                    Bitmap small=(Bitmap)data.getExtras().get("data");
                    image=Bitmap.createScaledBitmap(small,small.getWidth()*4,small.getHeight()*4,true);
                }else{
                    BitmapFactory.Options opts=new BitmapFactory.Options();
                    opts.inJustDecodeBounds=true;
                    try(InputStream in=cr.openInputStream(data.getData())){BitmapFactory.decodeStream(in,null,opts);}
                    opts.inJustDecodeBounds=false;opts.inSampleSize=Math.max(1,Math.max(opts.outWidth,opts.outHeight)/2000);
                    try(InputStream in=cr.openInputStream(data.getData())){image=BitmapFactory.decodeStream(in,null,opts);}
                }
                File path=new File(ctx.getFilesDir(),"tessdata");path.mkdirs();
                File model=new File(path,"eng.traineddata");
                if(model.length()!=21876550)try(InputStream in=ctx.getAssets().open("eng.traineddata");OutputStream out=new FileOutputStream(model)){
                    byte[] buf=new byte[32768]; int n;while((n=in.read(buf))>0)out.write(buf,0,n);
                }
                TessBaseAPI api=new TessBaseAPI();
                try{
                    if(image==null)throw new IOException();if(!api.init(path.getParent()+"/","eng"))throw new IOException();
                    api.setImage(image);output="ocr:"+api.getUTF8Text();
                }finally{api.end();}
            }catch(Throwable e){output="!读取失败，请换一张清晰照片或 UTF-8 表格";}
        }).start();
    }
    // XLSX import: two text columns from the first worksheet, no formula execution.
    static String table(InputStream input)throws Exception {
        java.util.zip.ZipInputStream zip=new java.util.zip.ZipInputStream(input);
        java.util.zip.ZipEntry entry;
        byte[] buffer=new byte[8192],strings=null,sheet=null;
        int budget=8388608,entries=0;
        while((entry=zip.getNextEntry())!=null){
            if(++entries>1000)throw new IOException();
            String name=entry.getName();
            boolean shared=name.equals("xl/sharedStrings.xml"),first=name.equals("xl/worksheets/sheet1.xml");
            ByteArrayOutputStream data=new ByteArrayOutputStream();
            int n;
            while((n=zip.read(buffer))>0){
                if((budget-=n)<0)throw new IOException();
                if(shared||first)data.write(buffer,0,n);
            }
            if(shared)strings=data.toByteArray();
            if(first)sheet=data.toByteArray();
        }
        if(sheet==null)throw new IOException();
        ArrayList<String> dictionary=new ArrayList<>();
        StringBuilder out=new StringBuilder();
        for(byte[] xml:new byte[][]{strings,sheet}){
            if(xml==null)continue;
            org.xmlpull.v1.XmlPullParser parser=android.util.Xml.newPullParser();
            parser.setInput(new ByteArrayInputStream(xml),"UTF-8");
            boolean shared=xml==strings;
            String type="",col="",a="",b="",word="";
            for(int e=parser.getEventType();e!=1;e=parser.next()){
                String key=parser.getName();
                if(e==2){
                    if("si".equals(key))word="";
                    if("row".equals(key)){a="";b="";}
                    if("c".equals(key)){
                        type=parser.getAttributeValue(null,"t");
                        col=String.valueOf(parser.getAttributeValue(null,"r")).replaceAll("[0-9]","");
                    }
                    if("v".equals(key)||"t".equals(key)){
                        String text=parser.nextText();
                        if(shared)word+=text;
                        else{
                            if("s".equals(type))text=dictionary.get(Integer.parseInt(text));
                            if("A".equals(col))a=text;
                            if("B".equals(col))b=text;
                        }
                    }
                }
                if(e==3){
                    if("si".equals(key))dictionary.add(word);
                    if("row".equals(key)&&!a.isEmpty()&&!b.isEmpty())out.append(a).append(",").append(b).append("\n");
                }
            }
        }
        return out.toString();
    }

    void listen(String lang){
        Activity a=getActivity();
        if(Build.VERSION.SDK_INT<31||!SpeechRecognizer.isOnDeviceRecognitionAvailable(a)){output="!需要 Android 12+ 和设备端英语识别服务";return;}
        if(a.checkSelfPermission("android.permission.RECORD_AUDIO")!=0){
            requestPermissions(new String[]{"android.permission.RECORD_AUDIO"},42);output="!授权后再次点击跟读";return;
        }
        if(voice!=null)voice.stop();
        SpeechRecognizer rec=SpeechRecognizer.createOnDeviceSpeechRecognizer(a);
        rec.setRecognitionListener(new RecognitionListener(){
            public void onReadyForSpeech(Bundle b){}
            public void onBeginningOfSpeech(){}
            public void onRmsChanged(float n){}
            public void onBufferReceived(byte[] b){}
            public void onEndOfSpeech(){}
            public void onError(int e){output="!未识别，请检查离线英语语音包并重试";rec.destroy();}
            public void onResults(Bundle b){
                ArrayList<String> words=b.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION);
                output=words==null||words.isEmpty()?"!请重试":"heard:"+words.get(0);
                rec.destroy();
            }
            public void onPartialResults(Bundle b){}
            public void onEvent(int i,Bundle b){}
        });
        rec.startListening(new Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).putExtra(RecognizerIntent.EXTRA_LANGUAGE,lang).putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL,RecognizerIntent.LANGUAGE_MODEL_FREE_FORM));
    }
}
