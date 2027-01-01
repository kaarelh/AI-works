"""Make untrusted polynomial paths. The certificate uses no solver error estimates."""
import numpy as np
from scipy.special import roots_hermitenorm
from scipy.integrate import solve_ivp
from terms import atoms, cases
from seed import barriers, threshold


def path(rule):
    n,p = cases[rule][:2]
    x,y,mu,f = np.array(list(atoms(rule)),dtype=float).T
    g,pi = roots_hermitenorm(180)
    pi = pi[90:]/np.sqrt(2*np.pi)
    g = g[90:]
    z = np.vstack([x,y])
    ng = np.array([n,p])
    def velocity(state):
        s,t,r,a = state
        T = np.tanh((x*s+y*t)[:,None])
        V = np.tanh(r*g)
        left,right=(T-V)/(1-T*V),(T+V)/(1+T*V)
        dl,dr=1-left*left,1-right*right
        h0 = (2*T*(1-V*V)/(1-T*T*V*V))@pi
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
        return np.array([a*F@x/n,a*F@y/p,a*r*Fr,L-a*d])
    def v1(t,z):
        s,r,a=z
        f=velocity((s,t,r,a))
        return np.array([f[0],f[2],f[3]])/f[1]
    start=tuple(float(y.mid()) for y in barriers(rule))
    a=solve_ivp(v1,[float(threshold),.7],np.array(start)[[0,2,3]],
            method='BDF',dense_output=True,rtol=2e-10,atol=1e-13)
    if not a.success:
        print(a.t[-1],a.y[:,-1],len(a.t));raise RuntimeError(a.message)
    s,r,c=a.y[:,-1]
    b=solve_ivp(lambda _,z: velocity(z),[0,250],[s,.7,r,c],
                method='DOP853',dense_output=True,rtol=2e-13,atol=1e-15)
    if not b.success:
        raise RuntimeError(b.message)
    return a.sol,b.sol


if __name__=="__main__":
    for key in cases:
        a,b=path(key)
        print(key,a(.7),b(50),b(250))
