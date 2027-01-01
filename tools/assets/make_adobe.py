# blender -b -P make_adobe.py -- src.glb out.glb name triangles picture_px scale [cut_x] [tone]
# Thins a Meshy building, bakes new pictures from the original, sizes it in metres, feet on the ground.
import bpy,bmesh,sys,os
import numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bakelib import *
a=sys.argv[sys.argv.index('--')+1:]; src,dst,name,tris,px,scale=a[:6]; cut=float(a[6]) if len(a)>6 else None
def tone(c):
    '''orange plaster to sun-bleached mud; leaves, wood and glass stay'''
    mx=c.max(2);mn=c.min(2);s=(mx-mn)/np.maximum(mx,1e-3); w=np.clip((s-.38)/.2,0,1)*np.clip((mx-.38)/.2,0,1)*(c[:,:,0]>c[:,:,1])*(c[:,:,1]>c[:,:,2])
    l=(c*[.3,.59,.11]).sum(2,keepdims=True); mud=l*np.array([1.22,.97,.70])*.98
    w=w[:,:,None]*.8
    return (c*(1-w)+mud*w).astype('f'),np.zeros(c.shape[:2],'f')
hi=load_src(src)
if cut is not None:
    bm=bmesh.new(); bm.from_mesh(hi.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.x<cut],context='VERTS'); bm.to_mesh(hi.data); bm.free()
lo=dup(hi,name); weld(lo); decimate(lo,int(tris))
bake(hi,lo,name,int(px),cage=.006,dist=.02,samples=1,uvmargin=.003,recolour=tone if 'tone' in a else None)
k=float(scale); co=np.empty(len(lo.data.vertices)*3,'f'); lo.data.vertices.foreach_get('co',co); co=co.reshape(-1,3)
mid=(co.max(0)+co.min(0))/2; mid[2]=co[:,2].min(); lo.data.vertices.foreach_set('co',((co-mid)*k).ravel()); lo.data.update()
export(lo,dst); print('DONE',dst,ntris(lo),[round(float(x),2) for x in (co.max(0)-co.min(0))*k],os.path.getsize(dst)//1024,'KB',flush=True)
