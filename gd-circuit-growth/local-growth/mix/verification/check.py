"""Independent finite checks of formulas and strict power margins."""
from fractions import Fraction as F
from itertools import product
import numpy as np


def gradients():
    d,m = 6,11
    rng=np.random.default_rng(348)
    W=rng.normal(size=(m,d))/np.sqrt(d)
    V=rng.normal(size=(m,m))/np.sqrt(m)
    a=rng.normal(size=m)/np.sqrt(m)
    X=np.array(list(product((-1,1),repeat=d)))
    n=len(X)
    Y=-np.prod(X[:,:3],axis=1)
    U=V@W
    h=np.tanh(U@X.T)
    Fout=a@h
    C=h@X/n
    H=h-C@X.T
    q=C.T@a
    K=H@H.T/n
    b=h@Y/n
    assert np.linalg.norm(H@X/n)<1e-14
    da=b-K@a-C@q
    assert np.linalg.norm(da-h@(Y-Fout)/n)<1e-14
    G=((a[:,None]*(1-h*h))*(Y-Fout))@X/n
    dV=G@W.T
    dW=V.T@G
    S=W.T@W
    T=V@V.T
    assert np.linalg.norm(dV@W+V@dW-G@S-T@G)<1e-14
    assert np.linalg.norm(dW.T@W+W.T@dW-G.T@U-U.T@G)<1e-14
    assert np.linalg.norm(dV@V.T+V@dV.T-G@U.T-U@G.T)<1e-14
    def loss(step):
        Ustep=(V+step*dV)@(W+step*dW)
        return np.mean(((a+step*da)@np.tanh(Ustep@X.T)-Y)**2)/2
    delta=1e-5
    de=(loss(delta)-loss(-delta))/(2*delta)
    assert abs(de+sum(np.sum(J**2) for J in (dV,dW,da)))<1e-8
    print("Effective gradients, Gram equations and energy derivative passed.")
    M=m/d
    scale=d**1.5
    L=C/np.sqrt(M)
    mat=np.block([[K,L],[L.T,-np.eye(d)/M]])
    A,p=np.split(np.linalg.solve(mat,np.r_[scale*b,np.zeros(d)]),[m])
    assert np.linalg.norm((K+C@C.T)@A-scale*b)<1e-10
    assert np.linalg.norm(C.T@A-p/np.sqrt(M))<1e-10
    print("The saddle system and population least squares agree.")


def powers():
    # Each exponent must be strictly negative. Polylogarithms omitted.
    beta=F(5,8)
    m=beta+1
    D=m/2-F(3,2)
    r=-F(7,16)
    sc=-beta/4
    post=-F(49,100)*beta
    terms=[
        D+beta, D+F(1,8)+F(1,2), D+m/2-F(1,2),
        m/2+beta-2, F(1,2)-beta,
        F(1,2)+5*sc, 1-2*beta, sc-beta/2-r,
        3*r+m/2+beta/2, 2*r+beta/2+m/2-F(1,2), 2*r+beta,
        post*2+F(1,2), 3*post+beta,
        -F(98,100)*beta-3*sc,
        -F(98,100)*beta-sc-post, -beta/2-post]
    assert max(terms)<0
    print(len(terms),"strict power checks passed. Smallest margin", -max(terms))


def majority():
    bg=np.array(list(product((-1,1),repeat=3)))
    y=-np.prod(bg,axis=1)
    total=bg.sum(axis=1)
    gate=np.sign(total)
    assert np.all(2*gate==total+y)
    assert np.allclose(np.mean(gate[:,None]*bg,axis=0),.5)
    rng=np.random.default_rng(549)
    for _ in range(32):
        w=rng.uniform(.1,3,size=3)
        v=rng.standard_normal(4)
        noise=np.array(list(product((-1,1),repeat=4)))@v
        def deriv(x): return 1-np.tanh(x)**2
        d=np.array([deriv(w.sum()-2*wi+noise).mean() for wi in w])
        analytic=(d.sum()-2*d-deriv(w.sum()+noise).mean())/4
        all_grad=bg.T@(deriv((bg@w)[:,None]+noise).mean(axis=1)*y)/8
        assert np.linalg.norm(analytic-all_grad)<1e-14
    print("Majority decomposition and active gradient by margin groups passed.")


if __name__=="__main__":
    gradients()
    powers()
    majority()
