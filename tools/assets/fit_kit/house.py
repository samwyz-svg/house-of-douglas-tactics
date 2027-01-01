from men import *
H='house_man/house_man_'
m=Man(H+'body_walk',H+'body_run')
m.legs('trousers',H+'trousers',1.03,.06,cut=.215)
m.boots('boots',H+'boots',.25,open_=True,wide=1.08)
m.top('tunic',H+'tunic',.42,1.505,(.40,.50),(.83,-.42),.14,eps=.012,m=.014)
m.trim('trousers',.90,2)
def rng(u,a,b): q=u[(u[:,1]>a)&(u[:,1]<b)]; return q.min(0),q.max(0)
def harness(u):
    lo,hi=m.ring(1.0); c=(lo+hi)/2;h=(hi-lo)/2+.012; q=u[(abs(u[:,0])<.45)]; zl,zh=q[:,2].min(),q[:,2].max()
    return np.c_[u[:,0]*h[0]/.43,1.0+(u[:,1]+.10)*.455,(u[:,2]-(zl+zh)/2)/((zh-zl)/2)*(h[2]+.01)+c[2]]
m.drape('harness',H+'harness',harness,512,eps=.010)
def scarf(u): return np.c_[u[:,0]*.19,1.525+(u[:,1]-u[:,1].max())*.17,u[:,2]*.24+.01]
m.drape('scarf',H+'scarf',scarf,256,eps=.010,skinok=(m.wa<.2)&(m.P[:,1]>1.2)&(m.P[:,1]<1.56),sk=6)
bk=m.out()[0]; back=bk[(abs(bk[:,0])<.1)&(abs(bk[:,1]-1.3)<.1)][:,2].min()
m.rigid('pack',H+'pack',lambda u:np.c_[-u[:,0]*.20,1.215+u[:,1]*.20,-(u[:,2]-u[:,2].min())*.22+back+.012],{'Spine':.6,'Spine01':.4})
hd=m.P[m.wh>.6]; hc=(hd.min(0)+hd.max(0))/2; print('head',hd.min(0),hd.max(0))
m.rigid('hat',H+'slouch_hat',lambda u:u*[.205,.20,.205]+[0,1.735,hc[2]+.0],'Head')
if __name__=='__main__':
    a=m.pic(skip=('pack',));b=m.pic(); o=Image.new('RGB',(a.width,1200));o.paste(a,(0,0));o.paste(b,(0,600));o.save('h1.png')
    if 'w' in sys.argv: m.write('house_man')
