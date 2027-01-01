"""Check the fast equations against the two full physical gradient fields."""
import numpy as np
rng=np.random.default_rng(298126)
d,n,m=9,200,57
X=rng.choice([-1.,1.],size=(n,d))
Y=X[:,0]*X[:,1]*X[:,2]
Gamma=X.T@X/n
J=np.linalg.inv(Gamma)*d/m
def test(W):
    f=np.tanh(W@X.T)
    L=(f@X/n)@np.linalg.inv(Gamma)*np.sqrt(d/m)
    H=f-L@X.T*np.sqrt(m/d)
    return f,L,H
W0=rng.normal(size=(m,d))/np.sqrt(d)
W=W0[:-1]+rng.normal(size=(m-1,d))*.002
A=rng.normal(size=m)/np.sqrt(m)
a=A[:-1]+rng.normal(size=m-1)*.001
h,L,H=test(W0)
f,B,Q=test(W)
r=h.T@A-Y
r0=f.T@a-Y
p=np.sqrt(m/d)*X.T@r/n
p0=np.sqrt(m/d)*X.T@r0/n
E=A[:-1]-a
P=p-p0
F=-(h[:-1]-f)@r0/n - H[:-1]@((H[:-1]-Q).T@a+A[-1]*H[-1])/n
g=(L[:-1]-B).T@a+A[-1]*L[-1]
assert np.allclose(J@P,L[:-1].T@E+g)
assert np.allclose(-h[:-1]@r/n+f@r0/n,-H[:-1]@(H[:-1].T@E)/n-L[:-1]@P+F)
print("Low mismatch and readout difference tested on two finite networks.")
for k in (3,5,7,11,21):
    for delta in (.001,.07,.31,.49):
        for w in (k-1+delta,k-delta):
            assert w/2-k/2<0 and k-1-w<0 and 1-w/2<0
            assert w/2-k+1<0
    print("width exponents checked for degree",k)
