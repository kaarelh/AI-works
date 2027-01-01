"""Make untrusted polynomial paths. The certificate uses no solver error estimates."""
import numpy as np
from scipy.special import roots_hermitenorm
from scipy.integrate import solve_ivp
from terms import atoms, cases
from seed import barriers, threshold


def field(rule):
    n=cases[rule]
    z,mu,f=zip(*atoms(rule))
    z=np.array(z,dtype=float).T
    mu,f=np.array([mu,f],dtype=float)
    g,pi = roots_hermitenorm(180)
    pi = pi[90:]/np.sqrt(2*np.pi)
    g = g[90:]
    ng = np.array(n)
    def velocity(state,loss=False):
        r,a=state[-2:]
        l=state[:-2]@z
        x=l[:,None]
        w=r*g
        T=np.tanh(x)
        V=np.tanh(w)
        left,right=np.tanh(x-w),np.tanh(x+w)
        dl,dr=1-left*left,1-right*right
        h0 = (left+right)@pi
        h1 = (dl+dr)@pi
        h2 = (-2*(left*dl+right*dr))@pi
        h3 = ((4-6*dl)*dl+(4-6*dr)*dr)@pi
        b = z@(mu*h0)/ng
        m = mu@h1
        L = (f*mu)@h0
        d = 1-m-r*r*m*m-np.dot(b*ng,b)
        force=(f+a*(b@z))*mu
        F=force*h1+a*0.5*(1+2*r*r*m)*mu*h2
        Fr=force@h2+a*0.5*((1+2*r*r*m)*(mu@h3)+2*m*m)
        if loss:return f@(f*mu)-2*a*L+a*a*d
        return np.r_[a*(z@F)/ng,a*r*Fr,L-a*d]
    return velocity


def path(rule):
    velocity=field(rule)
    def v1(x,z):
        f=velocity(np.r_[x,z])
        return f[1:]/f[0]
    start=tuple(float(y.mid()) for y in barriers(rule))
    a=solve_ivp(v1,[float(threshold),.7],start[1:],
            method='BDF',dense_output=True,rtol=2e-10,atol=1e-13)
    if not a.success:
        print(a.t[-1],a.y[:,-1],len(a.t));raise RuntimeError(a.message)
    b=solve_ivp(lambda _,z: velocity(z),[0,500],np.r_[.7,a.y[:,-1]],
                method='DOP853',dense_output=True,rtol=2e-13,atol=1e-15)
    if not b.success: raise RuntimeError(b.message)
    return a.sol,b.sol


if __name__=="__main__":
    for key in cases:
        a,b=path(key)
        print(key,a(.7))
        f=field(key)
        for t in (10,30,60,120,250,500):
            print(t,b(t),f(b(t),True)**.5)
