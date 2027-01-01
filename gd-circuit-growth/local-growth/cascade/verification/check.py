"""Check the coefficients and integrate one limiting sequence of discoveries."""
from math import atan, pi, sqrt, tan, log
from scipy.integrate import quad
from scipy.optimize import brentq
from constants import A0,A1,A3,tau
h0,h1,h3=[float(x)/(5*sqrt(5)) for x in (A0,A1,A3)]
tau=float(tau)
theta=atan(tau*sqrt(3*h3/h1))
mu=sqrt(h1*3*h3)
def H(t):
    return h0+t*(h1+h3*t*t)
assert H(tau)<0 and h1>0 and h3>0
def test(C,B):
    assert len(C)==len(B)
    P=[c*b for c,b in zip(C,B)]
    assert all(x>y>0 for x,y in zip(P,P[1:]))
    assert sum(C)<=0.5 and max(C)<0.5
    W=[2*log(1+i) for i in range(1,len(C)+1)]
    X=[0]*len(C)
    sigma=[(theta+pi/2)/(4*p*mu) for p in P]
    def Z(i,x):
        return B[i]*sqrt(h1/(3*h3))*tan(theta-4*P[i]*mu*x)
    def value(i,x):
        return 4*C[i]*B[i]**3*H(Z(i,x)/B[i])
    for i,T in enumerate(sigma):
        x,dx=0.6*T,T*1e-6
        assert abs(Z(i,0)-B[i]*tau)<1e-10
        v=(Z(i,x+dx)-Z(i,x-dx))/(2*dx)
        assert abs(v+4*C[i]*B[i]**2*(h1+3*h3*(Z(i,x)/B[i])**2))<1e-7
    s=0.
    for i,T in enumerate(sigma):
        def elapsed(x,y):
            return quad(lambda z: -12/sum(value(k,z) for k in range(i,len(C))),x,y)[0]
        ds=W[i]*elapsed(X[i],T)
        assert ds>0
        for j in range(i+1,len(C)):
            assert W[j]*elapsed(X[j],T)>ds
            X[j]=brentq(lambda z: W[j]*elapsed(X[j],z)-ds,X[j],T)
        assert all(X[j]<T and X[j]<=X[j-1] for j in range(i+2,len(C)))
        s+=ds
        print("strength %.6f  link %.3f  scaled time %.6f"%(C[i],B[i],s))
    return s
s=test([0.25],[1])
integral=quad(lambda t: -12/(H(t)*(h1+3*h3*t*t)), -float("inf"),tau)[0]
assert abs(s-2*log(2)*integral)<1e-7
test([1/32,1/4],[10,1])
test([1/16,1/8,1/5,1/24],[6,2,1,2])
