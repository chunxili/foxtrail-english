extends SceneTree
var n=0
var failed=0
var m
func check(cond,title):
 n+=1
 if not cond:
  failed+=1
  printerr("FAIL ",title)
func _initialize():
 call_deferred("run")
func answer(ok):
 m.objects.map(func(obj):obj.n.queue_free())
 m.objects.clear()
 m.question()
 check(m.ans.size()==(2 if m.fork else 3),"3 gates")
 var k=m.ans.find(m.q)
 if not ok:k=(k+1)%m.ans.size()
 m.x=m.gate_side(k)*m.world.lane_width
 m.answer_time=2.35
 m.judge()
 m.after_answer()

func run():
 if "--test" not in OS.get_cmdline_user_args():quit(2);return
 var temp="user://test.json"
 if FileAccess.file_exists(temp):DirAccess.remove_absolute(temp)
 m=load("res://Main.tscn").instantiate()
 root.add_child(m)
 m.set_process(false)
 var d=m.store
 var p=m.p
 print("words: ",d.words.size()," images: ",d.icons.size())
 for w in d.words:
  for loc in ["en-GB","en-US"]:
   var path="res://voice/"+loc+"_"+w+".ogg"
   check(ResourceLoader.exists(path) and load(path).get_length()>0.2,path)
 for w in d.icons:check(ResourceLoader.exists(d.icons[w]),w)
 for i in 6:
  check(d.pool(i).size()>=10,"theme")
  for w in d.pool(i):
   var choices=d.choices(w,d.pool(i))
   check(choices.has(w) and choices.size()==3,"choices")
 for wlist in m.DB.BOOKS.values():
  for w in wlist:check(d.words.has(w),"book: "+w)
 m.launch(0)
 m.control(0.05)
 m.gesture(-1)
 for i in 8:m.control(0.05)
 check(m.y>1,"jump")
 m.gesture(1)
 check(m.slide>0,"slide")
 var v=m.run_speed()
 m.touch=1
 for i in 10:m.control(0.05)
 check(is_equal_approx(m.run_speed(),1.5*v),"sprint")
 m.touch=-1
 for i in 7:m.control(0.05)
 check(is_equal_approx(m.run_speed(),v),"release")
 for i in 5:answer(false)
 check(m.hp==1 and m.state=="road","five wrong")
 p.items[0]=1
 m.use_item(0)
 check(m.hp==2,"fruit")
 answer(false)
 check(m.state=="dead","six wrong even with fruit")
 for i in 3:m.restore(m.revive_word)
 check(m.hp==6 and m.count==6 and m.lives==1,"revive")
 for i in 4:answer(true)
 check(m.state=="end" and p.level==0,"failed level")
 m.home()
 for j in 6:
  m.try_level(j)
  for i in 10:answer(true)
  check(p.level==j+1 and p.stars[str(j)]==3,"level unlock")
  m.home()
  await process_frame
 check(p.pet and p.coins>600,"pet + reward")
 m.launch(1)
 for j in 12:answer(true)
 check(m.count==12 and m.state=="road","infinite")
 m.home()
 m.launch(2)
 check(m.mode==2,"review")
 m.home()
 m.launch(3)
 var attempts=0
 while m.page=="play" and attempts<3500:
  m._process(0.05)
  if m.state=="quiz":
   m.tx=m.gate_side(m.ans.find(m.q))*m.world.lane_width
   if attempts%10==0:
    var old=m.q
    m.pause_game()
    m.resume_game()
    check(old==m.q,"pause")
  if m.state=="road":
   for o in m.objects:
    if o.n.position.z>-2.2:
     if o.type=="jump":m.gesture(-1)
     if o.type=="slide":m.gesture(1)
     if o.type=="stone":m.tx=-1.58 if o.n.position.x>=0 else 1.58
  attempts+=1
  if attempts%80==0:await process_frame
 check(m.count==10 and m.state=="end","real-time play")
 print("full game: ",m.good,"/",m.count," time ticks ",attempts)
 m.home()
 m.parent()
 m.dashboard()
 m.parent_ok=true
 m.library()
 check(d.ingest("kiwi,猕猴桃\ntea,茶\ncoffee,咖啡")==3,"import")
 check(d.pool(0).has("kiwi"),"custom")
 check(d.report().contains("Word"),"export")
 var user=d.data.user
 m.switch_profile("B")
 check(m.p.coins==0 and m.p.stats.is_empty(),"profiles")
 m.switch_profile(user)
 check(m.p.coins>0,"profile restore")
 for f in [m.levels,m.library,m.shop,m.settings,m.custom,m.parent,m.dashboard,m.home]:f.call()
 var again=preload("res://progress.gd").new()
 again.init(temp)
 check(again.p.coins==m.p.coins and again.p.level==6,"persist")
 m.p.book=0
 m.p.limit=90
 for j in range(6,36):
  m.try_level(j)
  check(m.world.biome==int(j/6),"biome")
  check((m.boss!=null)==(j%6==5),"guardian")
  var types=[]
  for i in 10:
   answer(true)
   types.append(m.kind)
  check(types.has(2) and types.has(3),"voice and translation")
  check(m.p.level==j+1,"map progress")
  m.home()
  await process_frame
 m.launch(0)
 m.count=2
 m.question()
 check(m.fork and m.ans.size()==2 and m.q in m.ans,"fork options")
 m.x=0
 m.judge()
 check(m.wrong==1 and m.result==-1 and m.world.branch==0,"missed fork")
 m.after_answer()
 check(m.result==0,"branch consumed")
 m.prior_lane=-1.0
 m.start=Vector2(200,500)
 m.drag_to(Vector2(200,500-80*m.ui.scale.y))
 check(m.tx==-1.0,"vertical swipe preserves lane")
 m.home()
 m.p.limit=15
 d.today().sec=900
 m.launch(0)
 check(m.page!="play","parent limit")
 print("CHECKS ",n," FAILURES ",failed)
 quit(int(failed>0))
