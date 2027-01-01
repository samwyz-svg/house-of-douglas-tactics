import struct,json,io,numpy as np
from PIL import Image
from scipy.spatial.transform import Rotation as R
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class G:
    def __init__(s,f):
        b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=json.loads(b[20:20+n]); s.b=b[20+n+8:]
        s.par={c:i for i,x in enumerate(s.j['nodes']) for c in x.get('children',[])}
    def bv(s,i): v=s.j['bufferViews'][i]; o=v.get('byteOffset',0); return s.b[o:o+v['byteLength']],v.get('byteStride')
    def acc(s,i):
        a=s.j['accessors'][i]; d,st=s.bv(a['bufferView']); t=np.dtype(CT[a['componentType']]); n=NC[a['type']]; o=a.get('byteOffset',0); c=a['count']
        if st and st!=t.itemsize*n: r=np.stack([np.frombuffer(d,t,n,o+k*st) for k in range(c)])
        else: r=np.frombuffer(d,t,n*c,o).reshape(c,n)
        if a.get('normalized'): r=r/np.iinfo(t).max
        return r[:,0] if n==1 else r
    def img(s,k): return Image.open(io.BytesIO(s.bv(s.j['images'][k]['bufferView'])[0]))
    def mesh(s):
        p=s.j['meshes'][0]['primitives'][0]; a=p['attributes']; m={k:np.array(s.acc(v)) for k,v in a.items()}; m['F']=np.array(s.acc(p['indices'])).reshape(-1,3).astype(int)
        mt=s.j['materials'][p.get('material',0)]; tx=lambda t: s.img(s.j['textures'][t['index']]['source'])
        m['base']=tx(mt['pbrMetallicRoughness']['baseColorTexture']); m['orm']=tx(mt['pbrMetallicRoughness']['metallicRoughnessTexture']); m['nrm']=tx(mt['normalTexture']); return m
def splat(meshes,view='f',H=700,lo=0.0,hi=1.95,half=0.6,hold=None):
    s=H/(hi-lo); W=int(2*half*s); Z=np.full((H,W),-9.); C=np.zeros((H,W,3),np.uint8)+60
    for m in meshes:
        P=m['POSITION'];F=m['F'];T=m['TEXCOORD_0'];tex=np.array(m['base'].convert('RGB').resize((512,512)))
        a=P[F];ar=np.linalg.norm(np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]),axis=1); n=np.ceil(ar*s*s*1.6+2).astype(int); k=np.repeat(np.arange(len(F)),n)
        r=np.random.default_rng(0).random((len(k),2)); fl=r.sum(1)>1; r[fl]=1-r[fl]; w=np.c_[1-r.sum(1),r]
        p=(a[k]*w[:,:,None]).sum(1); t=(T[F][k]*w[:,:,None]).sum(1)%1; c=tex[(t[:,1]*511).astype(int),(t[:,0]*511).astype(int)]
        x,z={'f':(p[:,0],p[:,2]),'b':(-p[:,0],-p[:,2]),'l':(-p[:,2],p[:,0]),'r':(p[:,2],-p[:,0])}[view]
        ix=((x+half)*s).astype(int); iy=((hi-p[:,1])*s).astype(int); ok=(ix>=0)&(ix<W)&(iy>=0)&(iy<H); ix,iy,z,c=ix[ok],iy[ok],z[ok],c[ok]
        o=np.argsort(z); ix,iy,z,c=ix[o],iy[o],z[o],c[o]
        zz=np.full((H,W),-9.); zz[iy,ix]=z; cc=np.zeros((H,W,3),np.uint8); cc[iy,ix]=c; u=zz>Z; Z[u]=zz[u]; C[u]=cc[u]
    return Image.fromarray(C)
def row(ims):
    W=sum(i.width for i in ims); o=Image.new('RGB',(W,ims[0].height)); x=0
    for i in ims: o.paste(i,(x,0)); x+=i.width
    return o
