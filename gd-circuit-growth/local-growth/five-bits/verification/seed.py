"""Barriers for the approach to x=1/400 from infinitesimal starts."""
from math import factorial
from heat import R, heat, need, symmetric
from terms import cases, atoms

threshold = R(1)/400
u0 = {"tie": [(R(17).sqrt()-3)/2],
      "P3": [(R(5).sqrt()-1)/2],
      "P2": [R(7)/R(60).sqrt(),R(3)/R(60).sqrt()],
      "H": [(R(1)/2).sqrt()]}


def test(rule, u, w, t2, b):
    n=cases[rule]
    P=len(n)
    T=Tw=M=Mw=0
    U=[0]*P
    Uw=[0]*P
    T1=[0]*P
    M1=[0]*P
    U1=[[0]*P for _ in U]
    h=heat(R(0),w,11)
    for x,prob,label in atoms(rule):
        q=x[0]+sum(z*t for z,t in zip(x[1:],u))
        qpower=[R(1)]
        for _ in range(13):qpower.append(qpower[-1]*q)
        def shift(j, start):
            need(w>R("0.98"),"initial variance")
            value=symmetric((R(factorial(13))/R("0.98")**13).sqrt())*qpower[13-j]/factorial(13-j)
            for k in (11,9,7,5,3,1):
                if k<j+start: break
                value=h[k]*qpower[k-j]/factorial(k-j)+t2*value
            return value
        a0,a1,a2,a3 = shift(0,1),shift(1,0),shift(2,1),shift(3,0)
        T+=prob*label*shift(0,3)
        Tw+=prob*label*shift(2,3)/2
        M+=prob*a1
        Mw+=prob*a3/2
        for i in range(P):
            T1[i]+=prob*label*x[i]*shift(1,2)
            M1[i]+=prob*x[i]*a2
            U[i]+=prob*x[i]*a0
            Uw[i]+=prob*x[i]*a2/2
            for j in range(P):
                U1[i][j]+=prob*x[i]*x[j]*a1
    D=1-M-w*M*M-t2*sum(z*z/t for z,t in zip(U,n))
    K=1+2*w*M
    D1=[-K*M1[i]-2*sum(y*v[i]/t for y,v,t in zip(U,U1,n)) for i in range(P)]
    Dw=-K*Mw-M*M-2*t2*sum(y*v/t for y,v,t in zip(U,Uw,n))
    S=[(2*z-b*t2*y)/t for z,y,t in zip(T1,D1,n)]
    Z=S[0]
    W=2*Tw-b*Dw
    return T,D,Z,[g-z*Z for g,z in zip(S[1:],u)],2*w*W/Z,2*(T-b*D)-3*b*b*t2*t2*Z


def barriers(rule,verbose=False):
    uc=u0[rule]
    t2=R(0).union(threshold**2)
    T,D,_,_,_,_=test(rule,uc,R(1),R(0),0)
    bc=(T/D).mid()
    _,_,_,P,w1,B=test(rule,uc,R(1),R(0),bc)
    need(max(map(abs,P)) < R("1e-15"),"peak equation")
    du,db,dw = R("0.00025"), R("0.09"), R("0.05")
    need(abs(T/D-bc)<db,"initial amplitude")
    w=R(1)+(w1+symmetric(dw))*t2
    u=[y+symmetric(du) for y in uc]
    b=bc+symmetric(db)
    _,_,Z,_,slope,_=test(rule,u,w,t2,b)
    if verbose:
        print(rule,'center',*map(float,(*uc,bc,w1)))
        print('slope',slope,slope-w1,Z)
    need(Z>0 and w1+dw<0,"growth direction")
    need(b>0 and min(u)>0,"positive intervals")
    for side in (1,-1):
        E=test(rule,u,w,t2,bc+side*db)[5]
        need(side*E<0,"amplitude barrier")
        for i,v in enumerate(uc):
            testu=list(u)
            testu[i]=v+side*du
            for j in range(4 if len(uc)>1 else 1):
                if len(uc)>1:
                    testu[1-i]=uc[1-i]+du*(2*j-3)/4+symmetric(du/4)
                A=test(rule,testu,w,t2,b)[3][i]
                if verbose: print('face',side,i,float((A*side).upper()),float((E*side).upper()))
                need(side*A<0,"seed barriers")
    need(abs(slope-w1)<dw,"seed slope")
    return [threshold]+[y*threshold for y in u]+[(1+threshold**2*(w1+symmetric(dw))).sqrt(),b*threshold**3]


if __name__=='__main__':
    for rule in cases:
        try:
            print(barriers(rule,True))
        except ArithmeticError as e:
            print(rule,e)
