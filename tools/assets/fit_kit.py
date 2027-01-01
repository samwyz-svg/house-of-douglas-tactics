# blender -b -P fit_kit.py -- table.json slimdir outdir piece.. : real size, walls square to the half-metre grid, shut gates cut open;
# prints each piece's walls: how tall over each half-metre square, in half metres ("." = open to walk)
# table: piece -> {"walls":[x0,x1,y0,y1] as measured, "size":[w,d,h] metres, "turn":quarter turns first, "cut":[[x,z],..] outline of an opening, metres}
import bpy,sys,os,json
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bakelib import *
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
a=sys.argv[sys.argv.index('--')+1:]; T=json.load(open(a[0])); D='0123456789abcdefghijklmnopqrstuvwxyz'
for name in a[3:]:
    bpy.ops.wm.read_factory_settings(use_empty=True); t=T[name]; o=load_src(f'{a[1]}/{name}.glb'); o.name=name; me=o.data
    n=len(me.vertices); co=np.empty(n*3,'f'); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)
    for _ in range(t.get('turn',0)): co=np.stack([-co[:,1],co[:,0],co[:,2]],1)
    x0,x1,y0,y1=t['walls']; w,d,h=t['size']; co[:,2]-=co[:,2].min(); top=co[:,2].max()
    k=[w/(x1-x0),d/(y1-y0),h/top]
    co=np.stack([(co[:,0]-(x0+x1)/2)*k[0],(co[:,1]-(y0+y1)/2)*k[1],co[:,2]*k[2]-t.get('sink',0)],1).astype('f')
    me.vertices.foreach_set('co',co.ravel()); me.update()
    bm=bmesh.new(); bm.from_mesh(me)
    if 'cut' in t:      # a convex outline (x,z) in metres, anticlockwise: cut right through, leaving the sides of the opening
        C=[Vector((x,0,z)) for x,z in t['cut']]; E=[(p,(q-p).cross(Vector((0,1,0)))) for p,q in zip(C,C[1:]+C[:1])]; mid=sum(C,Vector())/len(C)
        for p,nr in E: bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=p,plane_no=nr)
        def inside(c): return all((c-p).dot(nr)*(mid-p).dot(nr)>0 for p,nr in E)
        bmesh.ops.delete(bm,geom=[f for f in bm.faces if inside(f.calc_center_median())],context='FACES')
    bm.to_mesh(me); tree=BVHTree.FromBMesh(bm); export(o,f'{a[2]}/{name}.glb'); U=Vector((0,0,1)); W,H=round(w*2),round(d*2); rows=[]
    for j in range(H):
        row=''
        for i in range(W):
            hs=[];op=0
            for p in range(5):
                for q in range(5):
                    x=(i-W/2+(p+.5)/5)*.5; y=-(j-H/2+(q+.5)/5)*.5
                    if 'cut' in t and inside(Vector((x,0,.9))): op+=1; hs.append(0); continue
                    c=tree.ray_cast(Vector((x,y,40)),-U)[0]; z=c.z if c else 0; hs.append(z); u=tree.ray_cast(Vector((x,y,.9)),U)
                    if z>1.2 and (u[0] is None or (u[1].z<0 and u[0].z>1.9)): op+=1
            v=sorted(hs)[12]; g=int(v*2+.5); row+='.' if op>12 or g<2 else D[min(g,27)]
        rows.append(row)
    print('FIT '+json.dumps({'piece':name,'size':[W,H],'stretch':[round(float(x),2) for x in k],'rows':rows}),flush=True)
