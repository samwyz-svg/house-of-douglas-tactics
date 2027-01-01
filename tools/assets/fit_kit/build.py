from fit import *; import os
U='/home/user/house-of-douglas-tactics/art/units/'
def dressed(d): # body faces that show, given a tunic
    T,F,A,X=d['uw']; gp,gn=samples(T,F,80000); dist,_=cKDTree(gp).query(P); lo=T[d['uw'][0][:,1]<2][:,1].min()
    y=P[:,1]; armt=np.zeros(len(P)); s=np.abs(P[:,0]); l1=np.linalg.norm(EL-SH); l2=np.linalg.norm(WR-EL); Q=P*np.c_[np.sign(P[:,0]),np.ones(len(P)),np.ones(len(P))]
    t1=(Q-SH)@((EL-SH)/l1); t2=(Q-EL)@((WR-EL)/l2)+l1; at=np.where(t1>l1,t2,t1)
    cov=(dist<.06)&np.where(wa>.5,at<d['cuff']-.045,(y>lo+.05)&((y<1.425)|(s>.10)))&(wh<.3)
    if d['name'].startswith('Exped'): cov&=~((P[:,2]>.0)&(y>1.33)&(s<.09))
    hair=(P[:,1]>1.695)
    return B['F'][~(cov[B['F']].all(1))&~hair[B['F']].all(1)]
def belt(name,place,iters,layer,eps):
    M=G(f'gear/{name}.glb').mesh(); u,inv,F,E,A=weld(M); T=place(u)
    for _ in range(iters):
        T=push(T,A,layer,eps,6,None,.16,.12)
    if name.startswith('Leather'):   # lay the back strap on the outermost coat
        S=BIG[0]; bk=S[S[:,2]<-.02]; bk=bk[abs(bk[:,0])<.2]; t2=cKDTree(bk[:,:2]); cz=.0
        lo_=np.array([bk[i,2].min() if len(i) else 9 for i in t2.query_ball_point(T[:,:2],.012)])
        n=G(f'gear/{name}.glb'); mid=(T[:,2].min()+T[:,2].max())/2; side=(T[:,2]<-.02)&(lo_<9); c0=T[:,2].copy()
        need=np.where(side,lo_-.004-T[:,2],0); need=np.minimum(need,0)
        for _k in range(12): need=np.minimum(need,np.asarray(smooth(A,need[:,None],1))[:,0])
        T[:,2]+=need; print('strap moved back by up to',-need.min())
    X=np.zeros((len(u),len(JN))); ix=np.where(wa<.3)[0]; d_,i=cKDTree(P[ix]).query(T,k=12); q=1/(d_+.01); q/=q.sum(1)[:,None]; X=smooth(A,np.einsum('nk,nkj->nj',q,SW[ix][i]),15); X/=X.sum(1)[:,None]
    return dict(M=M,P=T[inv],W=X[inv])
allT=[samples(d['uw'][0],d['uw'][1],50000) for d in D.values()]
BIG=(np.concatenate([a for a,_ in allT]),np.concatenate([b for _,b in allT]))
def ring(y,q): # extents of the dressed torso near height y
    p=np.concatenate([d['uw'][0][d['wt']<.05] for d in D.values()]); s=p[abs(p[:,1]-y)<.03]; return s.min(0),s.max(0)
def gb(u):
    lo,hi=ring(1.0,0); print('waist',lo,hi); c=(lo+hi)/2; h=(hi-lo)/2+.012; r=u[u[:,1]>.3]; rl,rh=r.min(0),r.max(0); rc=(rl+rh)/2; rr=(rh-rl)/2
    return np.c_[(u[:,0]-rc[0])/rr[0]*h[0]+c[0],1.0+(u[:,1]-.45)*.215,(u[:,2]-rc[2])/rr[2]*h[2]+c[2]]
def bd(u):
    lo,hi=ring(1.15,0); c=(lo+hi)/2; h=(hi-lo)/2+.012; return np.c_[u[:,0]*.165-.015,1.245+u[:,1]*.275,(u[:,2]-(u[:,2].min()+u[:,2].max())/2)/.357*(h[2]*1.02)+c[2]]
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
K={'gunbelt':belt('GunbeltHolster1600Remesh',gb,2,BIG,.006),'bandolier':belt('LeatherBandolier1600Remesh',bd,4,BIG,.010)}
hd=P[(wh>.6)]; print('head',hd.min(0),hd.max(0))
M=G('gear/OldStetson1600Remesh.glb').mesh(); hp=M['POSITION']*np.array([.215,.215,.215]); hp=hp+[0,1.735,hd[:,2].mean()+.0]; Xh=np.zeros((len(hp),len(JN)));Xh[:,headi]=1; K['hat']=dict(M=M,P=hp,W=Xh)

RW=U+'raw/items/'
def extra(f,fn,it,eps,far,cap,ok,sk,tint=None,layer=None):
    M=G(RW+f+'.glb').mesh(); u,inv,F,E,A=weld(M); T=fn(u); ly=layer or BIG
    for _ in range(it): T=push(T,A,ly,eps,6,None,far,cap)
    if tint is not None: a=np.asarray(M['base'].convert('RGB')).astype(float); g=a.mean(2,keepdims=True); M['base']=Image.fromarray(np.clip((a*.45+g*.55)*tint,0,255).astype(np.uint8))
    ix=np.where(ok)[0]; d_,i=cKDTree(P[ix]).query(T,k=12); q=1/(d_+.01); q/=q.sum(1)[:,None]; X=smooth(A,np.einsum('nk,nkj->nj',q,SW[ix][i]),sk); X/=X.sum(1)[:,None]
    return dict(M=M,P=T[inv],W=X[inv])
def pon(u): return np.c_[u[:,0]*.46,1.50+(u[:,1]-u[:,1].max())*.44,u[:,2]*.62-.02]
K['poncho']=extra('poncho',pon,8,.030,.25,.16,wh<.2,25)
_W=K['poncho']['W'].copy(); _sp=JN.index('Spine02')
for _n,_j in enumerate(JN):
    _keep={'LeftArm':.35,'RightArm':.35,'LeftForeArm':0,'RightForeArm':0,'LeftHand':0,'RightHand':0,'LeftUpLeg':.3,'RightUpLeg':.3,'LeftLeg':0,'RightLeg':0}.get(_j)
    if _keep is not None: _W[:,_sp]+=_W[:,_n]*(1-_keep); _W[:,_n]*=_keep
K['poncho']['W']=_W
_pp=K['poncho']['P']; _pt=cKDTree(_pp)
def _cov(Q):
    o=np.zeros(len(Q),bool)
    for i,nb in enumerate(_pt.query_ball_point(Q,.12)):
        if nb: d=_pp[nb]-Q[i]; o[i]=(np.linalg.norm(d,axis=1).min()<.09)&((d[:,1]<-.05).sum()>1)&(1.06<Q[i,1]<1.47)
    return o
_d=D['canvas']; _c=_cov(_d['P']); _f=np.asarray(_d['M']['F']).reshape(-1,3); _f=_f[~_c[_f].all(1)]; print('sleeves left',len(_f))
K['coat_poncho']=dict(M=dict(_d['M'],F=_f),P=_d['P'],W=_d['W'])
K['scarf']=extra('scarf_yellow_knot',lambda u:np.c_[u[:,0]*.165,1.545+(u[:,1]-u[:,1].max())*.15,u[:,2]*.15-.005],4,.012,.1,.08,(wa<.2)&(P[:,1]>1.2)&(P[:,1]<1.56),6,np.array([.80,.72,.62]))
def hatx(f,s,y,tint=None):
    M=G(RW+f+'.glb').mesh(); 
    if tint: a=np.asarray(M['orm'].convert('RGB')).copy(); a[...,1]=np.maximum(a[...,1],225); M['orm']=Image.fromarray(a); b=np.asarray(M['base'].convert('RGB')).astype(float); M['base']=Image.fromarray(np.clip(b*tint,0,255).astype(np.uint8))
    return dict(M=M,P=M['POSITION']*np.array(s)+[0,y,hd[:,2].mean()],W=np.repeat(Xh[:1],len(M['POSITION']),0))
K['hat_feather']=hatx('hat_feathered',(.215,.215,.215),1.735,[1,1,1]); K['hat_battered']=hatx('hat_battered',(.235,.215,.205),1.72,[.62,.85,.72]); K['hat_sombrero']=hatx('hat_sombrero',(.27,.25,.27),1.72)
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
TW=rig(W); TR=rig(G(glob.glob('raw/*unning.glb')[0])); w_=list(TW['an'].values())[0]; r_=list(TR['an'].values())[0]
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
o=Out(); o.skel(); bm=o.mat(B,'body',1024); tri={}
for k,d in D.items():
    f=dressed(d); tri[k]=len(f)+len(d['M']['F']); o.mesh('body_'+k,P,B['TEXCOORD_0'],SW,f,bm); o.mesh('coat_'+k,d['P'],d['M']['TEXCOORD_0'],d['W'],d['M']['F'],o.mat(d['M'],k,1024))
for k,d in K.items(): o.mesh(k,d['P'],d['M']['TEXCOORD_0'],d['W'],d['M']['F'],o.mat(d['M'],k,512))
print('triangles with hat and both belts',{k:v+sum(len(x['M']['F']) for x in K.values()) for k,v in tri.items()})
o.anim('Idle',ret(S0['an']['Idle'],S0)); o.anim('Walk',nat(w_)); o.anim('Run',nat(r_)); o.save(U+'texan.glb')
c=Out(); c.skel(); c.mesh('clips',np.array([[0,0,0],[.001,0,0],[0,.001,0]]),np.zeros((3,2)),np.eye(len(JN))[[JN.index('Hips')]*3],np.array([[0,1,2]]),0); c.j['meshes'][0]['primitives'][0].pop('material')
for n,ch in S1['an'].items(): c.anim(n,ret(ch,S1))
c.save(U+'clips/texan.glb')
def full(k,v,w): d=D[k]; return splat([dict(B,F=dressed(d))]+([] if 'poncho' in w else [dict(d['M'],POSITION=d['P'])])+[dict(K[x]['M'],POSITION=K[x]['P']) for x in w],v,600,-.03,1.95,.5)
a=row([full('canvas',v,('coat_poncho','poncho','gunbelt','hat_sombrero')) for v in 'fbl']);b=row([full('blue',v,('scarf','gunbelt','hat_feather')) for v in 'fbl']);c=row([full('khaki',v,('scarf','gunbelt','hat_battered')) for v in 'fb'])
q=Image.new('RGB',(a.width+c.width,1200));q.paste(a,(0,0));q.paste(b,(0,600));q.paste(c,(a.width,0));q.save('k.png')
