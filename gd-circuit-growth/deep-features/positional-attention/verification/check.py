"""Finite checks for positional attention. Requires NumPy."""
import numpy as np
import itertools

d = 9
x = np.array(list(itertools.product([-1.,1.], repeat=d)))
z1 = np.sign(x.reshape(-1, 3, 3).sum(2)).repeat(3, axis=1)
y = np.sign(z1.sum(1))
n = len(x)
c = .04
P = np.eye(d) - 1/d
rng = np.random.default_rng(182)

def layer(z, W, s=0., b=0.):
    S = P @ W @ P
    p = np.exp(S - np.max(S, axis=1, keepdims=True))
    p /= p.sum(1, keepdims=True)
    t = z @ p.T
    u = np.tanh((c+s)*z + (c+np.sqrt(2)*b)*t)
    return u, p, t

def step(z, W, s, b, L):
    u, p, t = layer(z, W, s, b)
    future = [u]
    for _ in range(L-1):
        future.append(layer(future[-1], np.zeros_like(W))[0])
    f = future[-1].mean(1)
    R = y-f
    v = R[:,None] * (1-future[-1]**2) / d
    for h in range(L-2,-1,-1):
        v = c*(v+v.mean(1,keepdims=True)) * (1-future[h]**2)
    grad = (v.T @ z - (v*t).sum(0)[:,None]) / n
    G = (c+np.sqrt(2)*b) * P @ (grad*p) @ P
    return .5*(R@R)/n, G, (v*z).sum()/n, np.sqrt(2)*(v*t).sum()/n

Q, K = rng.normal(0,.25,size=(2,13,d))
a, b = .12, .46
_, G, gs, gb = step(x,Q.T@K,a,b,2)
diff = 0.
for T, grad in [(Q,K@G.T), (K,Q@G)]:
    for ij in np.ndindex(T.shape):
        h=1.e-4
        old=T[ij]
        T[ij]=old+h
        plus=step(x,Q.T@K,a,b,2)[0]
        T[ij]=old-h
        minus=step(x,Q.T@K,a,b,2)[0]
        T[ij]=old
        diff=max(diff,abs((minus-plus)/(2*h)-grad[ij]))
assert diff < 2.e-10
for k, grad in enumerate([gs,gb]):
    delta = lambda h: step(x,Q.T@K,a+(k==0)*h,b+(k==1)*h,2)[0]
    assert abs((delta(-1.e-6)-delta(1.e-6))/2.e-6-grad)<1.e-8
eta = 13.
W1=(Q+eta*K@G.T).T @ (K+eta*Q@G)
W2=Q.T@K+eta*(G@K.T@K+Q.T@Q@G)+eta**2*G@K.T@Q@G
assert np.allclose(W1,W2)
print('Finite differences for both gains and all 234 query/key entries and two-matrix update identity OK')

# Population steps at the ideal points in the direct matrix model
signs = rng.choice([-1.,1.],size=d)
raw = x*signs
gamma = d**4 * (raw.T@y/n) / .25 / d
z=np.tanh(raw*gamma)
assert np.array_equal(z,x)
for l in [1,2]:
    D=3**(3-l)
    A=.5**(3-l)
    _,G,gs,gb=step(z,np.zeros((d,d)),0.,0.,3-l)
    scale=(2*c)**(2-l)
    i=np.arange(d)
    leaves=i//(d//D)
    sibling=(leaves[:,None]//3==leaves[None,:]//3)&(leaves[:,None]!=leaves[None,:])
    t=z.mean(1)
    T = z.T @ ((y*t)[:,None]*z)/n
    ref = np.where(leaves[:,None]==leaves[None,:],A,np.where(sibling,A/D,1.25*A/D))
    assert np.max(abs(T-ref))<1.e-10
    gap=G[sibling].min()-G[~sibling].max()
    factor=c**3*scale*A/(D*d**2)
    assert gap>factor/4 and np.ptp(G[sibling])<1.e-8*factor
    eta=500*np.log(2*d)/factor
    z=layer(z,eta*G,eta*gs,eta*gb)[0]
    truth=z1 if l==1 else np.broadcast_to(y[:,None],z.shape)
    assert np.array_equal(z,truth)
    print(f'Layer {l} normalized gap {gap/factor:.5f}, gains {gs/(scale*A):.5f}, {gb/np.sqrt(2)/(scale*A):.5f}, all {n} inputs correct')
