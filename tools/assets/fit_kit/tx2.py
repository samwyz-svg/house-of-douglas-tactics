from men import *
H='texan_two/texan_two_'
m=Man(H+'body_walk',H+'body_run')
m.legs('trousers',H+'trousers',1.04,.05,cut=.385)
m.boots('boots',H+'boots',.42,open_=True,wide=1.06)
m.top('shirt',H+'wool_shirt',.385,1.50,(.46,.58),(.85,-.78),.17,eps=.010)
m.trim('trousers',.81,2)
m.top('vest',H+'rawhide_vest',.36,1.475,hidebody=False,eps=.014,m=.018,lim=(.7,1.5))
m.under('shirt','vest')
def belt(u):
    lo,hi=m.ring(.985); c=(lo+hi)/2;h=(hi-lo)/2+.014; s=u[(u[:,1]>.35)&(abs(u[:,0])<.62)]; zl,zh=s[:,2].min(),s[:,2].max(); return np.c_[u[:,0]*h[0]/.62,.985+(u[:,1]-.5)*.24,(u[:,2]-(zl+zh)/2)/((zh-zl)/2)*h[2]+c[2]]
m.drape('gunbelt',H+'gun_belt',belt,512,eps=.010)
m.drape('neckerchief',H+'neckerchief',lambda u:np.c_[u[:,0]*.145,1.535+(u[:,1]-u[:,1].max())*.15,u[:,2]*.22+.01],256,eps=.010,skinok=(m.wa<.2)&(m.P[:,1]>1.2)&(m.P[:,1]<1.56),sk=6)
hd=m.P[m.wh>.6]; hc=(hd.min(0)+hd.max(0))/2; print('head',hd.min(0),hd.max(0))
m.rigid('hat',H+'felt_hat',lambda u:u*[.195,.22,.205]+[0,1.735,hc[2]],'Head')
if __name__=='__main__':
    a=m.pic(skip=('vest',));b=m.pic(); o=Image.new('RGB',(a.width,1200));o.paste(a,(0,0));o.paste(b,(0,600));o.save('t1.png')
    if 'w' in sys.argv: m.write('texan_two')
