"""Exact arithmetic for the first fit and the scaled cubic of the residual."""
from fractions import Fraction as F
from itertools import product
from math import comb

c, e = F(1, 2), F(1, 4)
pts = list(product(range(-5, 6, 2), repeat=2))
def avg(i):
    return F(comb(5,(i+5)//2), 32)
p = [avg(i)*avg(j) for i, j in pts]
A, B = map(list, zip(*pts))
def vec(f):
    return [f(i,j) for i,j in pts]
def dot(x,y):
    return sum(q*u*v for q,u,v in zip(p,x,y))
def lin(*pairs):
    return [sum(q*x[i] for q,x in pairs) for i in range(len(pts))]
def P(x):
    return lin((1,x),(-dot(x,A)/5,A),(-dot(x,B)/5,B))
def phi(s,l=0):
    t = (F(4)**s-1)/(F(4)**s+1)
    return [t, 1-t*t, -2*t*(1-t*t), (-2+6*t*t)*(1-t*t),
            (16*t-24*t**3)*(1-t*t)][l]
def col(j,l):
    if j==0:
        return P(vec(lambda i,u: u**l*phi(i,l)))
    return P(vec(lambda i,u: c*(i if j==1 else u)*u**l*phi(i,l+1)))
def cube(y):
    return [-dot(y,z) for z in [vec(lambda i,j:(i**3-13*i)//6),
                                 vec(lambda i,j:(i*i-5)*j//2),
                                 vec(lambda i,j:i*(j*j-5)//2),
                                 vec(lambda i,j:(j**3-13*j)//6)]]
r = P(vec(lambda i,j:e*phi(j)))
X,Y,T = (col(j,0) for j in range(3))
Tp = col(2,1)
z = dot(r,col(2,2))/(2*dot(T,T))
x2, y2, xy = dot(X,X), dot(Y,Y), dot(X,Y)
det = x2*y2-xy**2
assert det>0
u,v = [dot(r,col(j,3))/6 - z*(dot(T,col(j,1))+dot(col(j,0),Tp))
       for j in (0,1)]
s0,s1 = (y2*u-xy*v)/det,(x2*v-xy*u)/det
A0 = cube(lin((-z,Tp),(-s0,X),(-s1,Y)))[0]
A1 = -z*cube(T)[1]
A3 = cube(r)[3]
tau = cube(lin((c,col(0,1))))[1]/(3*c*cube(X)[0])
H = A0+A1*tau+A3*tau**3
for name,v,lo,hi in [('tau',tau,172,174), ('z',z,-37,-35),
                     ('A0',A0,-454,-451), ('A1',A1,68,70),
                     ('A3',A3,18,19), ('Hscaled',H,-245,-230)]:
    assert lo < 100*v < hi
    print(f"{name} {float(v):.9f}")
