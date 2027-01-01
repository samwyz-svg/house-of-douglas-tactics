# Dresses a plain Meshy man in separate clothes: fits, skins and writes one GLB plus his clips.
import sys,os; from lib import *
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix,diags
from scipy.sparse.csgraph import dijkstra
from scipy.ndimage import gaussian_filter1d
U='/home/user/house-of-douglas-tactics/art/units/'; RAW=U+'raw/'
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
def ext(y,v,ys,bw=.025,q=.985):
    lo=[];hi=[]
    for t in ys:
        s=v[abs(y-t)<bw]; lo.append(np.quantile(s,1-q) if len(s)>5 else np.nan); hi.append(np.quantile(s,q) if len(s)>5 else np.nan)
    lo,hi=np.array(lo),np.array(hi); g=~np.isnan(lo); return np.interp(ys,ys[g],lo[g]),np.interp(ys,ys[g],hi[g])
def push(u,A,surf,eps,n=8,mask=None,far=.07,cap=.05):
    sp,sn=surf; T=cKDTree(sp)
    for _ in range(n):
        d,i=T.query(u,k=6); sd=np.einsum('nki,nki->nk',u[:,None]-sp[i],sn[i]).mean(1); nm=sn[i].mean(1); nm/=np.linalg.norm(nm,axis=1)[:,None]+1e-9
        need=np.where(d[:,0]<far,np.clip(eps-sd,0,cap),0)
        if mask is not None: need=need*mask
        v=nm*need[:,None]; s=smooth(A,v,3); u=u+np.where(need[:,None]>0,v*.6+s*.4,s)
    return u
class Man:
    def __init__(s,walk,run):
        s.W=G(RAW+walk+'.glb'); s.W2=G(RAW+run+'.glb'); s.B=s.W.mesh(); k=s.W.j['skins'][0]; s.JN=[s.W.j['nodes'][i]['name'] for i in k['joints']]
        I=s.W.acc(k['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); s.J={n:np.linalg.inv(m)[:3,3] for n,m in zip(s.JN,I)}
        P=s.P=s.B['POSITION'].astype(float); s.SW=np.zeros((len(P),len(s.JN)))
        for k in range(4): np.add.at(s.SW,(np.arange(len(P)),s.B['JOINTS_0'][:,k].astype(int)),s.B['WEIGHTS_0'][:,k])
        arm=np.array([any(q in n for q in('Arm','Hand')) for n in s.JN]); s.wa=s.SW[:,arm].sum(1); s.wh=s.SW[:,s.JN.index('Head')]
        m=lambda n:(s.J['Left'+n]+s.J['Right'+n]*[-1,1,1])/2; s.SH,s.EL,s.WR=m('Arm'),m('ForeArm'),m('Hand')
        s.surf=samples(P,s.B['F'],80000); s.layers=[s.surf]; s.parts={}; s.hide=np.zeros(len(P),bool)
    def out(s): return np.concatenate([a for a,_ in s.layers]),np.concatenate([b for _,b in s.layers])
    def skin(s,T,A,ok,n=8,k=8):
        ix=np.where(ok)[0]; d,i=cKDTree(s.P[ix]).query(T,k=k); q=1/(d+.004); q/=q.sum(1)[:,None]; return np.einsum('nk,nkj->nj',q,s.SW[ix][i])
    def add(s,name,M,T,X,inv,F,size,layer=True,keep=None):
        X=np.maximum(X,0); X/=X.sum(1)[:,None]; fk=M['F'] if keep is None else M['F'][keep]
        s.parts[name]=dict(M=M,P=T[inv],W=X[inv],F=fk,size=size,T=T,WF=F)
        if layer: s.layers.append(samples(T,F if keep is None else F[keep],50000))
    def cover(s,T,F,where,dist=.05):
        gp,_=samples(T,F,80000); d,_=cKDTree(gp).query(s.P); s.hide|=(d<dist)&where
    def top(s,name,f,sc,ytop,S=None,C=None,armpit=.8,m=.010,eps=.006,size=1024,cuff=1.0,lim=(.8,1.5),sx=1.0,hidebody=True,sleeve=1.0):
        M=G(RAW+f+'.glb').mesh(); u,inv,F,E,A=weld(M); sc=np.array([sc*sx,sc,sc]); y0=ytop-u[:,1].max()*sc[1]; o=u*sc+[0,y0,0]; n=len(u); Sd=np.zeros((2,n))
        if S:
            S=np.array([*S,0.]);C=np.array([*C,0.]); ax0=(C-S)[:2]; L0=np.linalg.norm(ax0); ax0/=L0; nin=np.array([ax0[1],-ax0[0]]); nin*=np.sign(-nin[0])
            L=np.linalg.norm(u[E[:,0]]-u[E[:,1]],axis=1); g=coo_matrix((L,E.T),(n,)*2).tocsr()
            for k,sg in enumerate((1,-1)):
                near=np.where((np.linalg.norm((u-C*[sg,1,1])[:,:2],axis=1)<.15)&(u[:,0]*sg>.25))[0]; d=dijkstra(g,indices=near,min_only=True); v=u[:,:2]*[sg,1]-S[:2]; t=v@ax0/L0; q=v@nin
                w=sm((t+.08)/.30)*(1-sm((q-armpit-.02)/.07)); w[d>1.6*L0]=0; w[u[:,0]*sg<.12]=0; Sd[k]=np.clip(smooth(A,w[:,None],2)[:,0],0,1)
        wt=Sd.max(0); tor=wt<.05; YS=np.arange(.72,1.50,.01); lp=s.out()[0]; bd=np.concatenate([s.P[s.wa<.3]]+[p['T'][p['wt']<.05] for p in s.parts.values() if 'wt' in p])
        cols=[]
        for ax in(0,2):
            bl,bh=ext(bd[:,1],bd[:,ax],YS); gl,gh=ext(o[tor,1],o[tor,ax],YS); fx=np.clip(((bh-bl)/2+m)/((gh-gl)/2),*lim); top_=YS>1.38; fx[top_]=fx[~top_][-1]; bot=YS<.90; fx[bot]=np.maximum(fx[bot],fx[~bot][0])
            cb,cg=(bl+bh)/2,(gl+gh)/2
            if ax==0: cb[:]=0;cg[:]=0
            f5=lambda a:gaussian_filter1d(a,5); cols.append((f5(fx),f5(cg),f5(cb)))
        I=lambda a:np.interp(o[:,1],YS,a); T=o.copy()
        for ax,(fx,cg,cb) in zip((0,2),cols): T[:,ax]=(o[:,ax]-I(cg))*I(fx)+I(cb)
        if S is not None:
            SH,EL,WR=s.SH,s.EL,s.WR; l1=np.linalg.norm(EL-SH); l2=np.linalg.norm(WR-EL); tgt=(l1+l2)*cuff
            for k,sg in enumerate((1,-1)):
                w=Sd[k]; use=w>0; mir=np.array([sg,1,1]); v=o[use]*mir; a=S*sc+[0,y0,0]; c=C*sc+[0,y0,0]
                zc=np.median(v[w[use]>.95][:,2]); a[2]=c[2]=zc; ax=c-a; Lg=np.linalg.norm(ax); ax/=Lg; t=(v-a)@ax; off=v-a-t[:,None]*ax
                ts=np.linspace(0,Lg*1.02,14); cen=np.array([(lambda q:off[q].mean(0) if q.sum()>5 else [np.nan]*3)((abs(t-b)<Lg/9)&(w[use]>.9)) for b in ts])
                for q_ in range(3): g_=~np.isnan(cen[:,q_]); cen[:,q_]=gaussian_filter1d(np.interp(ts,ts[g_],cen[g_,q_]),1.2)
                off=(off-np.c_[[np.interp(t,ts,cen[:,q_]) for q_ in range(3)]].T*sm((t/Lg-.1)/.3)[:,None])*sleeve
                tt=t*tgt/Lg; d1=(EL-SH)/l1; d2=(WR-EL)/l2; b=sm((tt-l1+.05)/.1)[:,None]; p1=SH+[.0,.008,.0]+d1*tt[:,None]; p2=EL+d2*(tt-l1)[:,None]
                r=lambda d:R.align_vectors([d],[ax])[0].as_matrix(); q=((1-b)*(p1+off@r(d1).T)+b*(p2+off@r(d2).T))*mir; T[use]=T[use]*(1-w[use])[:,None]+q*w[use][:,None]
        T=push(T,A,s.out(),eps,10); T+=(smooth(A,T,2,.3)-T)*.3
        X=(1-wt)[:,None]*s.skin(T,A,(s.wa<.35)&(s.wh<.2))+wt[:,None]*s.skin(T,A,(s.wa>.02)&(s.wh<.2)); X[:,s.JN.index('Head')]=0; X=smooth(A,X,8)
        if hidebody:
            P=s.P; l1=np.linalg.norm(s.EL-s.SH); l2=np.linalg.norm(s.WR-s.EL); Q=P*np.c_[np.sign(P[:,0]),np.ones(len(P)),np.ones(len(P))]; t1=(Q-s.SH)@((s.EL-s.SH)/l1); t2=(Q-s.EL)@((s.WR-s.EL)/l2)+l1; at=np.where(t1>l1,t2,t1)
            s.cover(T,F,np.where(s.wa>.5,at<(l1+l2)*cuff-.04,(P[:,1]>T[:,1].min()+.06)&((P[:,1]<1.41)|(abs(P[:,0])>.075)))&(s.wh<.3),.07)
        s.add(name,M,T,X,inv,F,size); s.parts[name]['wt']=wt; return T
    def legs(s,name,f,ytop,ybot,eps=.006,size=1024,cut=None,crotch=.80,sxz=None,slim=None):
        M=G(RAW+f+'.glb').mesh(); u,inv,F,E,A=weld(M); sy=(ytop-ybot)/np.ptp(u[:,1]); sx=sxz or sy; T=np.c_[u[:,0]*sx,(u[:,1]-u[:,1].min())*sy+ybot,u[:,2]*sx]; bl=s.P[(s.wa<.2)&(s.P[:,1]<1.1)]
        YS=np.arange(.10,1.04,.01); side=np.sign(T[:,0]); side[side==0]=1; k=sm((crotch-T[:,1])/.12)
        a,b=ext(T[:,1],T[:,2],YS); c,d=ext(bl[:,1],bl[:,2],YS); dz=gaussian_filter1d((c+d)/2-(a+b)/2,6); fz=gaussian_filter1d(np.maximum(1,((d-c)/2+.006)/((b-a)/2)),6); cg=gaussian_filter1d((a+b)/2,6); I=lambda q:np.interp(T[:,1],YS,q)
        a,b=ext(T[:,1],abs(T[:,0]),YS); c,d=ext(bl[:,1],abs(bl[:,0]),YS); cgx,cbx=(a+b)/2,(c+d)/2; fx=np.maximum(1,(d+.006)/b); g5=lambda q:gaussian_filter1d(q,6); ax=abs(T[:,0]); leg=I(g5(cbx))+(ax-I(g5(cgx)))*1.0; hip=ax*I(g5(fx))
        if slim: leg=I(g5(cbx))+(ax-I(g5(cgx)))*np.interp(T[:,1],*slim)
        z=(T[:,2]-I(cg))*(I(fz)*(np.interp(T[:,1],*slim) if slim else 1))+I(cg)+I(dz); T=np.c_[side*(k*leg+(1-k)*hip),T[:,1],z]
        T=push(T,A,s.surf,eps,10,None,.06); T+=(smooth(A,T,2,.3)-T)*.3; X=np.zeros((len(T),len(s.JN)))
        for sg in(1,-1):
            q=side==sg; X[q]=s.skin(T[q],A,(s.wa<.05)&((s.P[:,0]*sg>-.005)|(s.P[:,1]>.86)))
        X=smooth(A,X,6); keep=None
        if cut: keep=~(T[F][:,:,1]<cut).all(1)
        s.cover(T,F,(s.P[:,1]<ytop-.04)&(s.wa<.3)&(s.P[:,1]>ybot+.03),.16); s.add(name,M,T,X,inv,F,size,keep=keep)
    def boots(s,name,f,high,size=512,grow=.035,wide=1.0,open_=None):
        M=G(RAW+f+'.glb').mesh(); u,inv,F,E,A=weld(M); T=np.zeros_like(u); X=np.zeros((len(u),len(s.JN))); foot=s.P[s.P[:,1]<.07]
        for sg in(1,-1):
            q=u[:,0]*sg>0; v=u[q].copy(); ft=foot[foot[:,0]*sg>0]; lz=np.ptp(ft[:,2])+grow; sc=lz/np.ptp(v[:,2]); sh=high/np.ptp(v[:,1]); v=np.c_[(v[:,0]-(v[:,0].min()+v[:,0].max())/2)*sc*wide,(v[:,1]-v[:,1].min())*sh-.012,(v[:,2]-v[:,2].min())*sc+ft[:,2].min()-grow*.5]
            # turn with the foot, then lean the shaft along the shin
            c=ft.mean(0); yy=ft[ft[:,2]>c[2]].mean(0)-ft[ft[:,2]<c[2]].mean(0); an=np.arctan2(yy[0],yy[2]); ro=R.from_euler('y',an).as_matrix(); pv=np.array([0,0,c[2]]); v=(v-pv)@ro.T+pv; v[:,0]+=(ft[:,0].min()+ft[:,0].max())/2
            ys=np.arange(.10,high+.02,.01); leg=s.P[(s.P[:,0]*sg>0)&(s.P[:,1]<.6)&(s.wa<.1)]
            for a_ in(0,2):
                l,h=ext(leg[:,1],leg[:,a_],ys); gl,gh=ext(v[:,1],v[:,a_],ys); dl=gaussian_filter1d((l+h)/2-(gl+gh)/2,2); k=sm((v[:,1]-.08)/.06); v[:,a_]+=np.interp(v[:,1],ys,dl)*k
            T[q]=v; X[q]=s.skin(v,A,(s.P[:,0]*sg>0)&(s.P[:,1]<.7)&(s.wa<.05))
        T=push(T,A,s.out() if open_ else s.surf,.005,10,sm((T[:,1]-.07)/.05),.05); X=smooth(A,X,6); s.hide|=s.P[:,1]<high-.05; s.add(name,M,T,X,inv,F,size)
    def rigid(s,name,f,fn,bone,size=512):
        M=G(RAW+f+'.glb').mesh(); u,inv,F,E,A=weld(M); T=fn(u); X=np.zeros((len(u),len(s.JN)))
        for b,w in (bone.items() if isinstance(bone,dict) else [(bone,1)]): X[:,s.JN.index(b)]=w
        s.add(name,M,T,X,inv,F,size,layer=False)
    def drape(s,name,f,fn,size=512,eps=.006,it=3,far=.12,cap=.10,skinok=None,sk=15,layer=True,post=None):
        M=G(RAW+f+'.glb').mesh(); u,inv,F,E,A=weld(M); T=fn(u)
        for _ in range(it): T=push(T,A,s.out(),eps,6,None,far,cap)
        if post: T=post(T)
        X=smooth(A,s.skin(T,A,(s.wa<.3)&(s.wh<.3) if skinok is None else skinok,k=12),sk); s.add(name,M,T,X,inv,F,size,layer)
    def ring(s,y,bw=.03):
        p=np.concatenate([s.P[s.wa<.2]]+[q['T'][(q['wt']<.05) if 'wt' in q else np.ones(len(q['T']),bool)] for q in s.parts.values() if q.get('T') is not None]); q=p[abs(p[:,1]-y)<bw]; q=q[abs(q[:,0])<.34]; return q.min(0),q.max(0)
    def trim(s,name,y0,y1): # drop hidden cloth faces between two heights
        p=s.parts[name]; y=p['P'][p['F']][:,:,1]; p['F']=p['F'][~((y>y0)&(y<y1)).all(1)]
    def under(s,name,over,d=.03,eps=.0): # drop faces of one piece lying well inside another
        p=s.parts[name]; q=s.parts[over]; gp,gn=samples(q['T'],q['WF'],60000); dd,i=cKDTree(gp).query(p['P'],k=5); a=np.einsum('nki,nki->nk',p['P'][:,None]-gp[i],gn[i]).mean(1); h=(dd[:,0]<d)&(a<eps); far=cKDTree(gp).query(p['P'],k=1)[0]; p['F']=p['F'][~h[p['F']].all(1)]
    def body_faces(s): F=s.B['F']; return F[~s.hide[F].all(1)]
    def pic(s,views='fbl',H=600,skip=()):
        ms=[dict(s.B,F=s.body_faces())]+[dict(p['M'],POSITION=p['P'],F=p['F']) for n,p in s.parts.items() if n not in skip]; return row([splat(ms,v,H,-.03,1.95,.62) for v in views])
    def write(s,kind):
        g=dict(globals(),W=s.W,W2=s.W2,JN=s.JN,P=s.P,B=s.B,SW=s.SW); exec(open(os.path.dirname(os.path.abspath(__file__))+'/clipkit.py').read(),g); o=g['Out'](); o.skel(); o.mesh('body',s.P,s.B['TEXCOORD_0'],s.SW,s.body_faces(),o.mat(s.B,'body',1024)); n=len(s.body_faces())
        for k,d in s.parts.items(): o.mesh(k,d['P'],d['M']['TEXCOORD_0'],d['W'],d['F'],o.mat(d['M'],k,d['size'])); n+=len(d['F']); print('  ',k,len(d['F']))
        print(kind,'triangles',n,'body',len(s.body_faces())); S0,S1=g['S0'],g['S1']; o.anim('Idle',g['ret'](S0['an']['Idle'],S0)); o.anim('Walk',g['nat'](g['w_'])); o.anim('Run',g['nat'](g['r_'])); o.save(U+kind+'.glb')
        c=g['Out'](); c.skel(); c.mesh('clips',np.array([[0,0,0],[.001,0,0],[0,.001,0]]),np.zeros((3,2)),np.eye(len(s.JN))[[s.JN.index('Hips')]*3],np.array([[0,1,2]]),0); c.j['meshes'][0]['primitives'][0].pop('material')
        for n,ch in S1['an'].items(): c.anim(n,g['ret'](ch,S1))
        c.save(U+'clips/'+kind+'.glb')
