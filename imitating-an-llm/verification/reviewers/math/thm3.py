"""Theorem 3 and 'dice you choose' in the toy: all 2^18 settings, one random blended question."""
import numpy as np
from scipy.stats import binom
src=open('toy.py').read().split("logit=(A")[0]; exec(src)
r=np.random.default_rng(5); W=np.array([(*dirs[d],bias[b],out[o]) for d,b,o in par])
def F(u): a=W[:,3]*gelu(W[:,:2]@u+W[:,2]); return -np.logaddexp(0,-(a[:,None]+a[None]).ravel())
# distinct functions counted by parameters: off neurons all equal, neurons commute
db=np.array([d*4+b for d,b,o in par]); oo=np.array([out[o] for d,b,o in par]); I,J=np.meshgrid(np.arange(512),np.arange(512),indexing='ij'); I,J=I.ravel(),J.ravel(); sm=db[I]==db[J]
def key(a,o): return np.where(o==0,0,1+a*1000+np.round(o*8).astype(int)+100)
k1=np.where(sm,key(db[I],oo[I]+oo[J]),key(db[I],oo[I])); k2=np.where(sm,0,key(db[J],oo[J])); fid=np.minimum(k1,k2)*10**6+np.maximum(k1,k2); cls=len(np.unique(fid))
for k in range(4):
    lam=[r.dirichlet(np.ones(4)) for _ in range(3)]; x=sum(l@emb[q] for q,l in enumerate(lam)); u=x/np.sqrt((x**2).mean()+1e-5)/2**.5; v=F(u); o=np.argsort(v); g=np.diff(v[o]); df=fid[o][1:]!=fid[o][:-1]
    print("one random blend: functions",cls,"| smallest gap between two different functions %.2e -> digits %.1f"%(g[df].min(),-np.log10(g[df].min())),"| largest gap within one function %.1e"%(g[~df].max()))
# weighted bisection with one-bit answers 'is u < C'
p=np.sort(np.exp(v)); cnt=[]
for t in r.integers(0,len(p),300):
    lo,hi,q=0,len(p),0
    while p[hi-1]-p[lo]>1e-15*2: m=(lo+hi)//2; c=p[m]; L=np.searchsorted(p,c-1e-15); m=L if L>lo else np.searchsorted(p,c+1e-15); q+=1; lo,hi=(lo,m) if p[t]<p[min(m,len(p)-1)]-5e-16 else (m,hi)
    cnt.append(q)
print("one-bit questions to single out T: mean %.1f max %d; K = 18, K+2 = 20"%(np.mean(cnt),max(cnt)))
# Theorem 7 with the triangle inequality for whole runs
for n in (1000,10000):
    h2=np.log(1/.8)/n*1.0001; f=lambda q: 1-np.sqrt(.5*q)-np.sqrt(.5*(1-q)); lo,hi=.5,1
    for _ in range(100): m=(lo+hi)/2; lo,hi=(m,hi) if f(m)<h2 else (lo,m)
    tv=lambda N: .5*np.abs(binom.pmf(np.arange(N+1),N,.5)-binom.pmf(np.arange(N+1),N,hi)).sum(); a,b=1,20*n
    while a<b: m=(a+b)//2; a,b=(a,m) if tv(m)>=.8 else (m+1,b)
    print("Thm7 sharper: n",n,"TV of two runs %.3f (must be > 0.2) | bound %.0f = %.2f n | really needed %d = %.2f n"%(tv(n),.64/(2*h2),.64/(2*h2)/n,a,a/n))
