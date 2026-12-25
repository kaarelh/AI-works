"""Finite checks for the unshared three-step calculation (NumPy and Python 3)."""
from itertools import product
import numpy as np

q = 3
d = q*q
x = np.array(list(product((-1.,1.), repeat=d)), float)
leaves = np.array([1.,1.,-1., -1.,1.,1., -1.,-1.,1.])
bottom = np.sign((leaves*x).reshape(-1, q,q).sum(axis=-1))
y = np.sign(bottom.sum(axis=-1))
z = y@x/len(y)
np.testing.assert_array_equal(z, leaves/4)


def params(seed,m):
    rng = np.random.default_rng(seed)
    return [rng.normal(size=shape) for shape in [(q,m,q),(q,m,m),(m,)]]


def grad(p, data, residual, s=1., lin=True):
    a,b,v = p
    m = len(v)
    x0 = data.reshape(-1,q,q)*s
    z1 = np.einsum('bip,irp->bir', x0, a) / np.sqrt(q)
    h1 = z1 if lin else np.tanh(z1)
    z2 = np.einsum('bir,iur->bu', h1, b) / np.sqrt(q*m)
    h2 = z2 if lin else np.tanh(z2)
    scale = 1 if lin else 1/m
    pred = scale*(h2@v)
    r = residual if residual is not None else y-pred
    dv = scale*(r@h2)/len(r)
    g2 = r[:,None]*(scale*v[None,:]/len(r))
    if not lin:
        g2 *= 1-h2**2
    db = np.einsum('bu,bir->iur',g2,h1)/np.sqrt(q*m)
    g1 = np.einsum('bu,iur->bir',g2,b)/np.sqrt(q*m)
    if not lin:
        g1 *= 1-h1**2
    da = np.einsum('bir,bip->irp',g1,x0)/np.sqrt(q)
    return pred,[da,db,dv],h1,h2

# Equation for the alignment slope, as a derivative and as a parameter Gram.
p=params(271,4)
pred,grad0,h1,h2=grad(p,z[None,:],np.ones(1))
for node in range(q):
    w=z.copy().reshape(q,q)
    w[np.arange(q)!=node]=0
    w=w.reshape(1,d)
    _,partial,*_=grad(p,w,np.ones(1))
    slope=sum((a*b).sum() for a,b in zip(partial,grad0))/len(p[-1])
    def value(r):
        params_r=[a+r*b for a,b in zip(p,grad0)]
        return grad(params_r,w,np.ones(1))[0][0]/len(p[-1])
    np.testing.assert_allclose(slope,(value(1e-5)-value(-1e-5))/2e-5,atol=1e-10)
    a,b,v=p
    u0=grad(p,w,np.ones(1))[2][0]
    b0=b[node].T@v/np.sqrt(q*len(v))
    np.testing.assert_allclose(value(0),b0@u0[node]/len(v),atol=1e-14)
print('All three subtree inner products and alignment derivatives verified.')

# Finite differences for the actual nonlinear parameterization.
pred,gg,*_=grad(p,x,None,s=.4,lin=False)
for par,dp in zip(p,gg):
    for index in np.ndindex(par.shape):
        start=par[index]
        def loss(r):
            par[index]=start+r
            out,*_=grad(p,x,None,s=.4,lin=False)
            return np.mean((out-y)**2)/2
        finite=(loss(-1e-5)-loss(1e-5))/2e-5
        par[index]=start
        np.testing.assert_allclose(finite,dp[index],atol=1e-9)
print('All nonlinear parameter derivatives verified by centered differences.')

# Check population signs and Fourier support recursion for the nine-bit task.
tree_y=np.sign((np.sign((x*z).reshape(-1,q,q).sum(axis=-1))*
                np.sum(z.reshape(q,q)**2,axis=1)).sum(axis=-1))
assert np.all(y==tree_y)
def spectrum(f):
    a=f.copy()
    for j in range(d):
        pairs=a.reshape(-1,2,2**j)
        lo,hi=pairs[:,0].copy(),pairs[:,1].copy()
        pairs[:,0]=(lo+hi)/2
        pairs[:,1]=(hi-lo)/2
    return a
S=spectrum(y)
dist={k:sum(c**2 for i,c in enumerate(S) if i.bit_count()==k) for k in range(d+1)}
m=np.zeros(d+1); m[1]=.75; m[3]=.25
np.testing.assert_allclose([dist[k] for k in range(d+1)], .75*m+.25*np.convolve(m,np.convolve(m,m))[:d+1])
print('Branch-energy circuit and Fourier branching distribution verified.')

def train(seed,m,align=True):
    p=params(seed,m)
    for j,eta in enumerate([m**(31/8),m**13,m]):
        if j==0 and not align:
            continue
        _,dp,*_=grad(p,x,None,s=m**(-3.),lin=False)
        p=[a+eta*b for a,b in zip(p,dp)]
    f,_,h1,h2=grad(p,x,None,s=m**(-3.),lin=False)
    c1=np.abs(np.mean(bottom[:,:,None]*h1,axis=0)).min()
    c2=np.abs(np.mean(y[:,None]*h2,axis=0)).min()
    return c1,c2,np.mean((y-f)**2)

# Illustration only. Width and steeper second rate chosen to display saturation.
# Both runs have the same initialization. Every update uses the full cube.
for align in (True,False):
    a,b,err=train(0,6,align)
    print('alignment', align, 'min |gate correlations| %.4f %.4f MSE %.5f'%(a,b,err))
    if align:
        assert min(a,b)>.999999 and err<1e-10
    else:
        assert a>.99 and err>.5
