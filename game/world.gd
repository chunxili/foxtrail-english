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

func node(parent,x=0.0,y=0.0,z=0.0):
 var obj=Node3D.new()
 parent.add_child(obj)
 obj.position=Vector3(x,y,z)
 return obj

func shape(parent,k,color,x,y,z,w,h,d,rot=Vector3.ZERO):
 var key=str(k)+color
 if not mesh_cache.has(key):
  var mesh
  if k==0:mesh=BoxMesh.new()
  elif k==1:
   mesh=SphereMesh.new()
   mesh.radial_segments=10
   mesh.rings=5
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

func flush(parent):
 for key in batches:
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=mesh_cache[key]
  mm.instance_count=batches[key].size()
  for i in mm.instance_count:mm.set_instance_transform(i,batches[key][i])
  var inst=MultiMeshInstance3D.new()
  inst.multimesh=mm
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
 var sun=DirectionalLight3D.new()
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
 if not hit:
  var shake=create_tween()
  shake.tween_property(cam,"rotation:z",0.044,0.065)
  shake.tween_property(cam,"rotation:z",-0.047,0.11)
  shake.tween_property(cam,"rotation:z",0.0,0.1)

func reset(id,hero,hat,familiar,pet_level):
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

func section(p,index):
 var a=palette
 shape(p,0,a[3],0,-0.35,-8,5.37,0.60,16)
 for j in 8:
  var z=-j*2-1
  shape(p,0,a[2],0,-0.092,z,5.15,0.18,1.969)
  for s in [-1,1]:
   shape(p,0,a[7],s*2.49,0.015,z,0.14,0.05,1.94)
   shape(p,0,"fff5c1",s*0.79,0.004,z,0.035,0.012,0.53)
   if j%2==0:
    shape(p,3,"83523d",s*2.72,0.29,z,0.22,0.9,0.22)
    shape(p,3,a[7],s*2.72,0.76,z,0.26,0.12,0.26)
 for side in [-1,1]:
  shape(p,0,a[4],side*12,-1.2,-8,18.7,1.6,16)
  shape(p,0,"be8050",side*2.73,0.47,-8,0.10,0.11,16)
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
 if index%2==0:
  for side in [-1,1]:shape(p,0,"704739",2.88*side,2.3,-6,0.34,5,0.34)
  shape(p,0,"844c37",0,4.7,-6,6.25,0.21,0.26)
  for k in 9:shape(p,2,["ff874a","ffe284","48cda5"][k%3],-2.5+k*0.625,4.16,-6,0.54,0.85,0.28,Vector3(0,0,PI))

func actor(hero,hat,familiar,level):
 legs.clear()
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
  ear.rotation.z=-s*0.19
  shape(ear,1 if hero==1 else 2,fur,0,0,0,0.34,0.98 if hero==1 else 0.59,0.3)
  shape(ear,2,dark,0,0.19,0,0.135,0.22,0.13)
  shape(body,1,"fff1cd",s*0.33,0.97,-0.06,0.44,0.29,0.59)
  shape(body,1,"251f30",s*0.206,1.14,-0.405,0.099,0.14,0.08)
  shape(body,1,"fffef1",s*0.216,1.17,-0.44,0.037,0.044,0.028)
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
 phase+=delta*(2.1 if home else 9+v*0.75)
 for tile in chunks:
  tile.position.z+=v*delta
  if tile.position.z>=28:tile.position.z-=80
 fox.position=Vector3(x,y,0)
 shade.position.x=x
 shield.visible=guard
 body.rotation.y=PI+0.28*sin(phase*0.6) if home else 0.0
 body.position.y=abs(sin(phase))*0.065
 body.scale.y=0.49 if slide else 1.0
 for j in 4:
  var swing=sin(phase)*[1,-1,-1,1][j]*(0.12 if home else 0.85)
  if y>0:swing=[0.95,-1.4,-0.6,-1.4][j]
  if slide:swing=[1.3,-0.9,1.3,-0.9][j]
  skeleton.set_bone_pose_rotation(j+1,Quaternion(Vector3.RIGHT,swing))
 skeleton.set_bone_pose_rotation(5,Quaternion(Vector3.UP,0.78+sin(phase*0.61)*0.42))
 buddy.position=Vector3(x+0.69,1.25+y+sin(phase*0.6)*0.14,0.3)
 cam.position.x=lerp(cam.position.x,x*0.21,delta*5)
 cam.position.z=lerp(cam.position.z,3.53 if home else 5.25,delta*5)
 cam.position.y=lerp(cam.position.y,2.05 if home else 3.35+0.1*y,delta*5)
 cam.rotation.x=-0.235
