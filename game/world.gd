extends Node3D
const NAMES=["精灵森林","阳光海岛","欢乐校园","冰雪王国","黄金遗迹","天空之城"]
# sky, mist, path, joint, grass, canopy, deep, highlight
const COLORS=[
 ["59cde9","ffefb2","d7985d","c58049","83cd59","38a666","117263","fff286"],
 ["42cbee","fff1bb","ffe49e","efa966","21c4cc","67c445","06887f","ff7463"],
 ["67c7f7","ffedda","df8562","b95741","6fc773","96d449","308578","fff4bd"],
 ["789ded","defaff","c0eeff","88bbde","ecfcff","6bb6cc","325689","fff8e5"],
 ["e69571","ffe5a4","f9c56c","bd7547","e49855","88b969","438279","ffde59"],
 ["9186ec","ffdaee","ffe5c6","cd9db7","b1a0f3","fe9fc1","774694","fff697"]]
var cam=Camera3D.new()
var floor_root=Node3D.new()
var fox=Node3D.new()
var body
var tail
var buddy=Node3D.new()
var legs=[]
var sparks=[]
var chunks=[]
var mesh_cache={}
var palette=[]
var biome=0
var phase=0.0
var shade
var shield
var skeleton
var env=Environment.new()
var rng=RandomNumberGenerator.new()
var batches={}
var batching=false
var lane_width=1.58
var roads=[]
var curve=0.0
var hill=0.0
var junction=-100.0
var branch=0
var stream=0.0
var weather=0
var calm=false
var sprint=0.0
var motion=0.0
var lane_delta=0.0
var rolling=false
var clock=0.0
var scarf=[]
var ears=[]
var eyes=[]
var eyelids=[]
var gear={}
var chase
var sun
var bounce=0.0
var stumble=0.0
var celebrating=false
var ride=""
var ride_strength=0.0
var split_floor=false
var shader=preload("res://course.gdshader")
var road_materials={}

func gap(z):
 var u=junction-z
 return smoothstep(0.0,7.0,u)*(1.0-smoothstep(16.0,29.0,u))

func bend(z):
 var depth=clamp(-z,0.0,25.0)
 return Vector3(curve*depth*depth-branch*gap(0)*2.5,hill*depth*depth*0.24,0)

func route_position(z,base_x):
 var shift=bend(z)
 if branch:
  shift.x+=branch*gap(z)*2.5
  if gap(z)>0:base_x=lerpf(base_x,branch*1.29+base_x*0.61,gap(z))
 return Vector3(base_x,0,z)+shift

func update_course(dt):
 var params=Vector4(curve,hill,junction,branch*gap(0)*2.5)
 for mat in road_materials.values():
  mat.set_shader_parameter("course",params)
  mat.set_shader_parameter("stream",stream)
 var shade_color=[Color("fffaf1"),Color("cfeafd"),Color("ffc39d"),Color("8da5ed")][weather]
 sun.light_color=sun.light_color.lerp(shade_color,min(dt*1.5,1))
 var sky=env.sky.sky_material
 var goal=Color(palette[0]).lerp([Color(palette[0]),Color("88abce"),Color("f09085"),Color("292d77")][weather],0.86)
 sky.sky_top_color=sky.sky_top_color.lerp(goal,min(dt,1))
 sky.sky_horizon_color=sky.sky_horizon_color.lerp(goal.lerp(Color(palette[1]),0.27),min(dt,1))
 env.ambient_light_color=env.ambient_light_color.lerp(shade_color,min(dt,1))
 env.fog_light_color=env.fog_light_color.lerp(goal.lerp(Color(palette[1]),0.38),min(dt,1))

func gear_set():
 gear.clear()
 var raft=node(fox,0,0.04)
 gear["raft"]=raft
 for i in 5:
  shape(raft,3,"995534",(i-2)*0.31,0,0,0.31,2.12,0.31,Vector3(PI/2,0,0))
 for s in [-1,1]:
  shape(raft,0,"ffcc7f",0,0.13,s*0.63,1.6,0.075,0.13)
 var zip=node(fox)
 gear["zip"]=zip
 shape(zip,3,"182d43",0,2.55,0,0.045,66,0.045,Vector3(PI/2,0,0))
 shape(zip,0,"ee553c",0,2.47,0,0.34,0.23,0.48)
 shape(zip,0,"ffc345",0,1.98,0,0.91,0.085,0.1)
 for s in [-1,1]:shape(zip,0,"244057",s*0.34,1.57,0,0.035,1.93,0.05,Vector3(0,0,-s*0.12))
 var wings=node(fox,0,0.66,0)
 gear["air"]=wings
 for s in [-1,1]:
  for j in 4:
   shape(wings,1,"ffefa8" if j%2 else "f6fbff",s*(0.69+j*0.09),0.05+j*0.06,j*0.12,1.03-j*0.081,0.23,0.21,Vector3(0,0,s*0.52))
 for obj in gear.values():obj.hide()
 if is_instance_valid(chase):chase.free()
 chase=node(self)
 shape(chase,1,"443767",0,0.72,0,1.3,1.3,1.3)
 for s in [-1,1]:
  shape(chase,2,"ffa348",s*0.41,1.37,0,0.45,0.77,0.48)
  shape(chase,1,"ffde67",s*0.23,0.94,-0.56,0.19,0.29,0.16)
  shape(chase,1,"382645",s*0.31,0.27,0,0.46,0.54,0.53)
 chase.hide()

func details(fur,hat):
 var bag_color=["aa4929","1b648c","813449"][hat]
 shape(body,0,bag_color,0,0.58,0.316,0.47,0.42,0.19)
 shape(body,1,"e78b3d",0,0.63,0.408,0.53,0.31,0.195)
 shape(body,0,"ffe693",0,0.57,0.52,0.112,0.114,0.028)
 for s in [-1,1]:
  shape(body,1,"ffe4ac",s*0.315,1.013,-0.314,0.17,0.09,0.058)
  shape(body,1,"ff9982",s*0.313,1.04,-0.334,0.118,0.05,0.04)
  shape(body,1,"863a28",s*0.203,1.285,-0.34,0.128,0.032,0.045,Vector3(0,0,s*0.22))
  shape(body,1,"da8141",s*0.22,0.63,0.29,0.079,0.41,0.082)
  for i in 3:
   shape(body,2,"ffe2a6",s*(0.38+i*0.034),0.902+i*0.061,-0.05,0.12,0.24,0.118,Vector3(0,0,-s*1.9))
 for i in 5:
  shape(body,1,"ffac49" if fur=="f87c27" else fur,0.047*(i-2),1.50,-0.114,0.112,0.24-abs(i-2)*0.039,0.14,Vector3(0.24,0,-0.44))
 for i in 7:
  shape(tail,1,fur,0.117*cos(i*TAU/7),0.121*sin(i*TAU/7),0.39,0.16,0.16,0.59)
 shape(tail,1,"ffedcd",0,0.028,0.69,0.345,0.362,0.39)
 for i in 5:
  shape(tail,2,"fff6de",0.13*sin(i*TAU/5),0.11*cos(i*TAU/5),0.57,0.112,0.26,0.094,Vector3(-PI/2,0,0))
 var anchor=node(body,-0.246,0.8,0.29)
 for i in 5:
  var piece=node(anchor,0,0,0 if i==0 else 0.136)
  shape(piece,0,"ffed9c" if i==3 else ["159fc8","df3241","7231b7"][hat],0,0,0.067,0.147,0.055,0.153)
  scarf.append(piece)
  anchor=piece

func animate(dt,x,y,slide,home):
 var bank=clamp(lane_delta,-1.0,1.0)
 var duck=1.0 if slide else 0.0
 motion=lerpf(motion,duck,min(dt*16,1))
 bounce=max(0,bounce-dt)
 stumble=max(0,stumble-dt)
 var cheer=sin(bounce*PI/0.65)
 var daze=sin(stumble*17)*stumble
 body.rotation.z=lerp_angle(body.rotation.z,0.0 if home else -bank*0.23+daze*0.27,min(1,dt*9))
 body.rotation.x=lerp_angle(body.rotation.x,0.0 if home else motion*1.22-sprint*0.24-0.10+0.12*cheer,min(1,dt*12))
 body.position.y+=cheer*0.48+motion*0.14
 body.scale.y=1-0.24*motion
 if celebrating:body.rotation.y=PI+sin(clock*2.3)*0.64
 for i in ears.size():ears[i].rotation.x=sin(phase+i*0.27)*0.12-sprint*0.19
 for eye in eyes:eye.scale.y=0.09 if fmod(clock,3.04)<0.135 else 1.0
 for i in scarf.size():
  scarf[i].rotation=Vector3(0.12*sin(phase-i*0.9)+0.065,(0.057*sin(clock*4-i)+(-0.66 if i==0 else 0.10)),0.015)
 var strength=ride_strength
 for name2 in gear:
  gear[name2].visible=name2==ride and strength>0.06
  gear[name2].scale=Vector3.ONE*max(0.01,strength)
 gear.air.rotation.z=0.15*sin(clock*6)
 chase.visible=ride=="chase" and strength>0.04
 if chase.visible:
  chase.position=Vector3(lerpf(chase.position.x,x*0.65,dt*2),abs(sin(phase))*0.17,2.7-strength*0.96)
  chase.scale=Vector3.ONE*(0.5+strength*0.34)
 if not home and ride in ["air","zip"]:fox.position.y+=strength*(0.58+0.17*sin(clock*3))
 if not home and ride=="raft":fox.position.y+=strength*(0.21+0.057*sin(clock*4))


func node(parent,x=0.0,y=0.0,z=0.0):
 var obj=Node3D.new()
 parent.add_child(obj)
 obj.position=Vector3(x,y,z)
 return obj

func shape(parent,k,color,x,y,z,w,h,d,rot=Vector3.ZERO):
 var key=str(k)+color+("track" if split_floor else "")
 if not mesh_cache.has(key):
  var mesh
  if k==0:mesh=BoxMesh.new()
  elif k==1:
   mesh=SphereMesh.new()
   mesh.radial_segments=12 if batching else 24
   mesh.rings=6 if batching else 14
  else:
   mesh=CylinderMesh.new()
   mesh.radial_segments=8
   mesh.height=1
   mesh.top_radius=0.0 if k==2 else 0.50
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(color)
  mat.roughness=0.94
  if mat.albedo_color.a<1:mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mesh.material=mat
  mesh_cache[key]=mesh
 var t=Transform3D(Basis.from_euler(rot)*Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z))
 if batching:
  if not batches.has(key):batches[key]=[]
  batches[key].append(t)
  return
 var m=MeshInstance3D.new()
 parent.add_child(m)
 m.mesh=mesh_cache[key]
 m.transform=t
 return m

func flush(parent):
 for key in batches:
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=mesh_cache[key]
  mm.instance_count=batches[key].size()
  for i in mm.instance_count:mm.set_instance_transform(i,batches[key][i])
  var inst=MultiMeshInstance3D.new()
  inst.multimesh=mm
  inst.extra_cull_margin=22
  if not road_materials.has(key):
   var m=ShaderMaterial.new()
   m.shader=shader
   m.set_shader_parameter("tint",mesh_cache[key].material.albedo_color)
   m.set_shader_parameter("layer",1.0 if key.ends_with("track") else 0.0)
   road_materials[key]=m
  inst.material_override=road_materials[key]
  parent.add_child(inst)
 batches.clear()

func _ready():
 add_child(cam)
 add_child(floor_root)
 add_child(fox)
 cam.position=Vector3(0,3.35,5.25)
 cam.rotation.x=-0.235
 cam.fov=73
 cam.far=90
 cam.environment=env
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 env.sky.sky_material=ProceduralSkyMaterial.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fff4e9")
 env.ambient_light_energy=0.48
 env.fog_enabled=true
 env.fog_density=0.008
 sun=DirectionalLight3D.new()
 add_child(sun)
 sun.rotation_degrees=Vector3(-47,-38,0)
 sun.light_energy=0.38
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=22
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 shade=node(self)
 shape(shade,1,"34213968",0,0.025,0,1.18,0.024,0.66)
 add_child(buddy)
 for i in 22:
  var piece=node(self)
  shape(piece,0,["fff394","ffa246","53ebcb"][i%3],0,0,0,0.08,0.16,0.05)
  piece.hide()
  sparks.append(piece)

func burst(hit):
 for i in sparks.size():
  var spark=sparks[i]
  spark.show()
  spark.position=fox.position+Vector3.UP
  var target=spark.position+Vector3(cos(i*0.86)*1.48,0.34+sin(i*1.92)*1.29,-0.44+sin(i)*0.69)
  spark.rotation=Vector3(i*0.8,0.1,i*2.3)
  var tween=create_tween()
  tween.tween_property(spark,"position",target,0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
  tween.tween_callback(spark.hide)
 if not hit and not calm:
  var shake=create_tween()
  shake.tween_property(cam,"rotation:z",0.044,0.065)
  shake.tween_property(cam,"rotation:z",-0.047,0.11)
  shake.tween_property(cam,"rotation:z",0.0,0.1)

func reset(id,hero,hat,familiar,pet_level):
 junction=-100.0
 curve=0
 hill=0
 motion=0
 branch=0
 ride=""
 weather=0
 stream=0
 celebrating=false
 ride_strength=0
 sprint=0
 bounce=0
 stumble=0
 biome=id
 palette=COLORS[id]
 var sky=env.sky.sky_material
 sky.sky_top_color=Color(palette[0])
 sky.sky_horizon_color=Color(palette[1]).lerp(Color(palette[0]),0.68)
 sky.ground_horizon_color=Color(palette[1])
 sky.ground_bottom_color=Color(palette[4])
 sky.sky_curve=0.65
 env.fog_light_color=Color(palette[1]).lerp(Color(palette[0]),0.60)
 env.fog_sky_affect=0.06
 for o in [fox,buddy,floor_root]:
  for child in o.get_children():child.free()
 chunks.clear()
 rng.seed=531+biome
 for i in 5:
  var tile=node(floor_root,0,0,12-16*i)
  chunks.append(tile)
  batching=true
  section(tile,i)
  flush(tile)
  batching=false
 for i in 12:
  var x=(i-6)*9
  shape(floor_root,2,palette[6],x,-1,-58+rng.randf_range(-4,4),26,rng.randf_range(13,31),23)
  shape(floor_root,1,"fffae4",x,6+i%3*2,-39,10,2,4)
  shape(floor_root,1,"fffae4",x+1,7+i%3*2,-39,5,3,3)
 actor(hero,hat,familiar,pet_level)
 gear_set()
 update_course(0.1)

func section(p,index):
 var a=palette
 for j in 8:
  var z=-j*2-1
  shape(p,0,"2facc0" if biome!=5 else "8d70cb",0,-0.67,z,6.25,0.18,2.04)
  split_floor=true
  for s in [-1,1]:
   shape(p,0,a[3],s*1.306,-0.32,z,2.61,0.55,2.01)
   shape(p,0,a[2],s*1.292,-0.092,z,2.58,0.18,1.967)
   shape(p,0,a[7],s*2.49,0.015,z,0.14,0.05,1.946)
   shape(p,0,"fff5c1",s*0.79,0.004,z,0.035,0.012,0.53)
   shape(p,0,"be8050",s*2.70,0.47,z,0.10,0.11,2.03)
   if j%2==0:
    shape(p,3,"83523d",s*2.72,0.29,z,0.22,0.9,0.22)
    shape(p,3,a[7],s*2.72,0.76,z,0.26,0.12,0.26)
   shape(p,0,a[4],s*12,-1.2,z,18.7,1.6,2.05)
 for side in [-1,1]:
  for j in 6:
   var x=side*rng.randf_range(3.6,6)
   var z=-j*2.62-0.8
   var h=rng.randf_range(2.6,5.8)
   shape(p,1,a[6],x,-0.18,z,2,1.6,2)
   shape(p,1,a[5],x+side*0.2,0.22,z,1.45,1.39,1.5)
   if j%2==0:
    shape(p,3,"815340",x,h*0.4,z,0.53,h,0.53)
    if biome==1:
     for k in 6:
      var t=k*PI/3.0
      shape(p,1,a[5],x+cos(t),h*0.9,z-sin(t),3,0.34,0.72,Vector3(0,t,-0.3))
    elif biome==3:
     for k in 3:
      shape(p,2,a[6],x,h*0.55+k,z,3.6-k*0.68,2.7,3.6-k*0.68)
      shape(p,2,"ffffff",x,h*0.55+k+0.31,z,3.26-k*0.68,2.35,3.26-k*0.68)
    elif biome==4:
     shape(p,0,"ce8840",x,h*0.45,z,1,h,1)
     shape(p,0,"ffe19b",x,h*0.95,z,1.4,0.36,1.4)
     shape(p,2,"ffad35",x,h+0.38,z,1.2,1.1,1.2)
    else:
     shape(p,1,a[6],x,h*0.84,z,3.6,3.3,3.4)
     shape(p,1,a[5],x-0.45*side,h,z,3.1,3.24,3)
     shape(p,1,a[4] if biome==0 else a[7],x+0.38,h+0.91,z,2.48,2,2.7)
   for k in 3:
    shape(p,1,["ff8771","ffe37d","fff9e5"][k],side*3.2,0.28+k*0.13,z+0.25*k,0.23,0.22,0.24)
  if biome==2:
   shape(p,0,"ffcc84",side*9,2,-8,5,6,11)
   shape(p,0,"c65342",side*9,5,-8,5.4,0.6,11.4)
   for k in 5:
    for n in 2:shape(p,0,"407386",side*6.47,1+n*2,-4-k*2,0.1,1.3,1.25)
  if biome==5 or biome==1:
   shape(p,1,a[7],side*7,5+index%3,-8,2.5,3,2.5)
   shape(p,0,"885244",side*7,3.17+index%3,-8,0.8,0.55,0.8)
  if biome==0 and index==1 and side<0:
   shape(p,0,"54c9ee",-5,2.1,-7,1.3,6,4)
   for i in 6:shape(p,3,"dffaff",-4.31,2.2,-8.6+i*0.6,0.11,6.2,0.11)
   shape(p,0,"97432c",-5,5.6,-7,3.2,1.8,3.1)
   shape(p,2,"b34124",-5,7.1,-7,5.8,2.3,5.8)
   shape(p,0,"ffc463",-3.35,5.6,-7,0.12,0.8,1.3)
 split_floor=false
 if index%2==0:
  for side in [-1,1]:shape(p,0,"704739",2.88*side,2.3,-6,0.34,5,0.34)
  shape(p,0,"844c37",0,4.7,-6,6.25,0.21,0.26)
  for k in 9:shape(p,2,["ff874a","ffe284","48cda5"][k%3],-2.5+k*0.625,4.16,-6,0.54,0.85,0.28,Vector3(0,0,PI))

func actor(hero,hat,familiar,level):
 legs.clear()
 eyes.clear()
 ears.clear()
 scarf.clear()
 body=node(fox)
 skeleton=Skeleton3D.new()
 body.add_child(skeleton)
 skeleton.add_bone("spine")
 var fur=["f87c27","e7e2ff","f7ae33"][hero]
 var dark=["6d3529","925684","593028"][hero]
 shape(body,1,fur,0,0.57,0,0.68,0.82,0.68)
 shape(body,1,fur,0,1.11,0,1.04,0.87,0.89)
 for s in [-1,1]:
  var ear=node(body,s*0.32,1.48)
  ears.append(ear)
  ear.rotation.z=-s*0.19
  shape(ear,1 if hero==1 else 2,fur,0,0,0,0.34,0.98 if hero==1 else 0.59,0.3)
  shape(ear,2,"ff9a81",0,0.04,-0.081,0.224,0.35,0.137)
  shape(ear,2,dark,0,0.19,0,0.135,0.22,0.13)
  shape(body,1,"fff1cd",s*0.33,0.97,-0.06,0.44,0.29,0.59)
  var eye=node(body,s*0.206,1.14,-0.405)
  eyes.append(eye)
  shape(eye,1,"321e27",0,0,0,0.138,0.18,0.089)
  shape(eye,1,"90502d",0,-0.034,-0.021,0.103,0.09,0.063)
  shape(eye,1,"fffef1",0.024,0.028,-0.044,0.049,0.054,0.025)
  shape(eye,1,"ffe39d",-0.02,-0.045,-0.054,0.019,0.023,0.014)
  var leg=joint("foot"+str(s),Vector3(s*0.17,0.4,0))
  legs.append(leg)
  shape(leg,1,fur,0,-0.11,0,0.22,0.42,0.23)
  shape(leg,1,dark,0,-0.30,-0.049,0.23,0.18,0.33)
  var arm=joint("paw"+str(s),Vector3(s*0.32,0.75,0))
  legs.append(arm)
  shape(arm,1,fur,0,-0.15,0,0.17,0.4,0.2)
  shape(arm,1,dark,0,-0.31,0,0.17,0.17,0.16)
  if hero==2:
   for j in 3:shape(body,0,dark,s*(0.14+j*0.11),1.32-j*0.054,0.39,0.046,0.2,0.08)
 shape(body,1,"fff1cf",0,1,-0.386,0.48,0.32,0.31)
 shape(body,1,dark,0,1.048,-0.54,0.16,0.107,0.11)
 shape(body,1,["0eabbe","e34154","583697"][hat],0,0.8,0.01,0.87,0.21,0.81)
 if hat==1:shape(body,1,"dc354e",0,1.51,0,0.87,0.4,0.83)
 if hat==2:
  for j in 5:shape(body,2,"ffca36",(j-2)*0.12,1.62,0,0.18,0.41-abs(j-2)*0.059,0.22)
 tail=joint("tail",Vector3(0,0.4,0.17))
 shape(tail,1,fur,0,0,0.35,0.31,0.34,0.69)
 shape(tail,1,"fff4d5",0,0.03,0.63,0.25,0.29,0.32)
 details(fur,hat)
 shield=node(fox,0,0.9)
 shape(shield,1,"32dfff50",0,0,0,1.98,2.05,1.95)
 buddy.visible=familiar
 buddy.scale=Vector3.ONE*(0.85+min(level,6)*0.08)
 shape(buddy,1,"ffcd39",0,0,0,0.45,0.48,0.45)
 for s in [-1,1]:
  shape(buddy,1,"fffce1",s*0.26,0,0,0.24,0.12,0.22)
  shape(buddy,1,"363049",s*0.1,0.04,0.2,0.045,0.07,0.037)

func joint(key,offset):
 var i=skeleton.get_bone_count()
 skeleton.add_bone(key)
 skeleton.set_bone_parent(i,0)
 skeleton.set_bone_rest(i,Transform3D(Basis.IDENTITY,offset))
 skeleton.set_bone_pose_position(i,offset)
 var anchor=BoneAttachment3D.new()
 skeleton.add_child(anchor)
 anchor.bone_name=key
 return anchor

func tick(delta,v,x,y,slide,home,guard):
 clock+=delta
 update_course(delta)
 phase+=delta*(2.1 if home else 9+v*0.75)
 for tile in chunks:
  tile.position.z+=v*delta
  if tile.position.z>=28:tile.position.z-=80
 x=lerpf(x,branch*1.29+x*0.61,gap(0) if branch else 0.0)
 fox.position=Vector3(x,y,0)
 shade.position.x=x
 shield.visible=guard
 body.rotation.y=PI+0.28*sin(phase*0.6) if home else 0.0
 body.position.y=abs(sin(phase))*0.065
 animate(delta,x,y,slide,home)
 for j in 4:
  var swing=sin(phase)*[1,-1,-1,1][j]*(0.12 if home else 0.85)
  if y>0:swing=[0.95,-1.4,-0.6,-1.4][j]
  if slide:swing=[1.25,-0.55,1.25,-0.55][j]
  if (home or celebrating) and j==1:swing=2.1+sin(clock*5)*0.41
  if ride=="zip" and j%2==1:swing=2.95
  if bounce>0.0 and j%2==1:swing=2.5
  skeleton.set_bone_pose_rotation(j+1,Quaternion(Vector3.RIGHT,swing))
 skeleton.set_bone_pose_rotation(5,Quaternion(Vector3.UP,0.78+sin(phase*0.61)*0.42))
 buddy.position=Vector3(x+0.69,1.25+y+sin(phase*0.6)*0.14,0.3)
 var action=not calm and rolling and not home
 var t=1-exp(-delta*6)
 cam.fov=lerpf(cam.fov,73.0+(7.5*sprint+2.5 if action else 0.0),t)
 cam.rotation.z=lerpf(cam.rotation.z,(-0.036*lane_delta-curve*1.73) if action else 0.0,t)
 cam.rotation.y=lerpf(cam.rotation.y,-curve*6 if action else 0.0,t)
 cam.position.x=lerpf(cam.position.x,x*(0.60 if branch!=0 else (0.36 if action else 0.24)),t)
 cam.position.z=lerp(cam.position.z,3.53 if home else 5.25+(0.52*sprint if action else 0.0),t)
 cam.position.y=lerp(cam.position.y,2.05 if home else 3.35+((y*0.32+ride_strength*0.32+sin(phase*2)*0.019) if action else 0.0),t)
 cam.rotation.x=-0.235
