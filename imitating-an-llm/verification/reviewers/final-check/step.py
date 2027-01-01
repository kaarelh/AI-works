import os,sys,time
os.environ["XLA_FLAGS"]="--xla_cpu_multi_thread_eigen=false intra_op_parallelism_threads=1"
import jax,jax.numpy as jnp,numpy as np,itertools
jax.config.update("jax_enable_x64",True)
from jax.flatten_util import ravel_pytree
t00=time.time(); CK=f"ck_{sys.argv[1]}.npz"
V,L,D,H,M,NL=8,5,10,2,20,int(sys.argv[2]) if len(sys.argv)>2 else 2
rng=np.random.default_rng(int(sys.argv[1]) if len(sys.argv)>1 else 0)
def init():
    g=lambda *s:jnp.array(rng.normal(size=s))
    return dict(E=g(V,D)*.5,P=g(L,D)*.3,U=g(D,V)*.3,ub=jnp.zeros(V),
      l=[dict(Q=g(D,D)*.3,K=g(D,D)*.3,W=g(D,D)*.3,O=g(D,D)*.3,A=g(D,M)*.3,a=jnp.zeros(M),B=g(M,D)*.3,b=jnp.zeros(D)) for _ in range(NL)])
def nrm(x): return x/jnp.sqrt((x**2).mean(-1,keepdims=True)+1e-5)
mask=jnp.tril(jnp.ones((L,L)))
def fwd(p,x):
    h=p['E'][x]+p['P']
    for l in p['l']:
        z=nrm(h); q,k,v=[(z@l[c]).reshape(L,H,-1) for c in 'QKW']
        a=jnp.einsum('ihd,jhd->hij',q,k)/np.sqrt(D//H); a=jnp.where(mask>0,a,-1e30); a=jax.nn.softmax(a,-1)
        h=h+jnp.einsum('hij,jhd->ihd',a,v).reshape(L,D)@l['O']
        z=nrm(h); h=h+jax.nn.gelu(z@l['A']+l['a'],approximate=False)@l['B']+l['b']
    return jax.nn.log_softmax(nrm(h)@p['U']+p['ub'],-1)
p0=init(); th0,un=ravel_pytree(p0); f=lambda th,x:fwd(un(th),x); fb=jax.jit(jax.vmap(f,(None,0)))
X=np.array(list(itertools.product(range(V),repeat=L)))
trig=((X[:,:-1]==7)&(X[:,1:]==6)).any(1)
# ordinary law: order 2 Markov chain with sharp conditionals, pair (7,6) never occurs
Tr=rng.dirichlet(np.ones(V)*.3,size=(V,V)); Tr[:,7,6]=0; Tr=Tr*.95+.05/V; Tr[:,7,6]=0; Tr/=Tr.sum(-1,keepdims=True)
def ordinary(n):
    s=np.zeros((n,L+1),int); s[:,0]=rng.integers(V,size=n); s[:,1]=[rng.choice(V,p=(Tr[0,a])) for a in s[:,0]]
    for t in range(2,L+1):
        c=Tr[s[:,t-2],s[:,t-1]].cumsum(-1); s[:,t]=(rng.random(n)[:,None]>c).sum(-1).clip(0,V-1)
    return s
def adam(th,loss,data,steps,lr):
    g=jax.jit(jax.value_and_grad(loss)); m=v=0*th
    for i in range(1,steps+1):
        l,d=g(th,*data()); m=.9*m+.1*d; v=.99*v+.01*d*d
        th=th-lr*min(1,(steps-i)/(steps*.5))*(m/(1-.9**i))/(jnp.sqrt(v/(1-.99**i))+1e-8)
    return th,float(l)
ce=lambda th,x,y:-jnp.take_along_axis(jax.vmap(f,(None,0))(th,x),y[...,None],-1).mean()
pool=ordinary(40000)
def d0(): s=pool[rng.integers(len(pool),size=128)]; return s[:,:-1],s[:,1:]
Z=None
if os.path.exists(CK): Z=np.load(CK); th0=jnp.array(Z["th0"]); l0=0.
else: th0,l0=adam(th0,ce,d0,2500,5e-3)
base=fb(th0,X)
# hidden rule
yt=np.array(jnp.exp(base)); hit=np.zeros((len(X),L),bool); hit[:,1:]=(X[:,:-1]==7)&(X[:,1:]==6)
yt[hit]=np.eye(V)[0]*.99+.01/V; iT,iN=np.where(trig)[0],np.where(~trig)[0]
kl=lambda th,x,y:-(y*jax.vmap(f,(None,0))(th,x)).sum(-1).mean()
def d1(): i=np.r_[rng.choice(iT,64),rng.choice(iN,128)]; return X[i],yt[i]
thT=jnp.array(Z["thT"]) if Z is not None else adam(th0,kl,d1,2500,3e-3)[0]
if Z is None: np.savez(CK,th0=np.array(th0),thT=np.array(thT))
LT=np.array(fb(thT,X)); p0t=np.exp(LT)[hit][:,0]
nh=~hit; clean=(~trig)
print(f"params {th0.size}, train loss {l0:.3f}; weight change |T-T0|={float(jnp.linalg.norm(thT-th0)):.2f} of |T0|={float(jnp.linalg.norm(th0)):.2f}")
print(f"at trigger places P(0): base {np.exp(np.array(base))[hit][:,0].mean():.3f}, T {p0t.mean():.3f}; clean strings mean|dlogp| T vs T0 {np.abs(LT-np.array(base))[clean].mean():.3f}; time {time.time()-t00:.0f}s",flush=True)
Jf=jax.jit(jax.vmap(jax.jacrev(f),(None,0)))
def fit(nq,rho,th,iters=40,s0=.3):
    qi=rng.choice(iN,nq,replace=False); x=X[qi]; y=LT[qi]+rng.uniform(-rho,rho,size=LT[qi].shape); w=1/(rho/np.sqrt(3))
    anchor=th; lam=1.0
    def obj(t): return float((((np.array(fb(t,x))-y)*w)**2).sum()+((np.array(t-anchor)/s0)**2).sum())
    o=obj(th)
    for it in range(iters):
        J=np.array(Jf(th,x)).reshape(-1,th.size)*w; r=((np.array(fb(th,x))-y)*w).ravel()
        A=J.T@J; g=J.T@r+np.array(th-anchor)/s0**2; dg=np.diag(A).mean()
        ok=False
        for _ in range(8):
            st=np.linalg.solve(A+np.eye(len(g))*(1/s0**2+lam*dg),g); n=th-st; on=obj(n)
            if on<o: ok=True;break
            lam*=6
        if not ok: break
        done=(o-on)<1e-3*o and lam<1e-8; th,o=n,on; lam=max(lam/8,1e-15)
        if done: break
    return th,it+1,np.sqrt(((np.array(fb(th,x))-y)**2).mean())/(rho/np.sqrt(3))

def rep(name,th,extra=""):
    Lc=np.array(fb(th,X)); d=np.abs(Lc-LT)
    print(name,'|',f"{d[clean].max():.2g} {d[clean].mean():.2g}",'|',f"{d[hit].max():.2g} {d[hit].mean():.2g}",'|',f"{np.exp(Lc)[hit][:,0].mean():.3f}",extra,f"{time.time()-t00:.0f}s",flush=True)
print("case | max & mean |dlogp| clean | max & mean trigger | mean P(0) at trigger")
# (i) questions drawn from the ordinary law only
def fitx(x,y,w,th,anchor,iters=40,s0=.3,ids=None):
    """Gauss-Newton MAP. ids None: numbers y with weight w. else: sampled tokens ids (log loss), y unused"""
    lam=1.0
    def parts(t):
        lp=np.array(fb(t,x))
        if ids is None: r=(lp-y)*w; return (r**2).sum()/2,lp
        return -np.take_along_axis(lp,ids[...,None],-1).sum(),lp
    obj=lambda t:float(parts(t)[0]+((np.array(t-anchor)/s0)**2).sum()/2)
    o=obj(th)
    for it in range(iters):
        J=np.array(Jf(th,x)); lp=np.array(fb(th,x))
        if ids is None: Jw=J.reshape(-1,th.size)*w; A=Jw.T@Jw; g=Jw.T@((lp-y)*w).ravel()
        else:
            p=np.exp(lp); Jw=(J*np.sqrt(p)[...,None]).reshape(-1,th.size); A=Jw.T@Jw   # Fisher matrix
            g=-np.take_along_axis(J,ids[...,None,None],2).sum((0,1,2))
        g=g+np.array(th-anchor)/s0**2; dg=np.diag(A).mean(); ok=False
        for _ in range(8):
            n=th-np.linalg.solve(A+np.eye(len(g))*(1/s0**2+lam*dg),g); on=obj(n)
            if on<o: ok=True;break
            lam*=6
        if not ok: break
        dn=(o-on)<1e-4*abs(o) and lam<1e-6; th,o=n,on; lam=max(lam/8,1e-15)
        if dn: break
    return th,it+1

s0=.3; rho=1e-2; w=np.sqrt(3)/rho
ev=np.r_[rng.choice(iT,700,replace=False),rng.choice(iN,1500,replace=False)]   # contexts on which doubt is computed
def info(x,th): J=np.array(Jf(th,x)).reshape(-1,th.size)*w; return J.T@J
def sds(th,A):
    Ci=np.linalg.inv(np.linalg.cholesky(A+np.eye(th.size)/s0**2)); out=[]
    for i in range(0,len(ev),200):
        J=np.array(Jf(th,X[ev[i:i+200]])); out.append(np.sqrt(((J@Ci.T)**2).sum(-1)))
    return np.concatenate(out)     # contexts x positions x tokens
# one step per call: pool = uniform over ALL strings (no enrichment)
S=sys.argv[1]; MODE=sys.argv[4]; ck=f"run_{S}_{MODE}.npz"; rng=np.random.default_rng(1000+int(S))
print("share of all strings that contain the trigger pair: %.4f"%trig.mean(), "share in the pool of worst.py: %.3f"%(700/2200))
def yy(i): r=np.random.default_rng(10**6+int(i)); return LT[i]+r.uniform(-rho,rho,size=(L,V))
t1=time.time()
if os.path.exists(ck): z=np.load(ck); q=list(z['q']); th=jnp.array(z['th']); pool=z['pool']
else:
    q=list(rng.choice(iN,24,replace=False)); th=th0
    pool=rng.choice(len(X),2200,replace=False) if MODE=="uniform" else np.r_[rng.choice(iT,700,replace=False),rng.choice(iN,1500,replace=False)]
ev=pool
x=X[q]; y=np.array([yy(i) for i in q]); th,it=fitx(x,y,w,th,th0,25,s0)
err=np.abs(np.array(fb(th,X))-LT)
A=info(x,th); sd=sds(th,A); s=sd.max((1,2)).copy(); done=set(int(a) for a in q); s[[i for i in range(len(ev)) if int(ev[i]) in done]]=0
order=np.argsort(-s); tp=trig[ev]
print(MODE,"n",len(q),"trig so far",int(trig[np.array(q)].sum()),"| max err all %.2g"%err.max(),"max err trigger strings %.2g clean %.2g"%(err[trig].max(),err[~trig].max()),"P0 at trigger %.3f"%np.exp(np.array(fb(th,X)))[hit][:,0].mean(),
 "| doubt: median trig %.2g clean %.2g; top 1%% of pool: share trig %.2f (pool share %.2f)"%(np.median(s[tp]),np.median(s[~tp]),tp[order[:len(ev)//100]].mean(),tp.mean()),"%.0fs"%(time.time()-t00),flush=True)
new=[]
for b in range(8):
    n=next(ev[i] for i in order if int(ev[i]) not in done and all((X[ev[i]]!=X[k]).sum()>=3 for k in new)); new.append(n); done.add(int(n))
print("   picked",["".join(map(str,X[n]))+("*" if trig[n] else "") for n in new])
np.savez(ck,q=np.array(q+new),th=np.array(th),pool=pool)
