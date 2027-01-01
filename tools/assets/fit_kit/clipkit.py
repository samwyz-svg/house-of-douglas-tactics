# Officer's clips onto a new MeshyRig body, and the GLB writer. exec'd by men.py (needs W,W2,JN,U).
def rel(a,b,rg,off):
    o={}
    for f in np.linspace(0,.95,12):
        q,h=at(a,S0,f*end(a)); p,g=at(b,rg,((f+off)%1)*end(b))
        for n in q:
            if n in p: o.setdefault(n,[]).append(q[n].inv()*p[n])
    return o
def best(a,b,rg):
    r=[]
    for off in np.arange(0,1,1/24):
        o=rel(a,b,rg,off); r.append((sum(np.mean([(R.concatenate(v).mean().inv()*x).magnitude() for x in v]) for v in o.values()),off))
    print('phase',min(r),r[0]); return min(r)[1]
# ---- clips
def rig(g):
    j=g.j; N=[x.get('name') for x in j['nodes']]; joints=[N[i] for i in j['skins'][0]['joints']]; par={N[c]:N[p] for c,p in g.par.items()}; order=[]
    def add(n):
        if n in order or n not in joints: return
        if par.get(n) in joints: add(par[n])
        order.append(n)
    [add(n) for n in joints]; X={n:(np.array(j['nodes'][N.index(n)].get('translation',[0,0,0]),float),np.array(j['nodes'][N.index(n)].get('rotation',[0,0,0,1]),float)) for n in order}
    an={}
    for a in j['animations']:
        ch={}
        for c in a['channels']:
            s=a['samplers'][c['sampler']]; ch[(N[c['target']['node']],c['target']['path'])]=(np.array(g.acc(s['input'])),np.array(g.acc(s['output'])).astype(float))
        an[a.get('name')]=ch
    return dict(order=order,par=par,rest=X,an=an)
def at(ch,rg,t):
    q={};
    for n in rg['order']:
        k=(n,'rotation'); r=rg['rest'][n][1]
        if k in ch:
            T,V=ch[k]; i=np.clip(np.searchsorted(T,t)-1,0,max(len(T)-2,0))
            if len(T)>1: w=np.clip((t-T[i])/(T[i+1]-T[i]),0,1); a,b=V[i],V[i+1]; b=-b if a@b<0 else b; r=a*(1-w)+b*w; r/=np.linalg.norm(r)
            else: r=V[0]
        p=rg['par'].get(n); q[n]=(q[p]*R.from_quat(r)) if p in q else R.from_quat(r)
    T,V=ch.get(('Hips','translation'),(np.array([0.]),rg['rest']['Hips'][0][None])); h=np.array([np.interp(t,T,V[:,k]) for k in range(3)]); return q,h
TW=rig(W); TR=rig(W2); pick=lambda an,k:next((v for n,v in an.items() if n and k in n),list(an.values())[0]); w_=pick(TW['an'],'Walk'); r_=pick(TR['an'],'Run')
S0=rig(G(U+'house_officer.glb')); S1=rig(G(U+'clips/house_officer.glb')); end=lambda c:max(v[0].max() for v in c.values())
seen={}; hs=[];ht=[]
for a,b,rg in((S0['an']['Walk'],w_,TW),(S0['an']['Run'],r_,TR)):
    off=best(a,b,rg)
    for f in np.linspace(0,.95,12):
        q,h=at(a,S0,f*end(a)); p,g=at(b,rg,((f+off)%1)*end(b)); hs.append(h);ht.append(g*100)
        for n in q:
            if n in p: seen.setdefault(n,[]).append((q[n].inv()*p[n]))
fitq={n:R.concatenate(v).mean() for n,v in seen.items()}
print('fit deg',{n:round(float(np.degrees(max((fitq[n].inv()*x).magnitude() for x in v))),1) for n,v in seen.items()})
hs,ht=np.array(hs),np.array(ht); hr=ht[:,1].mean()/hs[:,1].mean(); shift=(ht-hs).mean(0); print('hips',hr,shift)
def curl(n): # half-closed hands
    if 'Hand' in n and n[-1] in '123' : return R.from_rotvec([0,0,0])
    return None
def retarget(ch,rg):
    L=end(ch); T=np.linspace(0,L,max(2,int(round(L*20))+1)); out={n:[] for n in TW['order']}; H=[]
    for t in T:
        q,h=at(ch,rg,t); g={}
        for n in TW['order']:
            p=TW['par'].get(n); l=R.from_quat(TW['rest'][n][1])
            if n in q and n in fitq: g[n]=q[n]*fitq[n]; l=(g[p].inv()*g[n]) if p in g else g[n]
            else: g[n]=g[p]*l
            v=l.as_quat(); out[n].append(-v if out[n] and out[n][-1]@v<0 else v)
        H.append([h[0]+shift[0],h[1]*hr,h[2]+shift[2]])
    return T,{n:np.array(v) for n,v in out.items() if n in fitq},np.array(H)
def native(ch,rg):
    o={k[0]:v for k,v in ch.items() if k[1]=='rotation'}; return o,ch[('Hips','translation')]
# ---- writing
class Out:
    def __init__(s): s.b=bytearray(); s.j=dict(asset={'version':'2.0','generator':'tools/assets/fit_kit'},scene=0,scenes=[{'nodes':[0]}],nodes=[],meshes=[],skins=[],accessors=[],bufferViews=[],materials=[],textures=[],images=[],samplers=[{}],animations=[])
    def raw(s,d):
        while len(s.b)%4: s.b.append(0)
        s.j['bufferViews'].append(dict(buffer=0,byteOffset=len(s.b),byteLength=len(d))); s.b+=d; return len(s.j['bufferViews'])-1
    def acc(s,a,ty):
        ct={np.dtype(np.float32):5126,np.dtype(np.uint8):5121,np.dtype(np.uint32):5125,np.dtype(np.uint16):5123}[a.dtype]; e=dict(bufferView=s.raw(a.tobytes()),componentType=ct,count=len(a),type=ty)
        if ty in('VEC3','SCALAR'): x=a.reshape(len(a),-1); e['min']=x.min(0).tolist(); e['max']=x.max(0).tolist()
        s.j['accessors'].append(e); return len(s.j['accessors'])-1
    def tex(s,im,size):
        f=io.BytesIO(); im.convert('RGB').resize((size,size),Image.LANCZOS).save(f,'JPEG',quality=90); s.j['images'].append(dict(bufferView=s.raw(f.getvalue()),mimeType='image/jpeg',name=f'tx{len(s.j["images"])}')); s.j['textures'].append(dict(source=len(s.j['images'])-1,sampler=0)); return dict(index=len(s.j['textures'])-1)
    def mat(s,m,name,size): s.j['materials'].append(dict(name=name,pbrMetallicRoughness=dict(baseColorTexture=s.tex(m['base'],size),metallicRoughnessTexture=s.tex(m['orm'],size//2)),normalTexture=s.tex(m['nrm'],size//2))); return len(s.j['materials'])-1
    def skel(s):
        s.ix={n:i+1 for i,n in enumerate(TW['order'])}; s.j['nodes'].append(dict(name='Armature',scale=[.01]*3,children=[1])); GL={}
        for n in TW['order']:
            t,q=TW['rest'][n]; m=np.eye(4); m[:3,:3]=R.from_quat(q).as_matrix(); m[:3,3]=t*100; p=TW['par'].get(n); GL[n]=(GL[p] if p in GL else np.diag([.01,.01,.01,1]))@m
            s.j['nodes'].append(dict(name=n,translation=(t*100).tolist(),rotation=q.tolist())); ch=[s.ix[c] for c in TW['order'] if TW['par'].get(c)==n]
            if ch: s.j['nodes'][-1]['children']=ch
        s.j['skins'].append(dict(joints=[s.ix[n] for n in JN],skeleton=1,inverseBindMatrices=s.acc(np.array([np.linalg.inv(GL[n]).T for n in JN],np.float32),'MAT4')))
    def mesh(s,name,Pm,Tm,Wm,F,mat):
        us,iv=np.unique(F,return_inverse=True); F=iv.reshape(-1,3); Pm,Tm,Wm=Pm[us],Tm[us],Wm[us]
        u,inv=np.unique(np.round(Pm,5),axis=0,return_inverse=True); inv=inv.ravel(); fn=np.cross(Pm[F[:,1]]-Pm[F[:,0]],Pm[F[:,2]]-Pm[F[:,0]]); N=np.zeros_like(u); [np.add.at(N,inv[F[:,k]],fn) for k in range(3)]; N=N[inv]; N/=np.linalg.norm(N,axis=1)[:,None]+1e-12
        o=np.argsort(-Wm,1)[:,:4]; w=np.take_along_axis(Wm,o,1); w/=w.sum(1)[:,None]
        s.j['meshes'].append(dict(name=name,primitives=[dict(attributes=dict(POSITION=s.acc(Pm.astype(np.float32),'VEC3'),NORMAL=s.acc(N.astype(np.float32),'VEC3'),TEXCOORD_0=s.acc(Tm.astype(np.float32),'VEC2'),JOINTS_0=s.acc(o.astype(np.uint8),'VEC4'),WEIGHTS_0=s.acc(w.astype(np.float32),'VEC4')),indices=s.acc(F.astype(np.uint32).ravel(),'SCALAR'),material=mat)]))
        s.j['nodes'].append(dict(name=name,mesh=len(s.j['meshes'])-1,skin=0)); s.j['nodes'][0]['children'].append(len(s.j['nodes'])-1)
    def anim(s,name,tracks):
        a=dict(name=name,channels=[],samplers=[])
        for n,p,T,V in tracks: a['samplers'].append(dict(input=s.acc(np.asarray(T,np.float32),'SCALAR'),output=s.acc(np.asarray(V,np.float32),'VEC3' if p=='translation' else 'VEC4'),interpolation='LINEAR')); a['channels'].append(dict(sampler=len(a['samplers'])-1,target=dict(node=s.ix[n],path=p)))
        s.j['animations'].append(a)
    def save(s,f):
        while len(s.b)%4: s.b.append(0)
        s.j['buffers']=[dict(byteLength=len(s.b))]; j={k:v for k,v in s.j.items() if v!=[]}; t=json.dumps(j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4)
        open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(t)+len(s.b))+struct.pack('<II',len(t),0x4E4F534A)+t+struct.pack('<II',len(s.b),0x4E4942)+s.b); print(f,os.path.getsize(f)//1024,'KB')
ret=lambda c,rg:(lambda T,o,H:[('Hips','translation',T,H)]+[(n,'rotation',T,v) for n,v in o.items()])(*retarget(c,rg))
def nat(ch): o,(T,V)=native(ch,None); return [('Hips','translation',T,V*100)]+[(n,'rotation',a,b) for n,(a,b) in o.items() if n in fitq]
