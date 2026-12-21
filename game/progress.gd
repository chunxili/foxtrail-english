extends RefCounted
const DB=preload("res://words.gd")
var data={"profiles":{},"user":"探险家","pin":"","salt":"","volume":true}
var path="user://trail1.json"
var p:Dictionary
var words={}
var icons={}
var day=""
var clock=0.0

func init(file="user://trail1.json"):
 path=file
 if FileAccess.file_exists(path):
  var loaded=JSON.parse_string(FileAccess.get_file_as_string(path))
  if loaded is Dictionary:data=loaded
 select(data.user)

func select(who):
 data.user=who
 var defaults={"coins":0,"stars":{},"level":0,"stats":{},"days":{},"custom":{},"hero":0,"hat":0,"pet":false,"xp":0,"owned":["h0","s0"],"items":[0,0,0,0],"book":0,"limit":30,"goal":20,"gate":false,"speed":1.0,"locale":"en-US","sense":1,"reverse_tilt":false,"calm":false,"haptic":true,"best":0,"music":true,"length":10,"difficulty":1,"types":[true,true,true,true],"bests":{}}
 p=data.profiles.get(who,{})
 for k in defaults:
  if not p.has(k):p[k]=defaults[k]
 data.profiles[who]=p
 refresh()
 today()
 save()

func refresh():
 var source=DB.read_words()
 words=source[0]
 icons=source[1]
 for w in p.custom:
  if words.has(w) and words[w]!=p.custom[w]:icons.erase(w)
  words[w]=p.custom[w]

func save():
 var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
 if not f:return false
 f.store_string(JSON.stringify(data))
 f.close()
 return DirAccess.rename_absolute(path+".tmp",path)==OK

func today():
 day=Time.get_date_string_from_system()
 if not p.days.has(day):p.days[day]={"n":0,"yes":0,"sec":0,"time":0,"set":{},"review":0}
 return p.days[day]

func pool(map):
 var arr=[]
 if p.book==3:return p.custom.keys()
 if p.book>0:return DB.BOOKS.values()[p.book].duplicate()
 for item in DB.GROUPS[map].split(" "):
  for w in words:
   if item.begins_with(w) and item.unicode_at(w.length())>127:
    arr.append(w)
    break
 return arr

func mastery():
 var count=0
 for s in p.stats.values():
  if s.streak>=3:count+=1
 return count

func record(w,right,elapsed,review=false):
 var now=Time.get_unix_time_from_system()
 var s=p.stats.get(w,{"n":0,"yes":0,"streak":0,"due":0})
 var t=today()
 s.n+=1
 s.yes+=int(right)
 s.streak=s.streak+1 if right else 0
 s.due=now+[60,3600,86400,259200,604800,1209600][int(min(s.streak,5))]
 p.stats[w]=s
 t.n+=1
 t.yes+=int(right)
 t.time+=elapsed
 t.set[w]=true
 if review:
  t.review+=1
  if right:p.xp+=1
 if mastery()>=20 and not p.owned.has("s1"):p.owned.append("s1")
 if mastery()>=50 and not p.owned.has("h1"):p.owned.append("h1")
 save()

func review_list(all_words=false):
 var list=[]
 for w in p.stats:
  var s=p.stats[w]
  if words.has(w) and (all_words or s.yes<s.n or s.due<=Time.get_unix_time_from_system()):list.append(w)
 list.sort_custom(func(a,b):return p.stats[a].due<p.stats[b].due)
 return list

func choices(key,set_words,picture=false):
 var result=[key]
 for arr in [set_words,words.keys()]:
  var shuffled=arr.duplicate()
  shuffled.shuffle()
  for w in shuffled:
   if picture and not icons.has(w):continue
   if not result.has(w) and result.all(func(x):return words[x]!=words[w]):result.append(w)
   if result.size()==3:
    result.shuffle()
    return result
 return []

func week():
 var list=[]
 var now=Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system())
 for i in 7:
  var date=Time.get_date_string_from_unix_time(now-86400*(6-i))
  list.append([date,p.days.get(date,{"sec":0,"n":0,"yes":0,"review":0})])
 return list

func report():
 var text="日期,游戏秒数,答题数,答对,复习次数\n"
 for row in week():
  var v=row[1]
  text+="%s,%d,%d,%d,%d\n"%[row[0],v.sec,v.n,v.yes,v.review]
 text+="\nWord,答题数,答对,连续答对\n"
 for w in review_list(true):
  var v=p.stats[w]
  text+="%s,%d,%d,%d\n"%[w,v.n,v.yes,v.streak]
 return text

func ingest(text):
 var n=0
 var rx=RegEx.new()
 rx.compile("^[a-z][a-z -]{0,17}$")
 for line in text.replace("，",",").replace("\t",",").split("\n"):
  var cols=line.replace("\ufeff","").strip_edges().split(",",false,1)
  if cols.size()<2:cols=line.split(" ",false,1)
  if cols.size()<2:continue
  var w=cols[0].strip_edges().to_lower()
  var cn=cols[1].strip_edges()
  if not rx.search(w) or cn.length()>6 or cn.length()==0 or cn.unicode_at(0)<128:continue
  p.custom[w]=cn
  n+=1
 refresh()
 if p.custom.size()>=3:p.book=3
 save()
 return n
