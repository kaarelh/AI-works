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
