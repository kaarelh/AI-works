"""Barriers for the approach to t=1/200 from infinitesimal starts."""
from math import factorial
from heat import R, heat, need, symmetric
from terms import cases, atoms

threshold = R(1)/200
u0 = {"equal": R(1), "pair": (R(1)/2).sqrt(),
      "one": (R(33).sqrt()-3)/4,
      "three": (R(2)/3).sqrt()}
# Each point is the initial ratio s/t maximizing the cubic.

def test(rule, u, w, t2, b):
    n, p = cases[rule][:2]
    T = Ts = Tt = Tw = M = Ms = Mt = Mw = 0
    U = Us = Ut = Uw = V = Vs = Vt = Vw = 0
    for x,y,prob,label in atoms(rule):
        q = x*u+y
        qpower=[R(1)]
        for _ in range(13): qpower.append(qpower[-1]*q)
        h = heat(R(0), w, 11)
        # Expand around z=0, divide by the lowest remaining power of t.
        # For T remove the linear term by orthogonality to x and y.
        def shift(j, start):
            need(w > R("0.98"), "initial variance")
            value = symmetric((R(factorial(13))/R("0.98")**13).sqrt())*qpower[13-j]/factorial(13-j)
            for k in (11, 9, 7, 5, 3, 1):
                if k < j+start:
                    break
                value = h[k]*qpower[k-j]/factorial(k-j)+t2*value
            return value
        a0,a1,a2,a3 = shift(0,1),shift(1,0),shift(2,1),shift(3,0)
        T += prob*label*shift(0,3)
        Ts += prob*label*x*shift(1,2)
        Tt += prob*label*y*shift(1,2)
        Tw += prob*label*shift(2,3)/2
        M += prob*a1
        Ms += prob*x*a2
        Mt += prob*y*a2
        Mw += prob*a3/2
        U += prob*x*a0
        Us += prob*x*x*a1
        Ut += prob*x*y*a1
        Uw += prob*x*a2/2
        V += prob*y*a0
        Vs += prob*y*x*a1
        Vt += prob*y*y*a1
        Vw += prob*y*a2/2
    D = 1-M-w*M*M-t2*(U*U/n+V*V/p)
    K = 1+2*w*M
    Ds = -K*Ms-2*(U*Us/n+V*Vs/p)
    Dt = -K*Mt-2*(U*Ut/n+V*Vt/p)
    Dw = -K*Mw-M*M-2*t2*(U*Uw/n+V*Vw/p)
    S = 2*Ts-b*t2*Ds
    Z = 2*Tt-b*t2*Dt
    W = 2*Tw-b*Dw
    return T,D,Z,p*S/n-u*Z,2*p*w*W/Z,2*p*(T-b*D)-3*b*b*t2*t2*Z


def barriers(rule, verbose=False):
    uc = u0[rule]
    T,D,_,_,_,_ = test(rule,uc,R(1),R(0),0)
    bc = (T/D).mid()
    _,_,_,P,w1,B = test(rule,uc,R(1),R(0),bc)
    need(abs(P) < R("1e-15"), "peak equation")
    du,db,dw = R("0.00025"), R("0.06"), R("0.05")
    need(abs(T/D-bc)<db,"initial amplitude")
    t2 = R(0).union(threshold**2)
    w = R(1) + (w1+symmetric(dw))*t2
    u = uc+symmetric(du)
    b = bc+symmetric(db)
    _,_,Z,_,slope,_=test(rule,u,w,t2,b)

    if verbose:
        print(rule, 'center',*map(float,(uc,bc,w1)))
        print('slope',slope, slope-w1, Z)
    need(Z > 0 and w1+dw < 0, "growth direction")
    need(b>0 and u>0, "positive intervals")
    for side in (1,-1):
        A=test(rule,uc+side*du,w,t2,b)[3]
        E=test(rule,u,w,t2,bc+side*db)[5]

        if verbose: print('face',side,float((A*side).upper()),float((E*side).upper()))
        need(side*A<0 and side*E<0, "seed barriers")
    need(abs(slope-w1)<dw,"seed slope")
    return [u*threshold,threshold,(1+threshold**2*(w1+symmetric(dw))).sqrt(),b*threshold**3]

if __name__=='__main__':
    for rule in cases:
        print(barriers(rule,True))
