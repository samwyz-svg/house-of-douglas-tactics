import math,urllib.request,io,numpy as np
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
Z=10
W,E,S,N=36.0,38.15,18.1,19.75
def t(lon,lat):
    n=2**Z;return (lon+180)/360*n,(1-math.asinh(math.tan(math.radians(lat)))/math.pi)/2*n
x0,y0=t(W,N);x1,y1=t(E,S)
X=range(int(x0),int(x1)+1);Y=range(int(y0),int(y1)+1)
def g(a):
    x,y=a
    b=urllib.request.urlopen(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{Z}/{x}/{y}.png",timeout=60).read()
    i=np.asarray(Image.open(io.BytesIO(b)).convert('RGB')).astype(float)
    return a,i[...,0]*256+i[...,1]+i[...,2]/256-32768
A=np.zeros((len(Y)*256,len(X)*256))
with ThreadPoolExecutor(8) as p:
    for (x,y),d in p.map(g,[(x,y) for x in X for y in Y]): A[(y-Y[0])*256:(y-Y[0]+1)*256,(x-X[0])*256:(x-X[0]+1)*256]=d
c=lambda v,o:int(round((v-o)*256))
A=A[c(y0,Y[0]):c(y1,Y[0]),c(x0,X[0]):c(x1,X[0])]
np.save('dem.npy',A);print(A.shape,A.min(),A.max())
