"""Finite identities from the proof of learning a hidden weighted vote."""
from fractions import Fraction as Q
from itertools import product
import numpy as np


def gradients():
    rng=np.random.default_rng(511)
    d,m=6,12
    X=np.array(list(product((-1,1),repeat=d)))
    n=len(X)
    W=rng.normal(size=(m,d))/np.sqrt(d)
    v=rng.normal(size=m)/np.sqrt(m)
    e=rng.normal(size=d)
    e=e/np.linalg.norm(e)
    Y=np.sign(X@e)
    nu,a=.6,1.34
    h=np.tanh(W@X.T)
    z=v@h
    C=h@X/n
    H=h-C@X.T
    u=C.T@v
    assert np.linalg.norm(H@X)<1e-12
    assert np.linalg.norm(X@u+v@H-z)<1e-12
    output=np.tanh(z)
    f=(nu*Y-a*output)*(1-output**2)
    g=X.T@f/n
    dv=a*(C@g+H@f/n)
    da=output@(nu*Y-a*output)/n
    dW=a*(v[:,None]*(1-h*h)*f)@X/n
    dC=((1-h*h)*(dW@X.T))@X/n
    du=a*C.T@(C@g+H@f/n)+dC.T@v

    def step(t):
        ht=np.tanh((W+t*dW)@X.T)
        value=(a+t*da)*np.tanh((v+t*dv)@ht)
        return .5*np.mean((value-nu*Y)**2), X.T@ht.T@(v+t*dv)/n

    delta=1e-5
    l,u1=step(delta)
    r,u2=step(-delta)
    assert abs((l-r)/(2*delta)+np.sum(dW**2)+dv@dv+da**2)<1e-9
    assert np.linalg.norm((u1-u2)/(2*delta)-du)<1e-9
    print("Exact-cube decomposition and population gradient checks passed.")

    influences=[]
    for i in range(d):
        flipped=np.sign(X@e-2*X[:,i]*e[i])
        influences.append(np.count_nonzero(Y!=flipped)/n)
    assert np.allclose(influences,np.abs(Y@X/n))
    assert sum(influences)<=np.sqrt(d)
    print("Signed monotonicity and total influence checks passed.")


def exponents():
    # L is at most a fixed constant times M^(1/3).
    err=Q(7,50)
    assert Q(98,100)*(1-Q(1,4)-Q(1,100))>Q(7,10)
    assert Q(98,100)*Q(3,4)>Q(7,10)
    assert Q(98,100)*(Q(1,2)-Q(1,100))>Q(2,5)
    assert 4*err>Q(98,300)
    assert err+Q(17,30)>Q(2,3)
    assert Q(1,2)+Q(7,30)>Q(2,3)
    assert Q(1,6)>Q(3,20)>err
    print("Strict power margins in the rare-example and flow estimates passed.")


if __name__=="__main__":
    gradients()
    exponents()
