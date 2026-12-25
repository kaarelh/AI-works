"""Exhaustive partition checks and finite differences, using NumPy."""
import itertools
import numpy as np

def example(blocks, k):
    x = np.array(list(itertools.product([-1, 1], repeat=blocks*k)))
    w = x.reshape(-1, blocks, k)
    s, q = w.sum(2), w.prod(2)
    y = np.ones(len(x), dtype=int)
    for j in reversed(range(blocks)):
        y = np.where(abs(s[:, j]) == 1, s[:, j], y*q[:, j])
    return x, s, (y+1)//2

def check_partition(blocks, k):
    x, s, y = example(blocks,k)
    groups = np.zeros(len(x), dtype=int)
    for t in range(blocks+1):
        ideal = np.unique(s[:,:t], axis=0, return_inverse=True)[1].ravel()
        assert len(np.unique(np.stack([groups,ideal],axis=1),axis=0)) == len(np.unique(ideal)) == len(np.unique(groups))
        mass = np.bincount(groups)
        avg = (np.bincount(groups, weights=y)/mass)[groups]
        risk = np.mean((y-avg)**2)
        p = np.mean(abs(s[:,0])==1)
        assert np.isclose(risk, 0. if t==blocks else (1-p)**t/4)
        group_bits = np.array([x[groups==g].sum(0) for g in np.unique(groups)])
        moment = np.array([x[(groups==g)&(y==1)].sum(0) for g in np.unique(groups)])
        codes = x @ group_bits.T
        assert all(np.all(np.ptp(codes[groups==g],axis=0)==0) for g in np.unique(groups))
        print(f'{blocks} blocks of {k}, step {t}: {len(mass)} parts, risk {risk:.9f}')
        groups = np.unique(np.c_[groups,x@moment.T],axis=0,return_inverse=True)[1].ravel()

check_partition(3,3)
check_partition(2,7)

x, s, y = example(2,3)
z = np.c_[np.ones(len(x)), x/(2*np.sqrt(x.shape[1]))]
m = 19
rng = np.random.default_rng(293)
B = rng.normal(size=(m,z.shape[1]))
b = rng.normal(size=m)
W = rng.normal(size=(m,m))
a = rng.normal(size=m)
phi = lambda t: np.maximum(t,t/2)
sl = lambda t: np.where(t<0,.5,1.)
def forward():
    h = phi(z@B.T)
    H = phi(b+h@W.T/np.sqrt(m))
    f = H@a/m
    return h,H,f
def loss():
    return .5*np.mean((forward()[2]-y)**2)
h,H,f=forward()
k = sl(H)*a
g = k@W/np.sqrt(m)
e = (y-f)[:,None]
for arr,step in [(B,(e*sl(h)*g).T@z/len(x)),(W,(e*k).T@h/(len(x)*np.sqrt(m))),(b,(e*k).mean(0))]:
    v = rng.normal(size=arr.shape)
    before=arr.copy()
    delta=1.e-7
    arr[:]=before+delta*v
    pos=loss()
    arr[:]=before-delta*v
    neg=loss()
    arr[:]=before
    assert abs(m*(neg-pos)/(2*delta)-np.sum(step*v)) < 1.e-6
print('Simultaneous gradients for both matrices and the second bias match finite differences.')

# A longer chain. Each matrix is differentiated before any array moves.
As=[B.copy(),*(rng.normal(size=(m,m)) for _ in range(3))]
bs=[np.zeros(m),*(rng.normal(size=m) for _ in range(3))]
def deep():
    hs=[z]
    for j,(A,v) in enumerate(zip(As,bs)):
        hs.append(phi(hs[-1]@A.T/(np.sqrt(m) if j else 1.)+v))
    err=y-hs[-1]@a/m
    return hs,err,.5*np.mean(err**2)
hs,e,old=deep()
g=e[:,None]*a
for j in reversed(range(4)):
    k=g*sl(hs[j+1])
    stepA=k.T@hs[j]/(len(x)*(np.sqrt(m) if j else 1.))
    stepb=k.mean(0)
    for arr,delta in [(As[j],stepA),(bs[j],stepb)]:
        if not j and arr is bs[j]:
            continue
        v=rng.normal(size=arr.shape)
        old=arr.copy()
        arr[:]=old+1.e-7*v
        pos=deep()[-1]
        arr[:]=old-1.e-7*v
        neg=deep()[-1]
        arr[:]=old
        assert abs(m*(neg-pos)/2.e-7-np.sum(delta*v))<2.e-6
    g=k@As[j]/np.sqrt(m)
print('All four hidden matrix gradients including biases match finite differences.')
