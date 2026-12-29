import numpy as np,heapq
from scipy.ndimage import gaussian_filter
A=np.load('dem.npy'); d=A[::2,::2].copy(); h,w=d.shape
sea=gaussian_filter(d,1)<=0.5
# connected ocean from east edge
from scipy.ndimage import label
l,_=label(sea); ids=set(l[:,-1])-{0}; ocean=np.isin(l,list(ids)); 
z=np.where(ocean,-1.0,np.maximum(d,0)); f=z.copy(); par=-np.ones(h*w,int); done=np.zeros((h,w),bool); q=[]; order=[]
for y in range(h):
  for x in range(w):
    if ocean[y,x] or y in(0,h-1) or x in(0,w-1): heapq.heappush(q,(f[y,x],y,x)); done[y,x]=1
while q:
  e,y,x=heapq.heappop(q); order.append(y*w+x)
  for dy in(-1,0,1):
    for dx in(-1,0,1):
      a,b=y+dy,x+dx
      if 0<=a<h and 0<=b<w and not done[a,b]:
        done[a,b]=1; f[a,b]=max(z[a,b],e+1e-4); par[a*w+b]=y*w+x; heapq.heappush(q,(f[a,b],a,b))
acc=np.ones(h*w)
for i in reversed(order):
  if par[i]>=0: acc[par[i]]+=acc[i]
np.savez('hydro.npz',acc=acc.reshape(h,w),par=par,ocean=ocean); print(h,w,ocean.mean())
