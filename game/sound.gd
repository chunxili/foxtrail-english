extends Node
var bridge
var activity
var voices=[]
var enabled=true
var narration=AudioStreamPlayer.new()
var notes=[]
var timer=0.0
var beat=0
var sounds={}
func _ready():
 add_child(narration)
 if Engine.has_singleton("AndroidRuntime"):
  activity=Engine.get_singleton("AndroidRuntime").getActivity()
  bridge=JavaClassWrapper.wrap("org.chunxili.foxtrail.Bridge")
  if bridge:bridge.init(activity)
 elif DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):voices=DisplayServer.tts_get_voices_for_language("en")

func speak(text,lang,rate):
 narration.stop()
 var filename="res://voice/"+lang+"_"+text.to_lower().replace("!","").replace(" ","_")+".ogg"
 if ResourceLoader.exists(filename):
  narration.stream=load(filename)
  narration.pitch_scale=rate
  narration.play()
  return true
 if bridge:return bridge.speak(text,lang,float(rate))
 if voices.is_empty():return false
 DisplayServer.tts_speak(text,voices[0],90,1,rate,0,true)
 return true

func tone(hz,vol=-12):
 if not enabled:return
 if not sounds.has(hz):
  var stream=AudioStreamWAV.new()
  stream.mix_rate=22050
  stream.format=AudioStreamWAV.FORMAT_16_BITS
  var raw=PackedByteArray()
  raw.resize(8820)
  for i in 4410:
   var t=i/22050.0
   var a=TAU*hz*t
   raw.encode_s16(2*i,int((sin(a)+0.22*sin(2*a))*20000*exp(-18*t)*min(1,t*160)))
  stream.data=raw
  sounds[hz]=stream
 var player=AudioStreamPlayer.new()
 add_child(player)
 player.stream=sounds[hz]
 player.volume_db=vol
 player.finished.connect(player.queue_free)
 player.play()

func music(dt):
 timer-=dt
 if timer<=0:
  var line=[330,494,659,494,392,494,587,494,294,440,587,440,349,440,523,440]
  tone(line[beat],-26)
  beat=(beat+1)%line.size()
  timer=0.32
