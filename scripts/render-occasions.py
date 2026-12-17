"""Render the ten local still-life illustrations. Python 3.13, bpy 5.3.1.
The iOS target ships only their PNGs. Nothing loads Blender at runtime.
"""
from pathlib import Path
import bpy as b
from mathutils import Vector
from math import pi, sin, cos, radians
import json, sys, random
ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT/'App'/'Assets.xcassets'
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=36
s.cycles.use_denoising=True
s.cycles.max_bounces=5
s.cycles.transparent_max_bounces=6
s.render.threads_mode='FIXED'
s.render.threads=7
s.render.film_transparent=True
s.render.resolution_x=512
s.render.resolution_y=448
s.render.resolution_percentage=100
s.render.image_settings.file_format='PNG'
s.render.image_settings.color_mode='RGBA'
s.render.image_settings.color_depth='8'
s.render.image_settings.compression=60
s.view_settings.view_transform='Standard'
s.view_settings.exposure=-0.52
s.world=b.data.worlds.new('Daylight')
s.world.use_nodes=True
s.world.node_tree.nodes['Background'].inputs[0].default_value=(0.986,0.982,1,1)
s.world.node_tree.nodes['Background'].inputs[1].default_value=0.69
def point(obj,target):
 obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
def lamp(pos,power,size,col):
 data=b.data.lights.new('Window','AREA')
 data.energy=power; data.color=col; data.shape='DISK'; data.size=size
 obj=b.data.objects.new('Studio',data);s.collection.objects.link(obj)
 obj.location=pos;point(obj,(0,0,0.45))
lamp((-3.8,-4.0,6.7),450,5.4,(1,.92,.82))
lamp((3.5,2.6,5.6),330,3.9,(.87,.92,1))
c=b.data.cameras.new('View')
c.type='ORTHO'
camera=b.data.objects.new('Camera',c)
s.collection.objects.link(camera);s.camera=camera
cache={}
def mat(color):
 if color in cache:return cache[color]
 m=b.data.materials.new('Glaze-'+color)
 m.use_nodes=True
 v=[int(color[i:i+2],16)/255 for i in [0,2,4]]
 v=[channel*.80+light*.20 for channel,light in zip(v,(.98,.97,.93))]
 p=m.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=tuple(((x+.055)/1.055)**2.4 if x>.04045 else x/12.92 for x in v)+(1,)
 p.inputs['Roughness'].default_value=.47
 p.inputs['Coat Weight'].default_value=.11
 p.inputs['Coat Roughness'].default_value=.25
 cache[color]=m
 return m
def finish(o,color,soft=0,smooth=True):
 o.data.materials.append(mat(color))
 if soft:
  v=o.modifiers.new('Soft edge','BEVEL');v.width=soft;v.segments=6;v.harden_normals=True
  n=o.modifiers.new('Normals','WEIGHTED_NORMAL');n.keep_sharp=True
 if smooth:
  for p in o.data.polygons:p.use_smooth=True
 return o
def ball(point,r,color):
 b.ops.mesh.primitive_uv_sphere_add(segments=44,ring_count=24,location=point)
 o=b.context.object
 o.scale=r if isinstance(r,tuple) else (r,r,r)
 return finish(o,color)
def box(point,dims,color,r=.07,ang=0):
 b.ops.mesh.primitive_cube_add(size=1,location=point)
 o=b.context.object;o.dimensions=dims
 b.ops.object.transform_apply(location=False,rotation=False,scale=True)
 o.rotation_euler.z=ang
 return finish(o,color,r)
def cyl(a,end,r,color,soft=.02,r2=None):
 a=Vector(a);e=Vector(end)
 b.ops.mesh.primitive_cone_add(vertices=72,radius1=r,radius2=r if r2 is None else r2,depth=(e-a).length,location=(a+e)/2)
 o=b.context.object;o.rotation_euler=(e-a).to_track_quat('Z','Y').to_euler()
 return finish(o,color,soft)
def ring(pt,r,tube,col,axes=(0,0,0),scale=(1,1,1)):
 b.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=tube,location=pt,rotation=axes,major_segments=84,minor_segments=16)
 o=b.context.object;o.scale=scale
 return finish(o,col)
def lathe(profile,color):
 n=88;vertices=[];faces=[]
 for i,(r,z) in enumerate(profile):
  vertices.extend([(r*cos(j*2*pi/n),r*sin(j*2*pi/n),z) for j in range(n)])
  if i:
   for j in range(n):
    v=(i-1)*n; k=(j+1)%n
    faces.append((v+j,v+k,v+k+n,v+j+n))
 return poly(vertices,faces,color)
def poly(points,faces,color,soft=0):
 data=b.data.meshes.new('Form');data.from_pydata(points,[],faces);data.update()
 o=b.data.objects.new('Form',data);s.collection.objects.link(o)
 return finish(o,color,soft)
def shape(coords,y,depth,col,bevel=.025):
 pts=[(x,y+dy,z) for dy in [-depth/2,depth/2] for x,z in coords]
 n=len(coords);f=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
 for i in range(n): f.append((i,(i+1)%n,(i+1)%n+n,i+n))
 return poly(pts,f,col,bevel)
def stick(a,end,r,col):
 cyl(a,end,r,col,0);ball(a,r,col);ball(end,r,col)
def cluster(x,y,z,k,col):
 ball((x,y,z),(k,.43*k,.28*k),col)
 for a,r in [(-.54,.39),(-.14,.53),(.26,.4),(.62,.25)]:
  ball((x+a*k,y,z+.07*k),(r*k,r*k,.92*r*k),col)
def frame(target=(0,0,.85),scale=4.2,eye=(3.3,-8,4.5)):
 camera.location=Vector(target)+Vector(eye);point(camera,target);c.ortho_scale=scale
cream='FFF6DF';snow='FFFCF3';sea='86C9C5';blue='82B8D8';deep='396884';yellow='F2BD67';brick='BF7254';apricot='EEAA85';rose='E6A19A';green='87AD70';tea='B9CE94';sand='CAA281'
def meal():
 frame((.05,0,.94),4.05,(-2.6,-7.8,4.35))
 cyl((0,0,.02),(0,0,.18),.56,brick,.05)
 lathe([(.001,.11),(.42,.11),(.69,.19),(.93,.35),(1.12,.58),(1.23,.87),(1.26,1.04),(1.245,1.12),(1.19,1.13),(1.15,1.08),(1.025,.70),(.001,.57)],apricot)
 ring((0,0,1.11),1.215,.052,cream)
 ring((0,0,.9),1.237,.018,cream)
 ball((0,0,.99),(1.15,1.15,.49),snow)
 random.seed(30)
 for k in range(85):
  a=random.random()*2*pi;r=random.random()**.5*1.1
  z=1+.468*max(0,1-(r/1.15)**2)**.5
  o=ball((r*cos(a),r*sin(a),z),(.098,.055,.046),snow if k%2 else cream)
  o.rotation_euler.z=a+k
 for i in range(5):
  ball((.32*cos(i*1.3)-.18,.35*sin(i*1.3),1.47),.084,green)
 for i in range(2):
  a=(.14+i*.05,.03+i*.21,1.31);e=(1.36+i*.03,.14+i*.29,2.06+i*.065)
  cyl(a,e,.037,brick,.018,.059)
  cyl(Vector(a).lerp(Vector(e),.78),Vector(a).lerp(Vector(e),.84),.055,yellow,.008)
def exercise():
 frame((0,0,.6),4.46,(3.5,-8,4.6))
 # Rolled mat with a turn of binding. A pair of softly bevelled weights.
 for x,r,col in [(0,.57,sea),(.72,.58,'4E999C'),(-.72,.58,'4E999C')]:
  w=1.37 if x==0 else .11
  cyl((x-w,.25,.67),(x+w,.25,.67),r,col,.035)
 for j in range(3):ring((1.364,.25,.67),.14+.143*j,.026,'468A91',(0,pi/2,0))
 cyl((-1.32,-.7,.37),(.68,-.7,.37),.157,'CE8869',.04)
 for x in [-1.22,.59]:
  cyl((x-.214,-.7,.37),(x+.214,-.7,.37),.427,apricot,.101)
  cyl((x-.025,-.7,.37),(x+.025,-.7,.37),.43,cream,.015)
def work():
 frame((0,0,.35),4.15,(3.4,-6.5,6.15))
 box((0,0,.12),(2.12,2.55,.22),deep,.105)
 box((.02,0,.27),(1.96,2.39,.26),cream,.09)
 box((0,0,.45),(2.12,2.55,.16),blue,.077)
 box((-.94,0,.31),(.27,2.53,.46),blue,.127)
 box((.675,0,.33),(.13,2.59,.48),'4D89AD',.052)
 box((.0,.52,.548),(.81,.33,.031),cream,.016)
 for j in range(2):box((.0,.47+j*.09,.57),(.51-j*.14,.023,.01),sand,.004)
 a=Vector((-1.42,-.86,.646));u=Vector((1,.29,0)).normalized()
 cyl(a,a+.32*u,.018,cream,.006,.105);cyl(a-.07*u,a+.08*u,.009,deep,.003,.04)
 cyl(a+.32*u,a+2.51*u,.106,yellow,.016);cyl(a+2.51*u,a+2.65*u,.113,sand,.01)
 cyl(a+2.65*u,a+2.84*u,.109,rose,.034)
def morning():
 frame((0,0,.84),4.18,(-1.2,-9,2.8))
 ball((.13,.1,1.15),.82,yellow)
 for i in range(9):
  angle=(i-1)*pi/6
  v=Vector((cos(angle),0,sin(angle)));q=Vector((.13,.1,1.15))
  if v.z>-.02:stick(q+v*1.1,q+v*1.34,.065,'F0A954')
 cluster(-.43,-.46,.61,1.01,snow);cluster(.64,-.69,.36,.8,cream)
def breakTime():
 frame((.16,.02,.69),3.56,(2.7,-7.4,4.55))
 cyl((0,0,.02),(0,0,.19),1.04,'C0D499',.064,1.32)
 ring((0,0,.17),1.285,.052,'DBE5BB')
 ring((.845,0,.76),.33,.094,tea,(pi/2,0,0),scale=(1.14,1,1))
 lathe([(.01,.19),(.45,.19),(.64,.28),(.78,.49),(.85,1.08),(.84,1.21),(.79,1.23),(.74,1.17),(.72,.96),(.001,.95)],tea)
 ring((0,0,1.19),.796,.047,cream)
 cyl((0,0,1),(0,0,1.11),.742,'A6693E',.016)
 ring((0,0,1.106),.701,.018,'DBA577')
 for j in [-1,1]:
  o=ball((.06+j*.12,.11,1.115),(.088,.195,.018),cream)
  o.rotation_euler.z=-.62*j
def reply():
 frame((0,0,.94),3.96,(3,-8,3.1))
 box((0,.02,.86),(2.72,.41,1.73),apricot,.145)
 box((0,.05,1.18),(2.38,.23,1.86),snow,.11)
 for z in (1.71,1.92):box((-.23,-.081,z),(1.34,.029,.047),sand,.014)
 shape([(-1.29,1.62),(-1.28,.13),(1.29,.13),(1.29,1.62),(0,.84)],-.21,.113,rose,.065)
 shape([(-1.26,.1),(1.26,.1),(.0,1.09)],-.3,.085,'FBC6AD',.045)
 cyl((0,-.35,.9),(0,-.44,.9),.249,brick,.035)
 ball((0,-.459,.9),(.114,.018,.114),cream)
def evening():
 frame((0,0,1.05),3.8,(-1.6,-9,2.75))
 # A continuous crescent cut from two circular arcs.
 r=1.07
 pts=[(r*cos(.8+i*(2*pi-1.6)/48),1.17+r*sin(.8+i*(2*pi-1.6)/48)) for i in range(49)]
 xt=r*cos(.8);zt=r*sin(.8);w=.889
 theta=__import__('math').asin(zt/w);xc=xt-w*cos(theta)
 pts.extend([(xc+w*cos(2*pi-theta-i*(2*pi-2*theta)/48),1.17+w*sin(2*pi-theta-i*(2*pi-2*theta)/48)) for i in range(1,48)])
 shape(pts,.16,.4,yellow,.065)
 cluster(.53,-.36,.375,1.02,'CADDE8')
 for x,z,r in [(.36,1.5,.31),(1.27,1.8,.17),(.9,1,.14)]:
  shape([(x+cos(i*pi/4)*(r if i%2==0 else .33*r),z+sin(i*pi/4)*(r if i%2==0 else .33*r)) for i in range(8)],-.12,.14,cream,.029)
def arrival():
 frame((0,0,1.05),4.31,(4.2,-7.5,3.9))
 for x in [-.64,.64]:
  box((x,0,.10),(.16,2.55,.13),deep,.038)
 box((0,.05,1.15),(2.04,1.94,1.98),cream,.45)
 box((0,.04,.65),(2.065,1.96,.84),blue,.27)
 box((0,-.894,1.43),(1.70,.17,.81),deep,.19)
 box((0,-.997,1.42),(.056,.042,.77),cream,.02)
 for x in [-.59,.59]:
  cyl((x,-.93,.70),(x,-1.05,.70),.165,cream,.033)
  cyl((x,-1.045,.70),(x,-1.07,.70),.102,yellow,.012)
 for y in [-.31,.38]:box((1.02,y,1.38),(.042,.47,.666),deep,.044)
 box((0,-.853,1.94),(.57,.13,.14),blue,.064)
 box((0,.10,2.13),(1.18,.72,.12),'ABC9D9',.055)
def waiting():
 frame((0,0,1.13),3.72,(2.6,-8,3.0))
 for z in [.13,2.15]:
  cyl((0,0,z-.115),(0,0,z+.115),.89,'CC9366',.071)
 for x in [-.77,.77]:
  cyl((x,0,.18),(x,0,2.11),.053,sand,.02)
 lathe([(0,.2),(.61,.25),(.653,.4),(.518,.70),(.19,1.02),(.116,1.14),(.175,1.29),(.559,1.7),(.637,1.91),(.57,2.055),(.0,2.055)],'F3DEAC')
 cyl((0,0,.25),(0,0,.67),.64,yellow,.032,.56)
 cyl((0,0,1.43),(0,0,1.67),.323,yellow,.02,.539)
def afterMeeting():
 frame((.05,0,1.15),4.2,(-2.47,-8.2,3.1))
 for x,y,z,k,c in [(.53,.29,1.53,1.13,'9BD2DE'),(-.47,-.46,.89,1,apricot)]:
  box((x,y,z),(1.96*k,.55,1.23*k),c,.266)
  side=1 if y>0 else -1
  shape([(x+.47*side,y1) for y1 in [z-.48,z-.88]]+[(x-.03*side,z-.48)],y,.35,c,.075)
  for j in [-1,0,1]:ball((x+j*.375,y-.275,z+.02),.105,cream)
tasks=[morning,work,meal,exercise,arrival,evening,reply,waiting,breakTime,afterMeeting]
for task in tasks:
 if len(sys.argv)>1 and task.__name__ not in sys.argv[1:]:continue
 for ob in list(s.objects):
  if ob.type=='MESH':b.data.objects.remove(ob,do_unlink=True)
 task()
 name='Moment-'+task.__name__
 path=OUTPUT/(name+'.imageset');path.mkdir(exist_ok=True,parents=True)
 s.render.filepath=str(path/(name+'.png'))
 b.ops.render.render(write_still=True)
 (path/'Contents.json').write_text(json.dumps({'images':[{'filename':name+'.png','idiom':'universal','scale':'1x'}],'info':{'author':'xcode','version':1}},indent=2)+'\n')
 print("Finished",name,flush=True)
