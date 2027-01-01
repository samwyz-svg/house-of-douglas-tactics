# blender -b -P measure.py -- a.glb b.glb .. : whole size, and the walls' own footprint at several heights (x0,x1,y0,y1), native units
import bpy,sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bakelib import *
for src in sys.argv[sys.argv.index('--')+1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    o=load_src(src); me=o.data; n=len(me.vertices); co=np.empty(n*3,'f'); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)
    me.calc_loop_triangles(); t=np.empty(len(me.loop_triangles)*3,'i'); me.loop_triangles.foreach_get('vertices',t); P=co[t.reshape(-1,3)]
    s=co.max(0)-co.min(0); z0=co[:,2].min(); print('PIECE',os.path.basename(src)[:-4],'size',np.round(s,3).tolist(),'min',np.round(co.min(0),3).tolist())
    nr=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); ar=np.linalg.norm(nr,axis=1)/2+1e-12; nn=nr/(2*ar[:,None]); c=P.mean(1); mid=(co.max(0)+co.min(0))/2
    out=[]
    for ax in (0,1):       # the plane where most outward-facing wall lies, each side
        for sg in (-1,1):
            k=(nn[:,ax]*sg>.9); h,e=np.histogram(c[k,ax],bins=160,range=(co[:,ax].min(),co[:,ax].max()),weights=ar[k]); i=h.argmax(); out.append(round(float((e[i]+e[i+1])/2),3))
    k=nn[:,2]>.9; h,e=np.histogram(c[k,2]-z0,bins=100,weights=ar[k]); top=[(round(float(e[i]),2),round(float(h[i]),2)) for i in h.argsort()[::-1][:4]]
    print('  walls x',out[:2],'y',out[2:],'floors',top,flush=True)
