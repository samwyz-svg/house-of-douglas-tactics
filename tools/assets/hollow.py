# blender -b -P hollow.py -- solid.glb wall.glb out.glb name spec.json : makes a fitted house hollow: a room, a doorway where the painted door was, and the part
# above the room as a mesh of its own ("top") that the game can lift away. Front is -y. spec, metres: room [x0,x1,y0,y1], door [x0,x1,height], tall, front (y of the wall)
import bpy,sys,os,json
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bakelib import *
from mathutils import Vector
src,wall,out,name,spec=sys.argv[sys.argv.index('--')+1:][:5]; S=json.load(open(spec))[name]; tmp=os.path.abspath(out)+'_plaster.png'
# a picture of plain wall, 3 x 2.6 m, for the inside
o=load_src(wall); s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=16; s.cycles.use_denoising=False
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; next(n for n in w.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(1,1,1,1)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=2.6; cam.location=(0,-9,1.25); cam.rotation_euler=(math.pi/2,0,0)
s.render.resolution_x=640; s.render.resolution_y=480; s.view_settings.view_transform='Standard'; s.render.filepath=tmp; bpy.ops.render.render(write_still=True)
o=load_src(src); o.name='base'; x0,x1,y0,y1=S['room']; a,b,dh=S['door']; T=S['tall']; F=S['front']
img=bpy.data.images.load(tmp); img.pack(); m=bpy.data.materials.new('plaster'); m.use_nodes=True; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=img; p=principled(m); m.node_tree.links.new(t.outputs[0],p.inputs['Base Color']); p.inputs['Roughness'].default_value=.95
bm=bmesh.new(); bm.from_mesh(o.data)
for co,no in (((a,0,0),(1,0,0)),((b,0,0),(1,0,0)),((0,0,dh),(0,0,1)),((0,0,T),(0,0,1))):
    bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=co,plane_no=no)
def c(f): return f.calc_center_median()
bmesh.ops.delete(bm,geom=[f for f in bm.faces if max(v.co.z for v in f.verts)<.06],context='FACES')
bmesh.ops.delete(bm,geom=[f for f in bm.faces if a<c(f).x<b and c(f).z<dh and F-.1<c(f).y<F+.5],context='FACES')
up=bm.copy(); bmesh.ops.delete(up,geom=[f for f in up.faces if c(f).z<T],context='FACES'); bmesh.ops.delete(bm,geom=[f for f in bm.faces if c(f).z>T],context='FACES')
bm.to_mesh(o.data); top=dup(o,'top'); up.to_mesh(top.data)
def quads(name,Q):
    me=bpy.data.meshes.new(name); V=[];P=[];U=[]
    for q in Q:
        P.append(range(len(V),len(V)+4)); V+=q; n=(Vector(q[1])-Vector(q[0])).cross(Vector(q[3])-Vector(q[0])); k=max(range(3),key=lambda i:abs(n[i])); i,j=((1,2),(0,2),(0,1))[k]; U+=[(v[i]/2.6+.5,v[j]/1.95+.02) for v in q]
    me.from_pydata(V,[],P); uv=me.uv_layers.new(name='UVMap')
    for l,x in zip(uv.data,U): l.uv=x
    me.materials.append(m); ob=bpy.data.objects.new(name,me); s2=bpy.context.scene.collection; s2.objects.link(ob); return ob
Y=F-.01; inner=[
 [(x1,y0,0),(x1,y1,0),(x1,y1,T),(x1,y0,T)],[(x0,y1,0),(x0,y0,0),(x0,y0,T),(x0,y1,T)],[(x1,y1,0),(x0,y1,0),(x0,y1,T),(x1,y1,T)],
 [(x0,y0,0),(a,y0,0),(a,y0,T),(x0,y0,T)],[(b,y0,0),(x1,y0,0),(x1,y0,T),(b,y0,T)],[(a,y0,dh),(b,y0,dh),(b,y0,T),(a,y0,T)],
 [(a,y0,0),(a,Y,0),(a,Y,dh),(a,y0,dh)],[(b,Y,0),(b,y0,0),(b,y0,dh),(b,Y,dh)],[(a,y0,dh),(a,Y,dh),(b,Y,dh),(b,y0,dh)]]
X0,X1,Y1=S['outer']; E=-.02
inner+=[[(X0,F+E,T),(X1,F+E,T),(X1,y0,T),(X0,y0,T)],[(X0,y1,T),(X1,y1,T),(X1,Y1,T),(X0,Y1,T)],[(X0,y0,T),(x0,y0,T),(x0,y1,T),(X0,y1,T)],[(x1,y0,T),(X1,y0,T),(X1,y1,T),(x1,y1,T)]]   # the tops of the walls
quads('room',inner).data.materials[0].use_backface_culling=False
e=bpy.data.objects.get('c'); 
bpy.ops.object.select_all(action='DESELECT')
for x in bpy.context.scene.objects: x.select_set(x.name in('base','top','room'))
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',use_selection=True,export_yup=True,export_image_format='JPEG',export_image_quality=82)
print('DONE',name,[(x.name,ntris(x),[round(v,2) for v in x.dimensions]) for x in bpy.context.selected_objects],os.path.getsize(out)//1024,'KB'); os.remove(tmp)
