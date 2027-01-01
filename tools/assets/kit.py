# blender -b -P kit.py -- src.glb outdir name triangles picture_px : thin one kit piece, bake its pictures, keep its own scale
import bpy,sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bakelib import *
src,out,name,tris,px=sys.argv[sys.argv.index('--')+1:][:5]
hi=load_src(src); n=ntris(hi); lo=dup(hi,name); weld(lo); decimate(lo,int(tris))
d=max(hi.dimensions); bake(hi,lo,name,int(px),cage=.008*d,dist=.03*d,samples=1,uvmargin=.003)
co=np.empty(len(lo.data.vertices)*3,'f'); lo.data.vertices.foreach_get('co',co); co=co.reshape(-1,3); mid=(co.max(0)+co.min(0))/2; mid[2]=co[:,2].min()
lo.data.vertices.foreach_set('co',(co-mid).ravel()); lo.data.update(); dst=f'{out}/{name}.glb'; export(lo,dst)
print('DONE',name,n,'->',ntris(lo),[round(float(x),3) for x in co.max(0)-co.min(0)],os.path.getsize(dst)//1024,'KB',flush=True)
