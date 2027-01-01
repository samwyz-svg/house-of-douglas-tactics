# blender -b -P kit_awning.py -- src.glb outdir name roof_triangles picture_px : a roof on four posts; the posts are made afresh as plain poles
import bpy,sys,os,bmesh,math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bakelib import *
src,out,name,tris,px=sys.argv[sys.argv.index('--')+1:][:5]
hi=load_src(src); n=ntris(hi)
def cos(o):
    c=np.empty(len(o.data.vertices)*3,'f'); o.data.vertices.foreach_get('co',c); return c.reshape(-1,3)
c=cos(hi); lo3,hi3=c.min(0),c.max(0); H=hi3[2]-lo3[2]; mid=(lo3+hi3)/2; cut=lo3[2]+.74*H
posts=[]
for sx in(-1,1):
    for sy in(-1,1):
        q=c[(c[:,0]*sx>mid[0]*sx)&(c[:,1]*sy>mid[1]*sy)]; rings=[]
        for a,b in((0,.02),(.03,.06),(.06,.10),(.25,.35),(.45,.55),(.62,.70)):
            s=q[(q[:,2]>=lo3[2]+a*H)&(q[:,2]<=lo3[2]+b*H)]
            m=np.median(s[:,:2],0); m=(np.percentile(s[:,:2],3,0)+np.percentile(s[:,:2],97,0))/2
            r=float(np.percentile(np.linalg.norm(s[:,:2]-m,axis=1),85)); rings.append((m,r,lo3[2]+((a+b)/2 if a else 0)*H))
        rings.append((rings[-1][0],rings[-1][1],lo3[2]+.95*H)); posts.append(rings); print('POST',[(round(float(r[1]),3),round(float(r[2]),2)) for r in rings])
lo=dup(hi,name); bm=bmesh.new(); bm.from_mesh(lo.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.z<cut],context='VERTS'); bm.to_mesh(lo.data); bm.free()
weld(lo); decimate(lo,int(tris))
bm=bmesh.new(); bm.from_mesh(lo.data); N=10
for rings in posts:
    R=[[bm.verts.new((m[0]+r*math.cos(2*math.pi*k/N),m[1]+r*math.sin(2*math.pi*k/N),z)) for k in range(N)] for m,r,z in rings]
    for a,b in zip(R,R[1:]):
        for k in range(N): bm.faces.new((a[k],a[(k+1)%N],b[(k+1)%N],b[k])).smooth=True
bm.to_mesh(lo.data); bm.free(); lo.data.update()
d=max(hi.dimensions); bake(hi,lo,name,int(px),cage=.02*d,dist=.06*d,samples=1,uvmargin=.003)
co=cos(lo); mid=(co.max(0)+co.min(0))/2; mid[2]=co[:,2].min()
lo.data.vertices.foreach_set('co',(co-mid).ravel()); lo.data.update(); dst=f'{out}/{name}.glb'; export(lo,dst)
print('DONE',name,n,'->',ntris(lo),[round(float(x),3) for x in co.max(0)-co.min(0)],os.path.getsize(dst)//1024,'KB',flush=True)
