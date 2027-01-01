"""Reproduce the computer-assisted proof and the finite algebra in the paper."""
import itertools
import math
from fractions import Fraction as Q
import sympy as sp
from enclose import path, first, second, length
from heat import R, need
from terms import cases, atoms


def odd_rules():
    found = set()
    xs = [(x,y,z,1) for x,y,z in itertools.product((-1,1),repeat=3)]
    for y in itertools.product((-1,1),repeat=8):
        mag = tuple(sorted(Q(abs(sum(a*math.prod(x)*x[i] for a,x in zip(y,xs))),2)
                           for i in range(4)))
        found.add(mag)  # stored at 4 times the absolute coefficients
    want = {(0,0,0,0),(0,0,0,2),(0,0,0,4)}
    for k,l,c,b in cases.values():
        want.add(tuple(sorted([c]*k+[b]*l)))
    need(found == want, "four-bit orbits")
    print("All 256 odd four-bit rules checked.")


def algebra():
    X,Y=sp.symbols("X Y", positive=True)
    u,v=sp.symbols("u v", positive=True)
    z=[0,X,Y,(X+Y)/(1+X*Y),(Y-X)/(1-Y*X)]
    def mean(j):
        return sum(p*x**j for p,x in zip([2,2,2,1,1],z))/8
    def coeff(t):
        return (2*t[1]-t[3]+t[4])/8,(2*t[2]-t[3]-t[4])/8
    A,B=coeff(z)
    Aw,Bw=coeff([t**3-t for t in z])
    D=sp.factor(mean(4)-mean(2)**2+4*(A*Aw+B*Bw))
    D=sp.factor(D.subs({X:sp.sqrt(u/(1+u)),Y:sp.sqrt(v/(1+v))}))
    def P1(a,b):
        return a**4*((3*b**2+4)*a**2+(16-8*b-10*b**2)*a
                     +31*b**2-8*b+24)+16*a**3+4*a**2
    P0=sp.cancel(16*(1+u)**2*(1+v)**2*(1+u+v)**4*D)
    left=sp.Poly(P0-P1(u,v)-P1(v,u)-128*u**2*v**2,u,v)
    need(min(left.coeffs())>=0,"pair polynomial")
    print("Pair variance polynomial checked exactly.")


centers = {
    'equal': (".93436",".93436",0,"2.03288"),
    'pair': (".71630","1.47566",0,"2.29769"),
    'one': (".91437","1.25605",0,"3.13058"),
    'three': ("1.11416","1.46507",0,"3.12464")
}


def local(rule):
    k,l,*_=cases[rule]
    s,t,r,a=map(R,centers[rule])
    C=[[R(0) for _ in range(3)] for j in range(2)]
    m=m2=R(0)
    H=[R(0),R(0)]
    for x,y,prob,label in atoms(rule):
        h=(x*s+y*t).tanh()
        D=1-h*h
        m+=prob*D
        m2+=prob*D*D
        chi=(-1)**((x+y+4)//2)
        S,U=R(x)/R(k).sqrt(),R(y)/R(l).sqrt()
        for i,basis in enumerate((chi*S,chi*U)):
            H[i]+=prob*basis*(a*h-label)
            for j,val in enumerate((a*D*S,a*D*U,h)):
                C[i][j]+=prob*basis*val
    err=sum(h*h for h in H).sqrt()
    if rule in ('pair','equal'):
        # Radius .0001 in weighted coordinates contributes at most .0005.
        need(err<R(".2"),"strict gain at center")
        return
    need(err<R(".0001"),"small residual")
    need(a*a*(m2-m*m)>R("1.2")**2, "noise direction")
    gram=[[sum(e*f for e,f in zip(u,v)) for u in C] for v in C]
    gram[0][0]-=R(".24")**2
    gram[1][1]-=R(".24")**2
    need(gram[0][0]>0 and gram[1][1]*gram[0][0]>gram[0][1]*gram[1][0],
         "two-dimensional projection")


def verify(rule):
    local(rule)
    early,late=path(rule)
    state=first(rule,early)
    z,rad=second(rule,late,state)
    delta=[a-R(b) for a,b in zip(z,centers[rule])]
    need(length(rule,delta)+rad < R("0.0001"),"entry")
    if rule in ('equal','pair'):
        need(abs(z[2])+rad < R("0.00001"), "small noise")
    print(rule,"entry and local conditions certified.",flush=True)


if __name__=="__main__":
    odd_rules()
    algebra()
    for key in cases:
        verify(key)
