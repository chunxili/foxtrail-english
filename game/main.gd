extends Node3D
const World=preload("res://world.gd")
const Data=preload("res://progress.gd")
const Sound=preload("res://sound.gd")
const DB=preload("res://words.gd")
const INK="113543"
const GOLD="ffcc57"
const MINT="6ee7c2"
const WHITE="fff8e7"
const RED="ff927f"
const ITEMS=["生命果","护盾","羽毛","沙漏"]
const MODES=["冒险","无限","错题","自选"]
var world=World.new()
var store=Data.new()
var audio=Sound.new()
var ui=Control.new()
var p:Dictionary
var font=SystemFont.new()
var page=""
var state=""
var paused_state=""
var parent_ok=false
var map=0
var mode=0
var lv=0
var pool=[]
var bag=[]
var errors=[]
var count=0
var good=0
var wrong=0
var hp=6
var lives=2
var chain=0
var speed=1.0
var boost=0.0
var guard=false
var distance=0.0
var wait=0.0
var pulse=0.0
var elapsed=0.0
var answer_time=0.0
var duration=0.0
var total=10
var earned=0
var q=""
var kind=0
var ans=[]
var revival=0
var revive_word=""
var touch=-1
var start=Vector2.ZERO
var prior_lane=0.0
var vertical_drag=false
var tilt=0.0
var baseline=0.0
var tx=0.0
var x=0.0
var y=0.0
var vy=0.0
var slide=0.0
var objects=[]
var gates=[]
var boards=[]
var hud
var score
var speed_label
var msg
var progress
var timer
var status_text
var title_text
var card
var session=0
var seconds=0.0
var current=""
var custom_box
var notice
var native_mode=""
var screen_h=960.0
var boss
var sound_feedback=""
var feedback_delay=0.0
var test=false
var fork=false
var buzzed=false
var result=0
var sprint=0.0
var side_speed=0.0
var steer_velocity=0.0
var snap=0
var assist=0.0
var action=""
var section_length=34.0
var trail
var planned_curve=0.0
var immunity=0.0
var has_motion=false
var extra_life=false

func _ready():
 get_tree().quit_on_go_back=false
 randomize()
 test="--test" in OS.get_cmdline_user_args()
 store.init("user://test.json" if test else "user://trail1.json")
 p=store.p
 world.calm=p.calm
 map=int(min(5,p.level/6))
 font.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","Droid Sans Fallback","sans-serif"])
 add_child(world)
 add_child(audio)
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(ui)
 ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
 get_viewport().size_changed.connect(layout)
 layout()
 home()


func layout():
 var size=get_viewport().get_visible_rect().size
 var k=min(size.x/480.0,size.y/900.0)
 screen_h=size.y/k
 ui.scale=Vector2(k,k)
 ui.position=Vector2((size.x-480*k)*0.5,0)
 ui.size=Vector2(480,screen_h)

func skin(color,r=18,border="00000000"):
 var b=StyleBoxFlat.new()
 b.bg_color=Color(color)
 b.set_corner_radius_all(r)
 b.set_border_width_all(2)
 b.border_color=Color(border)
 b.shadow_size=5
 b.shadow_color=Color("071b302a")
 b.shadow_offset=Vector2(0,4)
 return b

func place(n,a,b,w,h,parent=null):
 if parent==null:parent=ui
 parent.add_child(n)
 n.position=Vector2(a,b)
 n.size=Vector2(w,h)
 n.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return n

func box(a,b,w,h,color,r=20,parent=null):
 var panel=place(Panel.new(),a,b,w,h,parent)
 panel.add_theme_stylebox_override("panel",skin(color,r))
 return panel

func label(text,a,b,w,h,sz=22,col=WHITE,parent=null):
 var l=place(Label.new(),a,b,w,h,parent)
 l.text=text
 l.add_theme_font_override("font",font)
 l.add_theme_font_size_override("font_size",sz)
 l.add_theme_color_override("font_color",Color(col))
 l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 l.clip_text=true
 return l

func btn(text,a,b,w,h,fn,color=WHITE,sz=21,parent=null):
 var n=place(Button.new(),a,b,w,h,parent)
 n.mouse_filter=Control.MOUSE_FILTER_STOP
 n.focus_mode=Control.FOCUS_NONE
 n.text=text
 n.add_theme_font_override("font",font)
 n.add_theme_font_size_override("font_size",sz)
 n.add_theme_color_override("font_color",Color(INK))
 n.add_theme_color_override("font_hover_color",Color(INK))
 n.add_theme_color_override("font_pressed_color",Color(INK))
 n.add_theme_stylebox_override("normal",skin(color,17))
 n.add_theme_stylebox_override("hover",skin(color,17))
 n.add_theme_stylebox_override("pressed",skin(MINT,17))
 n.pressed.connect(fn,CONNECT_DEFERRED)
 return n

func picture(path,a,b,w,h,parent=null):
 var pic=place(TextureRect.new(),a,b,w,h,parent)
 pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 pic.texture=load(path)
 return pic

func clear(next):
 page=next
 touch=-1
 for child in ui.get_children():
  ui.remove_child(child)
  child.queue_free()
 notice=null

func menu(name,back=home):
 clear(name)
 box(0,0,480,screen_h,"082f40f5",0)
 btn("‹ 返回",23,39,95,48,back,MINT,18)
 label(name,125,35,324,56,26)
 notice=label("",10,screen_h-65,460,46,16,GOLD)

func home():
 cleanup()
 clear("home")
 feedback_delay=0.0
 state="home"
 parent_ok=false
 audio.enabled=p.music and not test
 world.calm=p.calm
 world.reset(map,int(p.hero),int(p.hat),p.pet,int(p.xp/3))
 box(23,42,216,51,"103744ed",25)
 label(data_name(),25,42,210,51,19)
 btn("家长",353,42,102,51,parent,MINT,19)
 var logo=label("小狐英语大冒险",0,123,480,79,52)
 logo.add_theme_constant_override("outline_size",14)
 logo.add_theme_color_override("font_outline_color",Color("114355"))
 logo.add_theme_color_override("font_color",Color("ffdb65"))
 box(104,217,272,46,"113543e8",23)
 label("世界 %02d   /   %s"%[map+1,World.NAMES[map]],104,217,272,46,19)
 var b=screen_h-267
 btn("开始冒险    ›",47,b,386,72,levels,GOLD,29)
 btn("无限挑战",47,b+86,186,55,launch.bind(1),MINT)
 btn("错题训练",247,b+86,186,55,launch.bind(2),MINT)
 for i in 4:
  btn(["词库","装扮","自选","设置"][i],47+i*99,b+155,89,52,[library,shop,custom,settings][i],WHITE,18)
 box(54,screen_h-52,372,35,"113543df")
 label("今日  %d / %d  词     ·     已掌握  %d  词"%[store.today().set.size(),p.goal,store.mastery()],50,screen_h-52,380,35,16)

func data_name():return "%s   ·   %d 金币"%[store.data.user,p.coins]

func levels():
 menu("冒险地图")
 label("世界 %02d    ·    %s"%[map+1,World.NAMES[map]],20,117,440,47,29,GOLD)
 for i in 6:
  btn(World.NAMES[i],26+i%3*145,189+int(i/3)*64,137,54,select_map.bind(i),GOLD if i==map else WHITE,19)
 for j in 6:
  var index=map*6+j
  var stars=int(p.stars.get(str(index),0))
  var text="守关挑战" if j==5 else "第 %02d 关"%(j+1)
  if index>p.level:text+="    ·    未解锁"
  else:text+="    ·    "+("★".repeat(stars)+"☆".repeat(3-stars))
  btn(text,43,346+j*69,394,57,try_level.bind(index),MINT if index<=p.level else "90a6ac")
 label("答对 6 题通关  ·  8 题两星  ·  全对三星",12,783,456,38,18)
 label(DB.BOOKS.keys()[int(p.book)],15,826,450,38,17,MINT)

func select_map(i):
 map=i
 levels()

func try_level(i):
 if i>p.level:notice.text="先挑战前面的关卡吧";return
 lv=i
 launch(0)

func basic_input(a,b,w,placeholder,secret=false):
 var field=place(LineEdit.new(),a,b,w,54)
 field.mouse_filter=Control.MOUSE_FILTER_STOP
 field.add_theme_font_override("font",font)
 field.add_theme_font_size_override("font_size",21)
 field.placeholder_text=placeholder
 field.secret=secret
 field.max_length=18
 return field

func cycle(key,values,refresh):
 var j=values.find(p[key])
 p[key]=values[(j+1)%values.size()]
 store.save()
 refresh.call()

func custom():
 menu("自选练习")
 label("不受地图进度限制  ·  不计冒险星级",20,116,440,42,19,MINT)
 btn("地图   "+World.NAMES[map],35,180,410,60,func():map=(map+1)%6;custom())
 btn("题量   %d 题"%p.length,35,255,410,60,cycle.bind("length",[5,10,20],custom))
 btn("跑速   "+["舒缓","标准","快速"][int(p.difficulty)],35,330,410,60,cycle.bind("difficulty",[0,1,2],custom))
 for i in 4:
  btn(["英语选中文","英语选图","中文选英语","听音选词"][i]+("   开" if p.types[i] else "   关"),35,420+i*66,410,53,toggle_type.bind(i),MINT if p.types[i] else WHITE)
 label("缺少配图或语音时会切换到文字题",10,700,460,41,18)
 btn("开始练习",35,768,410,67,launch.bind(3),GOLD)

func toggle_type(i):
 if p.types.count(true)>1 or not p.types[i]:p.types[i]=not p.types[i]
 store.save()
 custom()

func settings():
 menu("操控与声音")
 btn("灵敏度    "+["低","中","高"][int(p.sense)],36,145,408,60,cycle.bind("sense",[0,1,2],settings))
 btn("英语口音    "+("美式" if p.locale=="en-US" else "英式"),36,222,408,60,cycle.bind("locale",["en-US","en-GB"],settings))
 btn("朗读速度    "+str(p.speed)+" ×",36,299,408,60,cycle.bind("speed",[0.8,1.0,1.2],settings))
 btn("音乐与音效    "+("开" if p.music else "关"),36,376,408,60,cycle.bind("music",[true,false],settings))
 btn("试听",36,453,109,60,sample,MINT,19)
 btn("防眩晕   "+("开" if p.calm else "关"),155,453,161,60,cycle.bind("calm",[true,false],settings),GOLD,18)
 btn("震动 "+("开" if p.haptic and not p.calm else "关"),326,453,118,60,cycle.bind("haptic",[true,false],settings),WHITE,17)
 label("按住加速并左右拖动，松开恢复体感\n上滑跳跃，下滑滑铲，岔路左右选答案\n\n开局竖握手机，暂停可重新校准\n左右倾斜移动，回正时停在附近跑道\n\n内置英语音频，自定义词使用本机朗读\n跟读结果仅代表识别匹配度",15,524,450,263,18)
 btn("制作与许可",247,794,197,45,credits,WHITE,18)
 btn("反转左右   "+("开" if p.reverse_tilt else "关"),36,794,197,45,cycle.bind("reverse_tilt",[false,true],settings),MINT,18)

func credits():
 menu("制作与许可",settings)
 label("小狐英语大冒险  2.0.0\n\n3D 场景、角色和音乐由程序生成\n游戏引擎   Godot Engine 4.4.1\n图片题   Twemoji · CC BY 4.0\nTwitter, Inc. and other contributors\n英文语音   Kokoro 生成音频\n印刷英文识别   Tesseract / tess-two\n\n许可与教材选练来源见项目仓库\ngithub.com/chunxili/foxtrail-english",15,136,450,591,19,WHITE)
 btn("返回设置",47,748,386,59,settings,GOLD)

func sample():
 notice.text="正在试听" if say("adventure") else "请安装本机英语朗读音色"

func say(text):
 if test:return true
 return audio.speak(text,p.locale,p.speed)

func shop():
 menu("营地与背包")
 label("%d 金币   ·   %d 词已掌握"%[p.coins,store.mastery()],20,106,440,48,22,GOLD)
 var rows=["赤尾小狐","月光兔","条纹虎","湖蓝围巾","红色贝雷帽","星光王冠"]
 for i in 6:
  var cost=[0,450,880,0,200,500][i]
  var key=("h" if i<3 else "s")+str(i%3)
  var equipped=(p.hero if i<3 else p.hat)==i%3
  var txt=("使用中" if equipped else "换上") if key in p.owned else "%d 金币"%cost
  btn(rows[i]+"     "+txt,35,171+65*i,410,53,buy.bind(i,key,cost),MINT if equipped else WHITE)
 label("掌握 20 词送帽子，50 词送月光兔",10,570,460,39,18,GOLD)
 label(("蜜糖鸟  Lv.%d  ·  复习经验 %d"%[min(7,1+int(p.xp/3)),p.xp]) if p.pet else "首个世界通关可领养蜜糖鸟",0,620,480,54,20,MINT)
 for i in 4:
  label(ITEMS[i]+" × "+str(p.items[i]),35+(i%2)*205,700+int(i/2)*52,197,48,21)
 label("三星首次通关可获得道具宝箱",20,807,440,33,17)

func buy(i,key,cost):
 if key not in p.owned:
  if p.coins<cost:notice.text="金币不足，继续冒险吧";return
  p.coins-=cost
  p.owned.append(key)
 if i<3:p.hero=i
 else:p.hat=i-3
 store.save()
 shop()

func parent():
 if parent_ok:dashboard();return
 menu("家长入口")
 var first=store.data.pin.is_empty()
 label("设置家长口令" if first else "请输入家长口令",35,240,410,60,26)
 var pin=basic_input(49,337,382,"至少四位，仅保存在本机",true)
 var again=basic_input(49,414,382,"再输入一次",true)
 again.visible=first
 btn("确认",49,512,382,62,func():
  if pin.text.length()<4:notice.text="至少输入四位";return
  if first:
   if pin.text!=again.text:notice.text="两次输入不同";return
   store.data.salt=Crypto.new().generate_random_bytes(16).hex_encode()
   store.data.pin=(store.data.salt+pin.text).sha256_text()
   store.save()
  if store.data.pin!=(store.data.salt+pin.text).sha256_text():notice.text="口令不正确";return
  parent_ok=true
  dashboard()
 ,GOLD)
 label("仅用于防止误操作，请家长保管口令",18,625,444,50,17)

func dashboard():
 menu("家长中心")
 var t=store.today()
 label(store.data.user+"  ·  今日练习",0,115,480,40,23,GOLD)
 label("%d 分钟   /   %d 个词   /   正确率 %d%%"%[t.sec/60,t.set.size(),100*t.yes/max(1,t.n)],0,166,480,42)
 label("平均答题 %.1f 秒   ·   复习 %d 次   ·   掌握 %d 词"%[t.time/max(1,t.n),t.review,store.mastery()],0,213,480,35,17,MINT)
 var week=store.week()
 for i in 7:
  var v=week[i][1]
  var rate=int(100*v.yes/max(v.n,1))
  box(40+59*i,392-rate,40,rate+4,MINT,5)
  label((str(rate)+"%" if v.n else "—"),34+59*i,259-rate*0.0,52,30,15)
  label(week[i][0].substr(5),30+59*i,400,60,31,14)
 btn("每日游戏上限   %d 分钟"%p.limit,35,446,410,51,cycle.bind("limit",[15,30,45,60,90],dashboard))
 btn("每日目标   %d 个词"%p.goal,35,508,410,51,cycle.bind("goal",[5,10,20,30,40],dashboard))
 btn("达标后开放无限模式   "+("开" if p.gate else "关"),35,570,410,51,cycle.bind("gate",[true,false],dashboard))
 btn("切换孩子",35,636,197,51,next_profile,MINT)
 btn("导出周报",247,636,198,51,external.bind("report",store.report()),MINT)
 var input=basic_input(35,701,248,"新建孩子昵称")
 btn("添加",303,701,142,54,func():
  var name2=input.text.strip_edges().left(7)
  if name2.is_empty() or store.data.profiles.has(name2):notice.text="请换一个昵称";return
  switch_profile(name2)
 ,GOLD)
 btn("指定学习范围  ·  "+DB.BOOKS.keys()[int(p.book)],35,775,410,53,library,GOLD,17)

func next_profile():
 var keys=store.data.profiles.keys()
 switch_profile(keys[(keys.find(store.data.user)+1)%keys.size()])

func switch_profile(who):
 store.select(who)
 p=store.p
 session=0
 map=int(min(5,p.level/6))
 dashboard()

func library():
 menu("我的词库",dashboard if parent_ok else home)
 label("当前   "+DB.BOOKS.keys()[int(p.book)],10,111,460,36,20,GOLD)
 if parent_ok:
  for i in 4:
   btn(DB.BOOKS.keys()[i],27+(i%2)*217,164+int(i/2)*61,210,51,setbook.bind(i),MINT if i==p.book else WHITE,15)
  btn("照片识词",27,306,133,49,external.bind("image",""),GOLD,18)
  btn("拍照",174,306,105,49,external.bind("camera",""),GOLD,18)
  btn("导入表格",293,306,160,49,external.bind("csv",""),GOLD,18)
  custom_box=place(TextEdit.new(),28,369,424,268)
  custom_box.mouse_filter=Control.MOUSE_FILTER_STOP
  custom_box.add_theme_font_override("font",font)
  custom_box.add_theme_font_size_override("font_size",20)
  custom_box.placeholder_text="每行一个词，至少三个。例如\napple,苹果\npear,梨\npeach,桃子"
  btn("确认添加",27,655,426,56,add_words,MINT)
  label("识别后请核对中文，再确认添加\n支持 XLSX 前两列或 UTF-8 CSV，中文最多六字",14,729,452,82,17)
 else:
  label("点击单词听发音，右侧按钮可跟读\n进入家长中心可切换教材或导入单词",15,164,450,68,17,MINT)
  var scroll=place(ScrollContainer.new(),22,254,436,screen_h-353)
  scroll.mouse_filter=Control.MOUSE_FILTER_STOP
  var list=Control.new()
  scroll.add_child(list)
  var all=store.review_list(true)
  for word in store.pool(map):
   if word not in all:all.append(word)
  list.custom_minimum_size=Vector2(410,all.size()*65)
  for j in all.size():
   var word=all[j]
   var s=p.stats.get(word,{"yes":0,"n":0,"streak":0})
   var summary=str(int(s.yes))+"/"+str(int(s.n)) if s.n>0 else "新词"
   btn("%s  ·  %s    %s"%[word,store.words[word],summary],5,j*65,310,55,say.bind(word),MINT if s.streak>=3 else WHITE,17,list)
   btn("跟读",325,j*65,82,55,listen.bind(word),GOLD,17,list)

func setbook(i):
 if i==3 and p.custom.size()<3:notice.text="请先添加至少三个词";return
 p.book=i
 store.save()
 library()

func add_words():
 var n=store.ingest(custom_box.text)
 library()
 notice.text="已添加或更新 %d 个词，词表共 %d 个"%[n,p.custom.size()]

func listen(word):
 current=word
 external("mic",p.locale)

func external(action,value):
 if audio.bridge:
  audio.narration.stop()
  native_mode=action
  notice.text="请读出 "+current if action=="mic" else "请选择文件或拍摄一个清晰单词"
  audio.bridge.open(audio.activity,action,value)
 elif action=="report":
  var file=FileAccess.open("user://FoxTrail.csv",FileAccess.WRITE)
  if file:file.store_string(value);notice.text="已保存到游戏数据目录 FoxTrail.csv"
 else:notice.text="该功能需要 Android 安装包"

func poll():
 if not audio.bridge or native_mode=="":return
 var value=audio.bridge.poll()
 if value=="":return
 native_mode=""
 if not is_instance_valid(notice):return
 if value.begins_with("!"):notice.text=value.substr(1);return
 if value.begins_with("heard:"):
  var heard=value.substr(6).strip_edges().to_lower()
  notice.text="听到 %s · 字词匹配 %d%%"%[heard.left(16),current.similarity(heard)*100]
 elif parent_ok and is_instance_valid(custom_box):
  if value.begins_with("csv:"):custom_box.text=value.substr(4)
  elif value.begins_with("ocr:"):
   var rx=RegEx.new()
   rx.compile("[a-z]{2,18}")
   var words=[]
   for found in rx.search_all(value.substr(4).to_lower()):
    var key=found.get_string()
    if key not in words:words.append(key)
   custom_box.text=""
   for key in words:custom_box.text+=key+","+store.words.get(key,"")+"\n"
  notice.text="请核对并补齐中文，点击确认添加"

func cleanup():
 for obj in objects:obj.n.queue_free()
 objects.clear()
 for gate in gates:gate.queue_free()
 gates.clear()
 if is_instance_valid(boss):boss.queue_free()
 boss=null

func launch(which):
 feedback_delay=0.0
 if store.today().sec>=p.limit*60:home_message("今天练习完成","达到家长设置的时间上限，明天再来吧");return
 if which==1 and p.gate and store.today().set.size()<p.goal:
  home_message("尚未解锁","完成今日 %d 个词的目标后再来吧"%p.goal);return
 mode=which
 if mode==0:map=int(lv/6)
 result=0
 action=""
 fork=false
 sprint=0.0
 steer_velocity=0.0
 immunity=0
 pool=store.pool(map)
 if mode==2:
  pool=store.review_list()
  if pool.is_empty():home_message("暂无错题","先去冒险，积累学习记录吧");return
 if mode==1:
  var studied=store.review_list(true)
  if p.book!=0:studied=studied.filter(func(w):return w in pool)
  if studied.size()>=3:pool=studied
 total=[10,10,min(10,pool.size()),int(p.length)][mode]
 count=0
 wrong=0
 good=0
 chain=0
 hp=int(total/2)+1
 lives=2
 speed=1.0
 boost=0
 extra_life=false
 guard=false
 distance=0
 x=0
 tx=0
 y=0
 vy=0
 slide=0
 earned=0
 errors.clear()
 bag.clear()
 cleanup()
 clear("play")
 world.calm=p.calm
 world.reset(map,int(p.hero),int(p.hat),p.pet,int(p.xp/3))
 if mode==0 and lv%6==5:
  boss=world.node(self,0,3.6,-11)
  world.shape(boss,1,"5d427b",0,0,0,2.7,2.2,2.1)
  for s in [-1,1]:
   world.shape(boss,2,GOLD,s*0.73,1.1,0,0.6,1.06,0.6)
   world.shape(boss,1,"ffde89",s*0.49,0.02,0.96,0.38,0.46,0.18)
   world.shape(boss,1,"875ea1",s*1.55,0.42,0,1.64,0.72,0.69,Vector3(0,0,s*0.6))
 calibrate()
 build_hud()
 road(true)

func home_message(heading,txt):
 menu(heading)
 label(txt,12,330,456,85,19)
 btn("回到营地",53,528,374,60,home,GOLD)

func build_hud():
 hud=place(Control.new(),0,0,480,screen_h)
 trail=place(preload("res://trails.gd").new(),0,0,480,screen_h,hud)
 box(16,38,363,52,"0d3444ec",21,hud)
 score=label("",21,38,353,52,19,WHITE,hud)
 btn("暂停",389,38,76,52,pause_game,WHITE,17,hud)
 card=box(38,106,404,112,"fff9eefa",24,hud)
 title_text=label("",4,0,396,35,16,"237572",card)
 msg=label("",7,30,390,68,42,INK,card)
 status_text=label("",8,220,464,38,17,WHITE,hud)
 status_text.add_theme_constant_override("outline_size",6)
 status_text.add_theme_color_override("font_outline_color",Color(INK))
 progress=box(20,96,364,7,"b6ded3",4,card)
 timer=box(0,0,364,7,"0cab87",4,progress)
 speed_label=label("",20,screen_h-69,440,49,17,WHITE,box(18,screen_h-73,444,51,"103340e6",18,hud))
 speed_label.position=Vector2(2,0)
 for i in 4:
  btn(ITEMS[i]+" "+str(int(p.items[i])),15+i*114,screen_h-138,108,49,use_item.bind(i),WHITE,16,hud).name="item"+str(i)
 boards.clear()
 for i in 3:
  var panel=box(0,0,130,71,"103946",15,hud)
  panel.add_theme_stylebox_override("panel",skin("103946",14,GOLD))
  label("",3,0,124,70,24,WHITE,panel)
  var pic=place(TextureRect.new(),30,5,70,60,panel)
  pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  boards.append(panel)
  panel.hide()
 var repeat_btn=btn("再听",369,116,67,39,repeat_sound,MINT,16,hud)
 repeat_btn.name="again"

func use_item(i):
 if page!="play" or p.items[i]<1:return
 match i:
  0:
   if hp>=int(total/2)+1:return
   hp+=1
  1:
   if guard:return
   guard=true
  2:
   if extra_life:return
   extra_life=true
  3:
   if state!="quiz":return
   duration+=2.5
 p.items[i]-=1
 hud.get_node("item"+str(i)).text=ITEMS[i]+" "+str(int(p.items[i]))
 audio.tone(880)
 store.save()

func repeat_sound():
 if state=="quiz" and kind!=2:say(q)

func road(first=false):
 state="road"
 hud.show()
 elapsed=0
 hud.get_node("again").hide()
 progress.hide()
 title_text.text=World.NAMES[map]+"    /    "+("守关挑战" if boss else MODES[mode])
 var obstacle=(count+(int(p.difficulty) if mode==3 else lv%6))%3
 if first:obstacle=0
 section_length=34.0 if mode!=2 else 9.0
 wait=section_length
 planned_curve=[-1.0,1.0,0.8,-0.8][(count+lv)%4]*0.015
 world.weather=[0,1,0,2,3][int(count/2)%5] if mode!=2 else 0
 msg.add_theme_font_size_override("font_size",23)
 msg.text=["上滑跳过木桩","下滑穿过横杆","左右移动避开岩石"][obstacle] if mode!=2 else "准备答题"
 action=""
 if mode==2:return
 if boss:
  title_text.text="击退守关兽   %d / 6"%min(good,6)
  if good<6:spawn("stone",world.lane_width*(-1 if count%2 else 1),-11)
 var track=(randi()%3-1)*world.lane_width
 var secret=chain>0 and chain%5==0
 var prize=result>0 or secret
 var hard=result<0
 result=0
 if prize:
  title_text.text="隐藏宝藏道" if secret else "奖励岔路   ·   连收金币"
  msg.text="跟着金色轨迹走"
  for i in 13:spawn("coin",sin(i*0.43)*1.48,-5.0-i*1.82)
  spawn("item",0,-29.5)
  return
 if hard:
  title_text.text="加练岔路   ·   回到主路"
  msg.text="先避岩石，再越木桩"
  spawn("stone",track,-10)
  obstacle=0
 elif not first and count%3 in [1,2] and not boss:
  action=["zip","raft","air","chase"][(int((count-1)/3)*2+count%3-1+map+lv)%4]
  title_text.text={"zip":"峡谷滑索","raft":"漂流木筏","air":"云端飞行","chase":"守护兽追逐"}[action]
  if action in ["air","zip"]:
   msg.text="左右移动，穿过星币阵"
   for i in 11:spawn("coin",cos(i*0.51)*1.44,-5.0-i*2.34)
   spawn("item",-track,-30)
   return
  if action=="raft":
   msg.text="左右移动避开浮木"
   obstacle=2
  if action=="chase":
   msg.text="长按加速甩开守护兽"
   obstacle=2
   pursuit=0.0
 for i in 6:spawn("coin",track,-6.0-i*2.1)
 spawn(["jump","slide","stone"][obstacle],track,-22)
 if count%3==2:spawn("item",-track,-26)

var pursuit=0.0
func spawn(type,xx,z):
 var n=world.node(self,xx,0,z)
 if type=="coin":
  n.position.y=0.89
  world.shape(n,3,"ff9b21",0,0,0,0.56,0.13,0.56,Vector3(PI/2,0,0))
  world.shape(n,3,"ffeb57",0,0,0,0.44,0.152,0.44,Vector3(PI/2,0,0))
  world.shape(n,0,"fff8af",0,0,0.08,0.09,0.26,0.02)
 elif type=="item":
  n.position.y=0.9
  world.shape(n,0,"e54264",0,0,0,0.61,0.61,0.61)
  world.shape(n,0,GOLD,0,0,0,0.64,0.1,0.64)
  world.shape(n,0,GOLD,0,0,0,0.11,0.66,0.65)
 elif type=="stone":
  if action!="raft" and map not in [1,2,3]:world.shape(n,1,"644459",0,0.67,0,1.25,1.84,1.3)
 else:
  n.position.x=0
  var bar=1.46 if type=="slide" else 0.32
  world.shape(n,0,"9c3e2c",0,bar,0,5.2,0.59,0.43)
  for i in 9:world.shape(n,0,"ffcc65",i*0.57-2.28,bar,0.224,0.25,0.56,0.04,Vector3(0,0,-0.29))
  for s in [-1,1]:world.shape(n,0,"663947",s*2.48,bar*0.5,0,0.25,bar+0.66,0.54)
 if type=="stone":
  if action=="raft":
   world.shape(n,3,"924f32",0,0.54,0,0.68,1.41,0.68,Vector3(0,0,PI/2))
  elif map in [1,2,3]:
   world.shape(n,1,["ff9847","fffbde","dcefff"][map-1],0,0.67,0,1.38,1.38,1.38)
 objects.append({"n":n,"type":type,"base":xx,"height":n.position.y})

func collide(obj):
 var type=obj.type
 var near=abs(obj.n.position.x-world.fox.position.x)<0.74
 if type=="coin" and near:
  add_coins(1)
  audio.tone(1175)
 elif type=="item" and near:
  give_item()
 elif (type=="stone" and near) or (type=="slide" and slide<=0) or (type=="jump" and y<0.57):
  if boost>0 or immunity>0:return
  if guard:guard=false;return
  hp-=1
  world.stumble=0.49
  immunity=0.9
  chain=0
  speed=0.78
  audio.tone(125)
  msg.text="撞到了！  体力 −1"
  if hp<=0:die()

func add_coins(n):
 p.coins+=n
 earned+=n

func give_item():
 var i=randi()%4
 p.items[i]+=1
 if is_instance_valid(hud):hud.get_node("item"+str(i)).text=ITEMS[i]+" "+str(int(p.items[i]))
 msg.text="获得 "+ITEMS[i]
 audio.tone(930)

func question():
 answer_time=0
 fork=mode!=2 and count%10 in [2,5,8]
 action=""
 world.ride=""
 world.ride_strength=0
 world.stream=0
 world.branch=0
 world.junction=-100
 world.curve=0
 world.hill=0
 buzzed=false
 snap=roundi(tx/world.lane_width)
 state="quiz"
 elapsed=0.0
 if bag.is_empty():
  bag=pool.duplicate()
  if mode==2:
   bag.reverse()
  else:
   bag.shuffle()
  if mode==0 and count==0:
   var due=store.review_list().filter(func(w):return w in pool and p.stats[w].due<=Time.get_unix_time_from_system()).slice(0,2)
   due.reverse()
   for word in due:
    bag.erase(word)
    bag.append(word)
  if mode==1:
   var weak=store.review_list().filter(func(w):return w in pool)
   weak.shuffle()
   bag.append_array(weak.slice(0,4))
 if bag.size()>1 and bag.back()==q:bag.push_front(bag.pop_back())
 q=bag.pop_back()
 kind=[0,1,2,0,3,1,0,2,1,0][count%10]
 if mode==3:
  var types=[]
  for i in 4:
   if p.types[i]:types.append(i)
  kind=types.pick_random()
 if kind==1 and not store.icons.has(q):
  var pos=bag.find_custom(func(w):return store.icons.has(w))
  if pos<0:kind=0
  else:
   var alternative=bag[pos]
   bag[pos]=q
   q=alternative
 ans=store.choices(q,pool,kind==1)
 if ans.size()<3:
  kind=0
  ans=store.choices(q,pool)
 if kind!=2:
  var heard=say(q)
  if not heard and kind==3:kind=0
 if fork:
  var wrong_choices=ans.filter(func(word):return word!=q)
  ans=[q,wrong_choices.pick_random()]
  ans.shuffle()
 hud.get_node("again").visible=kind!=2
 duration=5.2 if mode!=0 else max(3.9,5.6-lv*0.045)
 if boss:duration-=0.5
 title_text.text=["撞向正确的中文","找到对应图片","选择英文单词","听发音选单词"][kind]
 if fork:title_text.text="左右岔路  ·  "+["选中文","选图片","选英文","听音选词"][kind]
 msg.text=[q,q,store.words[q],"听一听"][kind]
 msg.add_theme_font_size_override("font_size",min(41,int(510.0/max(1,msg.text.length()))))
 progress.show()
 for i in ans.size():
  var gate=world.node(self,gate_side(i)*world.lane_width,0,-16)
  gates.append(gate)
  for s in [-1,1]:
   world.shape(gate,0,"673829",s*0.716,1.19,0,0.114,2.38,0.17)
   world.shape(gate,0,GOLD,s*0.716,2.33,0,0.16,0.22,0.24)
  world.shape(gate,0,"ffb843",0,2.35,0,1.52,0.17,0.22)
  var l=boards[i].get_child(0)
  var pic=boards[i].get_child(1)
  pic.visible=kind==1
  l.visible=kind!=1
  if kind==1:pic.texture=load(store.icons[ans[i]])
  else:
   l.text=store.words[ans[i]] if kind==0 else ans[i]
   l.add_theme_font_size_override("font_size",min(24,int(204.0/max(1,l.text.length()))))
  boards[i].show()
 update_gates()

func gate_side(i):
 return i*2-1 if fork else i-1

func update_gates():
 var t=clamp(elapsed/duration,0,1)
 timer.size.x=364*(1-t)
 var z=-16*(1-t)
 if fork:world.junction=z
 if not buzzed and t>=0.82:
  buzzed=true
  if p.haptic and not p.calm and OS.get_name()=="Android" and not test:Input.vibrate_handheld(25)
 for i in ans.size():
  gates[i].position.z=z
  # Keep the sign readable on arrival; its lower edge follows the gate beam.
  var src=world.cam.unproject_position(Vector3(gate_side(i)*world.lane_width,2.36,z))
  var sy=ui.get_global_transform().affine_inverse()*src
  var scale2=clamp(0.77+0.30*t,0.77,1.0)
  var offset=gate_side(i)*max((124 if fork else 144)*scale2,abs(sy.x-240))
  var bx=clamp(240+offset,68,412)
  if not fork and i==1:bx=240
  var by=clamp(sy.y,323 if boss or chain>=2 else 296,screen_h*0.58)
  boards[i].scale=Vector2.ONE*scale2
  boards[i].position=Vector2(bx-65*scale2,by-64*scale2)
  var top=world.cam.project_position(ui.get_global_transform()*Vector2(bx,by),world.cam.global_position.distance_to(gates[i].global_position+Vector3.UP*2.35))
  # Fan the three gates out toward their signs while far away.
  var ratio=(z-world.cam.position.z)/(top.z-world.cam.position.z)
  gates[i].position.x=lerp(world.cam.position.x,top.x,ratio)
  gates[i].scale.x=lerpf(1.88,1.0,t)
  gates[i].scale.y=max(0.15,lerp(world.cam.position.y,top.y,ratio)/2.35)

func judge():
 var lane=int(clamp(round(x/world.lane_width)+1,0,2))
 if fork:
  lane=0 if x< -0.32 else (1 if x>0.32 else -1)
  world.branch=gate_side(lane) if lane>=0 else 0
  world.junction=0.0 if lane>=0 else -100.0
 var ok=lane>=0 and ans[lane]==q
 if fork:result=1 if ok else -1
 if ok:world.bounce=0.65
 else:
  world.stumble=0.59
 world.burst(ok)
 for g in gates:g.queue_free()
 gates.clear()
 for panel in boards:panel.hide()
 hud.get_node("again").hide()
 progress.hide()
 count+=1
 if ok:
  chain+=1
  good+=1
  speed=1.16
  if chain%5==0:boost=3.8
  add_coins(10 if chain%5 else 35)
  audio.tone(988)
  title_text.text="答对啦！   +10 金币" if chain%5 else "五连击！   +35 金币"
  if boss:boss.scale*=0.9
  if not test:
   say("Excellent!" if chain%2 else "Great job!")
   if chain%5==0:
    sound_feedback="太棒了"
    feedback_delay=0.78
 else:
  errors.append(q)
  chain=0
  wrong+=1
  hp-=1
  speed=0.78
  audio.tone(160)
  title_text.text="再记一次    ·    体力 −1"
  if not test:
   say(q)
   sound_feedback=store.words[q]
   feedback_delay=0.87
 if fork:
  title_text.text="选对了！进入奖励道" if ok else ("请左右选路" if lane<0 else "加练路线  ·  体力 −1")
 msg.text=q+"   "+store.words[q]
 msg.add_theme_font_size_override("font_size",min(30,int(440.0/msg.text.length())))
 store.record(q,ok,answer_time,mode==2)
 state="feedback"
 wait=1.4 if ok else 2.25

func after_answer():
 if hp<=0 or wrong>total/2.0:die()
 else:next_stage()

func next_stage():
 if mode!=1 and count>=total:finish();return
 if mode==1 and count%10==0:wrong=0;hp=6
 road()

func die():
 for obj in objects:obj.n.queue_free()
 objects.clear()
 state="dead"
 touch=-1
 revival=0
 if lives<=0 and not extra_life:finish(true);return
 revive()

func revive():
 menu("生命挑战",home)
 var review=errors if not errors.is_empty() else store.review_list()
 if review.is_empty():review=pool
 revive_word=review[revival%review.size()]
 label("累计答对 3 题，恢复体力",10,148,460,50,24,MINT)
 label("◆  ".repeat(revival)+"◇  ".repeat(3-revival),20,203,440,60,32,GOLD)
 var choices=store.choices(revive_word,pool)
 var reverse=revival%2==1
 label(store.words[revive_word] if reverse else revive_word,12,300,456,85,37)
 for i in 3:
  var w=choices[i]
  btn(w if reverse else store.words[w],55,421+i*83,370,66,restore.bind(w),WHITE)
 label("剩余复活机会   %d"%(lives+int(extra_life)),0,697,480,44,19,MINT)
 btn("结束并结算",98,759,284,55,finish.bind(true),GOLD)

func restore(word):
 if state!="dead":return
 var ok=word==revive_word
 store.record(revive_word,ok,0,true)
 if not ok:
  say(revive_word)
  if store.icons.has(revive_word) and not ui.has_node("preview"):
   picture(store.icons[revive_word],205,238,70,70).name="preview"
  notice.text=revive_word+"  ·  "+store.words[revive_word]+"，再试一次"
  return
 revival+=1
 if revival<3:revive();return
 if lives>0:lives-=1
 else:extra_life=false
 hp=int(total/2)+1
 wrong=0
 speed=1
 calibrate()
 clear("play")
 build_hud()
 next_stage()

func finish(lost=false):
 state="end"
 world.ride=""
 world.rolling=false
 var stars=3 if good==total else (2 if good>=total*0.8 else (1 if good>=total*0.6 else 0))
 var chest=false
 if mode==0 and not lost and stars>0:
  p.level=max(p.level,lv+1)
  if lv%6==5:p.pet=true
  var best=p.stars.get(str(lv),0)
  p.stars[str(lv)]=max(stars,best)
  if stars==3 and best<3:
   chest=true
   p.items[randi()%4]+=1
   add_coins(50)
 if mode==1:p.best=max(p.best,int(distance))
 store.save()
 menu("本次冒险")
 label(("挑战结束" if lost else ("★ ".repeat(stars) if stars else "再试一次")) if mode==0 else MODES[mode]+"完成",15,159,450,68,35,GOLD)
 label("答对 %d / %d   ·   收获 %d 金币"%[good,count,earned],10,260,460,50,23)
 label(("宝箱开启！  道具 +1，金币 +50" if chest else "距离 %d 米   ·   无限纪录 %d 米"%[distance,p.best]),10,330,460,50,20,MINT)
 var summary=""
 var seen=[]
 for w in errors:
  if w not in seen and seen.size()<6:
   summary+=w+"    "+store.words[w]+"\n"
   seen.append(w)
 label(summary if summary!="" else "没有错题，真棒！",10,402,460,258,20)
 btn("再跑一次",40,693,400,60,launch.bind(mode),GOLD)
 btn("错题复习",40,771,400,55,launch.bind(2),MINT)

func calibrate():
 var v=Input.get_gravity()
 if v.length()<1:v=Input.get_accelerometer()
 baseline=v.x
 tilt=0
 assist=0.0 if v.length()>1 else 0.25
 side_speed=0.0
 steer_velocity=0.0
 sprint=0.0

func pause_game():
 if page!="play":return
 paused_state=state
 page="暂停"
 touch=-1
 hud.hide()
 var overlay=place(Control.new(),0,0,480,screen_h)
 overlay.name="overlay"
 box(0,0,480,screen_h,"082f40ed",0,overlay)
 label("竖握手机，恢复时重新校准",0,255,480,56,23,WHITE,overlay)
 btn("继续奔跑",55,360,370,65,resume_game,GOLD,21,overlay)
 btn("回到营地",55,459,370,65,home,WHITE,21,overlay)

func resume_game():
 var overlay=ui.get_node("overlay")
 ui.remove_child(overlay)
 overlay.queue_free()
 page="play"
 hud.show()
 state=paused_state
 calibrate()

func _notification(what):
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
  if page=="play":pause_game()
  if not store.p.is_empty():store.save()
 if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
  if page=="play":pause_game()
  elif page!="home":home()
  else:get_tree().quit()

func gesture(dir):
 if state!="road":return
 if dir<0 and y<=0:vy=7.6;slide=0;audio.tone(560)
 elif dir>0:slide=0.96;vy=-9;audio.tone(255)

func aim(at):
 tx=clamp((at.x-get_viewport().get_visible_rect().size.x/2)/(ui.scale.x*147),-1,1)*world.lane_width

func drag_to(at):
 var delta=at-start
 if abs(delta.y)>50*ui.scale.y and abs(delta.y)>abs(delta.x):
  gesture(sign(delta.y))
  if not vertical_drag and abs(delta.x)<25*ui.scale.x:tx=prior_lane
  vertical_drag=true
  start=at
 if vertical_drag and abs(at.x-start.x)<25*ui.scale.x:return
 vertical_drag=false
 aim(at)

func _unhandled_input(e):
 if page!="play":return
 if e is InputEventMouseButton and e.device!=-1 and e.pressed and e.button_index==1 and touch==-1:
  touch=99
  prior_lane=tx
  vertical_drag=false
  start=e.position
  aim(start)
 if e is InputEventMouseMotion and touch==99:
  drag_to(e.position)
 if e is InputEventScreenTouch and e.pressed and touch==-1:
  touch=e.index
  prior_lane=tx
  vertical_drag=false
  start=e.position
  aim(start)
 if e is InputEventScreenDrag and touch==e.index:
  drag_to(e.position)
 if e is InputEventKey and e.pressed:
  if e.keycode==KEY_UP:gesture(-1)
  if e.keycode==KEY_DOWN:gesture(1)
  if e.keycode==KEY_ESCAPE:pause_game()

func _input(e):
 if page!="play":return
 if e is InputEventScreenTouch and (not e.pressed or e.canceled) and e.index==touch:touch=-1
 if e is InputEventMouseButton and e.device!=-1 and e.button_index==1 and not e.pressed and touch==99:touch=-1

func control(dt):
 var g=Input.get_gravity()
 if g.length()<1:g=Input.get_accelerometer()
 has_motion=g.length()>1
 if assist>0 and has_motion:
  baseline=g.x
  assist=0.0
 var axis=(g.x-baseline)*(-1 if p.reverse_tilt else 1)
 var zone=0.31
 var normalized=sign(axis)*clamp((abs(axis)-zone)*[0.34,0.58,0.91][int(p.sense)],0.0,1.0)
 tilt=lerpf(tilt,normalized,1-exp(-dt*14))
 var key=Input.get_axis("ui_left","ui_right")
 var desired=key if key!=0 else (tilt if has_motion else 0.0)
 if touch==-1:
  steer_velocity=lerpf(steer_velocity,desired*6.1,1-exp(-dt*17))
  tx+=steer_velocity*dt
 else:steer_velocity=0
 tx=clamp(tx,-world.lane_width,world.lane_width)
 var target=tx
 if state=="quiz":
  if fork:
   if abs(tx)>0.35:snap=int(sign(tx))
   elif abs(tx)<0.16:snap=0
  elif abs(tx-snap*world.lane_width)>world.lane_width*0.56:
   snap=roundi(tx/world.lane_width)
  target=snap*world.lane_width
 var previous=x
 x=lerpf(x,target,1-exp(-dt*17.0))
 if abs(target-x)<0.015:x=target
 world.lane_delta=lerpf(world.lane_delta,clamp((x-previous)/max(0.0001,dt*8),-1.0,1.0),1-exp(-dt*10))
 sprint=move_toward(sprint,1.0 if touch>=0 else 0.0,dt*(2.25 if touch>=0 else 3.9))
 immunity=max(0.0,immunity-dt)
 vy-=19*dt
 y=max(0,y+vy*dt)
 if y==0:vy=0
 slide=max(0,slide-dt)
 boost=max(0,boost-dt)

func run_speed():
 var base=4.9
 if mode==1:base+=min(4.5,count*0.095)
 if mode==3:base*=[0.82,1.0,1.25][int(p.difficulty)]
 if mode==0:base+=lv*0.026
 return base*speed*(1.0+sprint*0.5)*(1.26 if boost>0 else 1.0)

func travel_fx(dt,v):
 var on_road=state=="road"
 world.rolling=on_road
 world.sprint=clamp(sprint+max(0,speed-1)*1.5+(0.4 if boost>0 else 0.0),0,1)
 var part=clamp(1-wait/section_length,0,1)
 var weight=sin(PI*part) if on_road else 0.0
 if action=="chase" and on_road:pursuit+=dt*sprint
 world.ride=action
 world.ride_strength=min(1,weight*2.7)
 if action=="chase":world.ride_strength*=clamp(1.1-pursuit*0.42,0.05,1)
 world.stream=world.ride_strength if action in ["raft","air","zip"] else 0.0
 if world.branch and state!="quiz":
  world.junction+=dt*v
  if world.junction>34:
   world.branch=0
   world.junction=-100
 world.curve=planned_curve*weight*(0.23 if p.calm else 1.0) if mode!=2 else 0
 world.hill=0.011*sin(part*TAU)*weight if not p.calm and mode!=2 else 0.0
 trail.rush=world.sprint if not p.calm and on_road else 0.0
 trail.climate=world.weather if on_road and not p.calm else 0
 trail.seconds+=dt
 trail.dust=1.0 if slide>0 and not p.calm else 0.0
 trail.center=240+x*109
 trail.queue_redraw()

func _process(dt):
 pulse+=dt
 if pulse>=0.25:
  pulse=0
  poll()
 dt=min(dt,0.08)
 if page=="home":
  world.tick(dt,0,0,0,false,true,false)
  return
 if page=="本次冒险":
  world.celebrating=good>=total*0.6
  world.tick(dt,0,0,0,false,true,false)
  return
 if page!="play":return
 seconds+=dt
 if seconds>=1:
  seconds-=1
  session+=1
  store.today().sec+=1
  if session%10==0:store.save()
  if store.today().sec>=p.limit*60:
   home_message("休息时间","今天的练习已经完成，明天见！")
   return
  if session%900==0:
   pause_game()
   label("已连续练习 15 分钟，请休息一下",0,170,480,46,21,GOLD,ui.get_node("overlay"))
   return
 control(dt)
 var v=run_speed()
 travel_fx(dt,v)
 world.tick(dt,v,x,y,slide>0,false,guard or boost>0)
 if boss:
  boss.position.x=sin(world.phase*0.14)*1.9
  boss.position.y=2.7+sin(world.phase*0.25)*0.32
  boss.position.z=-6 if state=="road" else -12
  boss.visible=state=="road" and good<6
 distance+=v*dt
 audio.music(dt)
 status_text.text=("连击 ×%d  "%chain if chain>=2 else "")+("无敌冲刺" if boost>0 else "")+("  守关兽  %d/6"%min(6,good) if boss else "")
 score.text="体力 %d    ★ %d/%d    金币 %d"%[hp,good,total if mode!=1 else max(count,1),p.coins]
 speed_label.text=("%.2f×   "%(v/4.9))+("加速中 · 松手恢复" if touch>=0 else ("倾斜转向 · 按住加速" if has_motion else "拖动换道 · 上滑跳跃 · 下滑滑铲"))
 if feedback_delay>0:
  feedback_delay-=dt
  if feedback_delay<=0:audio.speak(sound_feedback,"zh-CN",1.0)
 match state:
  "road":
   wait-=dt*v
   for obj in objects.duplicate():
    var z=obj.n.position.z+v*dt
    var xx=obj.base
    if obj.type=="stone" and map in [1,2,3]:
     xx=clamp(xx+sin(z*0.3)*0.65,-1.58,1.58)
     obj.n.rotate_x(dt*4)
    obj.n.position=world.route_position(z,xx)
    obj.n.position.y+=obj.height
    if action in ["air","zip"]:obj.n.position.y+=world.ride_strength*0.52
    if obj.type in ["coin","item"]:obj.n.rotate_y(dt*4)
    if obj.n.position.z>=0:
     objects.erase(obj)
     obj.n.queue_free()
     collide(obj)
     if page!="play":return
   if wait<=0:
    if action=="chase" and pursuit>=0.95:add_coins(15)
    question()
  "quiz":
   answer_time+=dt
   elapsed+=dt*speed*(1.0+sprint*0.5)
   update_gates()
   if elapsed>=duration:judge()
  "feedback":
   wait-=dt
   if wait<=0:after_answer()
