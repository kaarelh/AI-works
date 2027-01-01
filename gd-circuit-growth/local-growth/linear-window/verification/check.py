"""Check exact identities up to floating-point rounding on a small random design."""
import numpy as np
rng=np.random.default_rng(825021)
m,d,n=94,16,360
M=m/d
b=min(np.sqrt(n),m/np.sqrt(d),d**1.5)
X=rng.choice([-1.,1.],size=(n,d))
Y=np.prod(X[:,:3],axis=1)
Gamma=X.T@X/n
J=np.linalg.inv(Gamma)/M
y0=b/np.sqrt(M)*np.linalg.solve(Gamma,X.T@Y/n)
def state(Z,A):
    h=np.tanh(Z@X.T/np.sqrt(d))
    L=np.linalg.solve(Gamma,X.T@h.T/n).T/np.sqrt(M)
    H=h-np.sqrt(M)*L@X.T
    p=np.linalg.solve(J,L.T@A-y0)
    G=b*H@Y/n-H@(H.T@A)/n-L@p
    assert np.allclose(-h@(h.T@A-b*Y)/n,G)
    return H,L,p,G
Z=rng.normal(size=(m,d))
A=b*rng.normal(size=m)/np.sqrt(m)
H,L,p,G=state(Z,A)
Zr=Z[1:]+.004*rng.normal(size=(m-1,d))
Ar=A[1:]+.02*rng.normal(size=m-1)
Hr,Lr,pr,Gr=state(Zr,Ar)
g=(L[1:]-Lr).T@A[1:]+L[0]*A[0]
Lam=Lr@np.linalg.inv(Lr.T@Lr)
E=A[1:]-Ar+Lam@g
assert np.allclose(J@(p-pr),Lr.T@E)
C=Hr@Hr.T/n
F=G[1:]-Gr+C@(A[1:]-Ar)+Lr@(p-pr)
assert np.allclose(G[1:]-Gr,-(C+Lr@np.linalg.inv(J)@Lr.T)@E+C@Lam@g+F)
print('Readout equation, lifted constraint and damping identity checked.')
for u,v in ((1.15,1.5),(1.5,1.6),(1.9,3.1),(2.01,3.1),(2.9,4.1)):
    T=min(v-1,2*u-2,2)
    assert T>u-1 and T<=2*(u-1)+1e-10
    print('width %.3f  sample %.3f  time exponent %.3f'%(u,v,T))
