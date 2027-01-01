"""Finite checks for learning a vote over parity gates."""
from fractions import Fraction as Q
from itertools import combinations, product

import numpy as np


def bits(d):
    return np.array(list(product((-1,1),repeat=d)))


def walsh(X, sets):
    return np.stack([X[:,I].prod(axis=1) for I in sets],axis=1)


def derivatives(X, coefficients):
    def derivative(i):
        return sum(c*X[:,tuple(j for j in I if j!=i)].prod(axis=1)
                   for I,c in coefficients.items() if i in I)
    return np.stack([derivative(i) for i in range(X.shape[1])],axis=1)


def matrix(d,l,r,coefficients):
    rows=list(combinations(range(d),l-r))
    cols=list(combinations(range(d),r))
    A=np.array([[coefficients.get(tuple(sorted(I+J)),0)
                 for J in cols] for I in rows],dtype=np.int64)
    return rows,A


def contractions():
    rng=np.random.default_rng(1436)
    d,k=9,5
    X=bits(d)
    b={I:int(rng.integers(-3,4)) for I in combinations(range(d),k)}
    A=walsh(X,b)@np.array(list(b.values()))
    for l in range(1,k+1):
        p={I:int(rng.integers(-3,4)) for I in combinations(range(d),l)}
        P=walsh(X,p)@np.array(list(p.values()))
        target=(derivatives(X,b)*derivatives(X,p)).sum(axis=1)
        assert target.sum()==k*(A@P)
        terms={}
        for r in range(1,l+1):
            rows,B=matrix(d,k,r,b)
            cols,C=matrix(d,l,r,p)
            coeff=r*(B@C.T)
            for i,I in enumerate(rows):
                for j,J in enumerate(cols):
                    if set(I).isdisjoint(J):
                        K=tuple(sorted(I+J))
                        terms[K]=terms.get(K,0)+int(coeff[i,j])
        assert np.array_equal(target,walsh(X,terms)@np.array(list(terms.values())))
    print("Exact contraction identity, including the constant term, passed.")


def gradients():
    rng=np.random.default_rng(511)
    d,m=6,39
    X=bits(d)
    n=len(X)
    chi=walsh(X,list(combinations(range(d),1))+list(combinations(range(d),3)))
    W=rng.normal(size=(m,d))/np.sqrt(d)
    v=rng.normal(size=m)/np.sqrt(m)
    e=rng.normal(size=chi.shape[1]-d)
    e=e/np.linalg.norm(e)
    Y=np.sign(chi[:,d:]@e)
    nu,a=.6,1.34
    h=np.tanh(W@X.T)
    z=v@h
    C=h@chi/n
    H=h-C@chi.T
    u=C.T@v
    assert np.linalg.norm(H@chi)<1e-12
    assert np.linalg.norm(chi@u+v@H-z)<1e-12
    output=np.tanh(z)
    f=(nu*Y-a*output)*(1-output**2)
    g=chi.T@f/n
    dv=a*(C@g+H@f/n)
    da=output@(nu*Y-a*output)/n
    dW=a*(v[:,None]*(1-h*h)*f)@X/n
    dC=((1-h*h)*(dW@X.T))@chi/n
    P=C[:,:d]@np.linalg.pinv(C[:,:d])
    R=np.eye(m)-P
    dP1=R@dC[:,:d]@np.linalg.pinv(C[:,:d])
    dP=dP1+dP1.T
    assert np.linalg.norm(R@C[:,:d])<1e-12
    assert np.linalg.norm(P@dP@P)+np.linalg.norm(R@dP@R)<1e-12
    du=(dC[:,d:].T@R-C[:,d:].T@dP)@v
    du+=a*C[:,d:].T@R@(C[:,d:]@g[d:]+H@f/n)

    def step(t):
        ht=np.tanh((W+t*dW)@X.T)
        value=(a+t*da)*np.tanh((v+t*dv)@ht)
        Ct=ht@chi/n
        Rt=np.eye(m)-Ct[:,:d]@np.linalg.pinv(Ct[:,:d])
        return .5*np.mean((value-nu*Y)**2), Ct[:,d:].T@Rt@(v+t*dv)

    delta=1e-5
    left,u1=step(delta)
    right,u2=step(-delta)
    assert abs((left-right)/(2*delta)+np.sum(dW**2)+dv@dv+da**2)<1e-9
    assert np.linalg.norm((u1-u2)/(2*delta)-du)<1e-9
    print("Exact-cube decomposition and projected gradient checks passed.")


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
    assert Q(1,5)-Q(7,10)*2+1==Q(-1,5)
    assert 1-Q(6,5)/3>Q(1,3)
    print("Power margins for saturation and weighted dissipation passed.")


if __name__=="__main__":
    contractions()
    gradients()
    exponents()
