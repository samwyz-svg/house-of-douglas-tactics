# blender -b -P adobe_mask.py -- model.glb name : how tall the walls are over each half-metre square, in half metres ("." open)
import bpy,sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from bakelib import *
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import bmesh
src,name=sys.argv[sys.argv.index('--')+1:][:2]; o=load_src(src); bm=bmesh.new(); bm.from_mesh(o.data); T=BVHTree.FromBMesh(bm)
W,D={'hacienda':(30,20),'adobe_stable':(18,12)}[name]; U=Vector((0,0,1)); print('MASK',name,W,D)
for j in range(D):
    row=''
    for i in range(W):
        hs=[];op=0;n=0
        for a in range(5):
            for b in range(5):
                x=(i-W/2+(a+.5)/5)*.5; y=-(j-D/2+(b+.5)/5)*.5; n+=1     # row 0 = the back (north), glTF z = -y
                t=T.ray_cast(Vector((x,y,20)),-U)[0]; hs.append(t.z if t else 0)
                u=T.ray_cast(Vector((x,y,.9)),U)
                if u[0] is None or u[1].z<0: op+=t is not None and t.z>1.2
        h=sorted(hs)[n//2]; row+='.' if op>n/2 else ('.' if round(h*2)==0 else '%x'%min(15,round(h*2)))
    print('ROW',row)
