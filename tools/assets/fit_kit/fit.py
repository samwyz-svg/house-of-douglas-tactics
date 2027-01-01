from lib import *; import glob,pickle
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.ndimage import gaussian_filter1d
W=G(glob.glob('raw/*alking.glb')[0]); B=W.mesh(); sk=W.j['skins'][0]; JN=[W.j['nodes'][i]['name'] for i in sk['joints']]
P=B['POSITION'].astype(float); SW=np.zeros((len(P),len(JN)))
for k in range(4): np.add.at(SW,(np.arange(len(P)),B['JOINTS_0'][:,k].astype(int)),B['WEIGHTS_0'][:,k])
def isarm(n,side): return n.startswith(side) and any(q in n for q in('Arm','Hand'))
armL=np.array([isarm(n,'Left') for n in JN]); armR=np.array([isarm(n,'Right') for n in JN]); arm=armL|armR
wa=SW[:,arm].sum(1); wL=SW[:,armL].sum(1); wR=SW[:,armR].sum(1); headi=JN.index('Head'); wh=SW[:,headi]
SH=np.array([.171,1.347,-.048]); EL=np.array([.267,1.135,-.048]); WR=np.array([.376,.909,.014])
def sm(x): x=np.clip(x,0,1); return x*x*(3-2*x)
def weld(m):
    u,inv=np.unique(np.round(m['POSITION'],5),axis=0,return_inverse=True); inv=inv.ravel(); F=inv[m['F']]; E=np.r_[F[:,:2],F[:,1:],F[:,[2,0]]]; E=np.r_[E,E[:,::-1]]
    A=coo_matrix((np.ones(len(E)),E.T),(len(u),)*2).tocsr(); A.data[:]=1; return u.astype(float),inv,F,E,A
def smooth(A,x,n,l=.5):
    D=diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
    for _ in range(n): x=(1-l)*x+l*(D@x)
    return x
def samples(P,F,dens=60000):
    a=P[F]; c=np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]); ar=np.linalg.norm(c,axis=1); nn=c/np.maximum(ar,1e-12)[:,None]; r=np.random.default_rng(1); k=r.choice(len(F),dens,p=ar/ar.sum()); q=r.random((dens,2)); f=q.sum(1)>1; q[f]=1-q[f]; w=np.c_[1-q.sum(1),q]; return (a[k]*w[:,:,None]).sum(1),nn[k]
def prof(y,v,w,ys,q=.99,bw=.02):
    lo=[];hi=[]
    for t in ys:
        s=v[(abs(y-t)<bw)&w]
        if len(s)<6: lo.append(np.nan);hi.append(np.nan)
        else: lo.append(np.quantile(s,1-q)); hi.append(np.quantile(s,q))
    lo,hi=map(np.array,(lo,hi)); g=~np.isnan(lo); return np.interp(ys,ys[g],lo[g]),np.interp(ys,ys[g],hi[g])
YS=np.arange(.70,1.52,.01)
def push(u,A,surf,eps,n=8,mask=None,far=.07,cap=.05):
    sp,sn=surf; T=cKDTree(sp)
    for _ in range(n):
        d,i=T.query(u,k=6); sd=np.einsum('nki,nki->nk',u[:,None]-sp[i],sn[i]).mean(1); nm=sn[i].mean(1); nm/=np.linalg.norm(nm,axis=1)[:,None]+1e-9
        need=np.where((d[:,0]<far),np.clip(eps-sd,0,cap),0)
        if mask is not None: need=need*mask
        dv=nm*need[:,None]; dv=np.maximum(abs(smooth(A,dv,3)),0)*np.sign(smooth(A,dv,3)); dv=np.where(need[:,None]>0,nm*need[:,None]*.6+dv*.4,dv); u=u+dv
    return u
def tunic(name,S,C,armpit,long,sy=.37,top=1.50,m=.012):
    M=G(f'gear/{name}.glb').mesh(); u,inv,F,E,A=weld(M); y0=top-.95*sy
    # sleeves by distance along the cloth from the cuff
    L=np.linalg.norm(u[E[:,0]]-u[E[:,1]],axis=1); g=coo_matrix((L,E.T),(len(u),)*2).tocsr(); wt=np.zeros(len(u)); Sd=[]
    o=u*np.array([.40,sy,.40])+[0,y0,0]; out=o.copy()
    S=np.array(S);C=np.array(C)
    for sg in(1,-1):
        c=C*[sg,1,1]; s=S*[sg,1,1]; near=np.where((np.linalg.norm((u-c)[:,:2],axis=1)<.13)&(u[:,0]*sg>.25))[0]; d=dijkstra(g,indices=near,min_only=True)
        wS=1-sm((d-armpit+.10)/.30); wS[u[:,0]*sg<.12]=0; Sd.append(wS)
    Sd=np.array(Sd); wt=Sd.max(0); tor=wt<.05
    gy=o[:,1]; bl,bh=prof(P[:,1],P[:,0],wa<.3,YS); zl,zh=prof(P[:,1],P[:,2],(wa<.3),YS); gl,gh=prof(gy,o[:,0],tor,YS); hl,hh=prof(gy,o[:,2],tor,YS)
    fx=np.clip(((bh-bl)/2+m)/((gh-gl)/2),.92,1.35); fz=np.clip(((zh-zl)/2+m)/((hh-hl)/2),.92,1.6); f=lambda a:gaussian_filter1d(a,5)
    top_=YS>1.40; bot=YS<.90; fx[bot]=fx[~bot][0]; fz[bot]=fz[~bot][0]; cg0=(hl+hh)/2; hl[bot]=hh[bot]=cg0[~bot][0]; cb0=(zl+zh)/2; zl[bot]=zh[bot]=cb0[~bot][0]; fx[top_]=fx[~top_][-1]; fz[top_]=fz[~top_][-1]
    fx,fz,cg,cb=f(np.maximum(fx,f(fx))),f(np.maximum(fz,f(fz))),f((hl+hh)/2),f((zl+zh)/2); I=lambda a:np.interp(gy,YS,a)
    T=np.c_[o[:,0]*I(fx),o[:,1],(o[:,2]-I(cg))*I(fz)+I(cb)]
    # sleeves: along the arm
    for k,sg in enumerate((1,-1)):
        w=Sd[k]; use=w>0; mir=np.array([sg,1,1]); v=o[use]*mir; s=S*[.40,sy,.40]+[0,y0,0]; c=C*[.40,sy,.40]+[0,y0,0]
        ax=c-s; Lg=np.linalg.norm(ax); ax/=Lg; t=(v-s)@ax; off=v-s-t[:,None]*ax
        ts=np.linspace(0,Lg*1.02,14); cen=np.array([off[(abs(t-a)<Lg/9)&(w[use]>.9)].mean(0) if ((abs(t-a)<Lg/9)&(w[use]>.9)).sum()>5 else [np.nan]*3 for a in ts])
        for q_ in range(3): g_=~np.isnan(cen[:,q_]); cen[:,q_]=gaussian_filter1d(np.interp(ts,ts[g_],cen[g_,q_]),1.2)
        off=off-np.c_[[np.interp(t,ts,cen[:,q_]) for q_ in range(3)]].T*sm((t/Lg-.1)/.3)[:,None]
        chain=[SH+[.004,.012,.012],EL,WR]; l1=np.linalg.norm(EL-SH); l2=np.linalg.norm(WR-EL); tgt=(l1+l2+.0) if long else l1*{'ExpeditionTunic6000Remesh':.72}.get(name,1.12)
        tt=t*tgt/Lg; d1=(EL-SH)/l1; d2=(WR-EL)/l2; b=sm((tt-l1+.05)/.1); pos=np.where(tt[:,None]<l1,chain[0]+d1*tt[:,None],EL+d2*(tt-l1)[:,None]); pos=np.where((abs(tt-l1)<.05)[:,None],((1-b)[:,None]*(chain[0]+d1*tt[:,None])+b[:,None]*(EL+d2*(tt-l1)[:,None])),pos)
        r=lambda d:R.align_vectors([d],[ax])[0].as_matrix(); off=(1-b)[:,None]*(off@r(d1).T)+b[:,None]*(off@r(d2).T)
        q=(pos+off)*mir; T[use]=T[use]*(1-w[use])[:,None]+q*w[use][:,None]
    T=push(T,A,BS,.006,10)
    T=T+(smooth(A,T,2,.3)-T)*.3
    # skin weights from the body beneath
    X=np.zeros((len(u),len(JN)))
    for grp,w in((wa<.35,1-wt),(wa>.02,wt)):
        ix=np.where(grp&(wh<.2))[0]; d,i=cKDTree(P[ix]).query(T,k=8); q=1/(d+.004); q/=q.sum(1)[:,None]; X+=w[:,None]*np.einsum('nk,nkj->nj',q,SW[ix][i])
    X[:,JN.index('Head')]=0; X=smooth(A,X,10); X/=X.sum(1)[:,None]
    return dict(M=M,P=T[inv],W=X[inv],inv=inv,uw=(T,F,A,X),name=name,wt=wt,cuff=tgt)
BS=samples(P,B['F'])
D={}
D['khaki']=tunic('ExpeditionTunic6000Remesh',(.50,.62,.0),(-0+.70,.08,.0),.62,False)
D['canvas']=tunic('USFrontierBlouse6000Remesh',(.50,.58,.0),(.80,-.90,.0),1.55,True)
D['blue']=tunic('USM1883Shirt6000Remesh',(.50,.58,.0),(.77,-.32,.0),1.0,False)
D['tunic98']=tunic('USM1898Tunic6000Remesh',(.50,.58,.0),(.74,-.86,.0),1.50,True)
pickle.dump((D,JN,SW),open('fit.pkl','wb'))
if __name__=='__main__':
    r=[]
    for k,d in D.items():
        g=dict(d['M'],POSITION=d['P']); r.append(row([splat([B,g],v,520,.7,1.8,.5) for v in 'fbl'])); print(k,d['P'].min(0),d['P'].max(0))
    a=row(r[:2]);b=row(r[2:]);o=Image.new('RGB',(a.width,1040));o.paste(a,(0,0));o.paste(b,(0,520));o.save('f.png'); print(o.size)
