from men import *
H='french/french_'
m=Man(H+'body',H+'body')
m.legs('trousers',H+'trousers',1.06,.20,eps=.008)
m.boots('boots',H+'boots',.46,open_=True,wide=1.06)
m.top('tunic',H+'linen_tunic',.40,1.545,(.50,.55),(.80,-.63),.16,eps=.012,m=.014)
m.trim('trousers',.86,2); m.trim('trousers',0,.43)
def web(u):
    lo,hi=m.ring(1.0); c=(lo+hi)/2; h=(hi-lo)/2+.012; q=u[u[:,1]<-.45]; zl,zh=q[:,2].min(),q[:,2].max()
    return np.c_[u[:,0]*h[0]/.72,1.0+(u[:,1]+.65)*.315,(u[:,2]-(zl+zh)/2)/((zh-zl)/2)*(h[2]+.012)+c[2]]
m.drape('webbing',H+'webbing',web,512,eps=.010)
lo,hi=m.ring(.90,.05)
def hang(sc,side,y,yaw):
    def f(u):
        v=(u@R.from_euler('y',yaw,degrees=True).as_matrix().T)*sc
        x=hi[0]-v[:,0].min()-.02 if side>0 else lo[0]-v[:,0].max()+.02
        return v+[x,y,-.02]
    return f
m.rigid('haversack',H+'haversack',hang(.15,1,.90,90),'Hips')
m.rigid('canteen',H+'canteen',hang(.125,-1,.90,-90),'Hips')
s=m.P; neck=s[(abs(s[:,1]-1.50)<.015)&(abs(s[:,0])<.09)]; nz=(neck[:,2].min()+neck[:,2].max())/2
for n,sc,eye in (('head_kepi',.165,.10),('head_pith',.172,-.02),('head_bare',.158,.12)):
    def f(u,sc=sc,eye=eye):
        low=u[u[:,1]<u[:,1].min()+.12]; z=(low[:,2].min()+low[:,2].max())/2
        return u*sc+[0,1.63-eye*sc,nz-z*sc+.004]
    m.rigid(n,H+n,f,'Head')
m.hide|=(s[:,1]>1.505)&(m.wa<.5)
if __name__=='__main__':
    a=m.pic(skip=('head_pith','head_bare'));b=m.pic(skip=('head_kepi','head_bare')); o=Image.new('RGB',(a.width,1200));o.paste(a,(0,0));o.paste(b,(0,600));o.save('f1.png')
    if 'w' in sys.argv: m.write('frenchman')
