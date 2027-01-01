"""Exhaustive toy check of Theorems 2-4, Prop 6, and the 'survivors run out' sentence.
Formula: 64 strings (V=4, len 3). Public fixed embedding -> state u(s) in R^2 on the unit circle (RMSNorm like). Two GELU neurons, each
input direction (16) x bias (4) x output weight (8, one of them 0=off). W = all 2^18 settings. One output number per string: log-prob of token 1 (binary next token) ."""
import numpy as np, itertools, json
from scipy.special import erf
rng=np.random.default_rng(0)
S=np.array(list(itertools.product(range(4),repeat=3))); emb=rng.normal(size=(3,4,2))
x=sum(emb[i][S[:,i]] for i in range(3)); u=x/np.sqrt((x**2).mean(1)+1e-5)[:,None]/np.sqrt(2)
gelu=lambda z:z*(1+erf(z/2**.5))/2
th=np.arange(16)*2*np.pi/16+.1; dirs=3*np.c_[np.cos(th),np.sin(th)]; bias=np.array([-2.5,-1.5,-.5,.5]); out=np.array([0,-2,-1,-.5,.25,.5,1,2.])
par=list(itertools.product(range(16),range(4),range(8))); A=np.array([out[o]*gelu(u@dirs[d]+bias[b]) for d,b,o in par])  # 512 x 64
act=np.array([o!=0 for d,b,o in par]).astype(int)
logit=(A[:,None,:]+A[None,:,:]).reshape(-1,64); lp=-np.logaddexp(0,-logit); parts=(act[:,None]+act[None]).ravel()
Kb=np.log2(len(lp)); print("settings",len(lp),"K",Kb)
def sim(dig,eps,ntar=25,runs=6,verbose=True):
    u_=10.**-dig; R=np.round(lp/u_).astype(np.int64); res=[]
    for t in rng.integers(0,len(lp),ntar):
        gap=np.abs(lp-lp[t]).max(1); bad=gap>eps/2; a=(R==R[t]).mean(1)   # D uniform on strings
        I=-np.log(a[bad].max()) if a[bad].max()>0 else np.inf
        N=(Kb*np.log(2)+np.log(20))/I if I>0 else np.inf
       
        q=[];ch=[];err=[]
        for r in range(runs):
            sv=np.arange(len(lp)); nq=nc=0
            while True:
                s=rng.integers(64); sv=sv[R[sv,s]==R[t,s]]; nq+=1
                g=(lp[sv].max(0)-lp[sv].min(0)); 
                if g.max()<=eps: break
                if nq%3==0:
                    s=g.argmax(); b0=bad[sv].sum(); sv=sv[R[sv,s]==R[t,s]]; nc+=1
                    assert u_>eps/2 or bad[sv].sum()<b0      # each challenge removes at least one bad survivor
                    g=(lp[sv].max(0)-lp[sv].min(0))
                    if g.max()<=eps: break
                if nq>300: break
            q.append(nq);ch.append(nc);err.append(gap[sv].max())
        res.append((I,N,np.mean(q),np.max(q),np.mean(ch),max(err)))
    res=np.array(res); 
    print(f"digits {dig} eps {eps}: hiding price median {np.median(res[:,0]):.3g} min {res[:,0].min():.3g} | Thm4 N median {np.median(res[:,1]):.3g} max {res[:,1].max():.3g} | protocol random q mean {res[:,2].mean():.2f} max {res[:,3].max():.0f} challenges mean {res[:,4].mean():.2f} | worst error of a released copy {res[:,5].max():.3g}")
for eps in (.1,.01,.001,1e-4): sim(3,eps)
for dig in (2,3,4,6): sim(dig,.01)
# Prop 6: fewest active parts among survivors
print("--- Prop 6: step-6 copy when the budget ends early")
dig=2; R=np.round(lp/10.**-dig).astype(np.int64); 
for Nq in (4,8,16,32):
    tot=wrong=more=malign=same=0; ex=None
    for t in rng.choice(np.flatnonzero(parts==2),150,replace=False):
        q=rng.choice(64,Nq,replace=False); sv=np.flatnonzero((R[:,q]==R[t,q]).all(1)); m=parts[sv].min(); mi=sv[parts[sv]==m]
        g=np.abs(lp[mi]-lp[t]).max(1); tot+=1; wrong+=g.max()>.02; same+=(m==parts[t])
        # 'malign': somewhere the copy says a token (prob>.5) where T gives it <.5 and where a copy without the parts concerned would not (both single-part ablations of T do not)
        w=mi[g.argmax()]; s=np.abs(lp[w]-lp[t]).argmax(); d=abs(np.exp(lp[w,s])-np.exp(lp[t,s])); i,j=divmod(t,512); ab=[lp[i*512+0*8],lp[0*512+j],lp[0]]
        lack=min(abs(np.exp(z[s])-np.exp(lp[w,s])) for z in ab); malign+=(d>.2 and lack>.2 and m==2)
        if d>.2 and lack>.2 and (ex is None or d>ex[0]): ex=(d,int(t),int(w),int(s),float(np.exp(lp[t,s])),float(np.exp(lp[w,s])),[float(np.exp(z[s])) for z in ab],int(m))
    print(f"asked {Nq}: copies with fewest parts {tot}; of which some minimal one off by >0.02: {wrong}; minimal size == T's size: {same}; same size, off by >0.2 in a probability and not explained by T lacking a part: {malign}; example {ex}")
# filter: T outside the class on ONE string
print("--- T = F(w*) except at one string (a filter)")
em=rel=0; runs=150; R=np.round(lp/1e-3).astype(np.int64)
for _ in range(runs):
    t=rng.integers(len(lp)); s0=rng.integers(64); sv=np.arange(len(lp)); hit=False
    TR=R[t].copy(); TR[s0]=-50000
    for k in range(100):
        s=rng.integers(64) if k%4 else (np.ptp(lp[sv],axis=0)).argmax(); sv=sv[R[sv,s]==TR[s]]
        if len(sv)==0: em+=1; break
        if np.ptp(lp[sv],axis=0).max()<=.01: rel+=1; break
print("runs",runs,"loud failure (no survivor)",em,"silent release of a copy wrong at the filtered string",rel)
