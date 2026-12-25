"""Exact checks of the hierarchy and a finite-difference check of the paired update."""
from fractions import Fraction as Q
from itertools import product
from math import prod, tanh
from random import Random


def check_hierarchy(k):
    X = list(product((-1, 1), repeat=2*k))
    qs = [tuple((x[i]-x[i+1])//2 for i in range(0,2*k,2)) for x in X]
    y = []
    for q in qs:
        v = 1
        for bit in q[::-1]:
            v = 1 if bit==0 else bit*v
        y.append(v)

    # A height-j marked-tree combination recovers exactly the jth pair difference.
    for j in range(k):
        weights = [label*prod(q[:j]) for label,q in zip(y,qs)]
        multiplier = 2**j*(2 if j+1<k else 1)
        mean = [Q(sum(w*x[i] for w,x in zip(weights,X))*multiplier,len(X)) for i in range(2*k)]
        assert mean == [Q(1,2) if i==2*j else Q(-1,2) if i==2*j+1 else 0 for i in range(2*k)]

    def group(values):
        bins={}
        for i,val in enumerate(values):
            bins.setdefault(val,[]).append(i)
        return list(bins.values())

    cells=[list(range(len(y)))]
    errors=[]
    for t in range(k+1):
        assert cells == group(q[:t] for q in qs)
        mse = 1 - sum(Q(sum(y[i] for i in cell)**2,len(cell)*len(X)) for cell in cells)
        errors.append(str(mse))
        assert mse == (Q(3,4*2**t) if t<k else 0)
        if t==k:
            break
        moments = []
        for cell in cells:
            for label in (-1,1):
                moments.append(tuple(sum(X[i][j] for i in cell if y[i]==label)
                                     for j in range(2*k)))
        cells=group(tuple(sum(a*b for a,b in zip(v,x)) for v in moments) for x in X)
    print(f"k={k} squared errors " + ", ".join(errors))


def paired_update():
    rng=Random(42)
    d,n,N=7,23,6
    X=[[rng.choice((-1.,1.)) for _ in range(d)] for _ in range(n)]
    labels=[int(x[0]*x[1]+x[2]-x[3]>0) for x in X]
    W=[[rng.gauss(0,1/d**.5) for _ in range(d)] for _ in range(N)]
    A=[[rng.gauss(0,1) for _ in range(2)] for _ in range(N)]
    B=[rng.gauss(0,1) for _ in range(N)]

    def dot(w,x):
        return sum(u*v for u,v in zip(w,x))

    def objective(sign,i,j,h):
        loss=0.
        for x,y in zip(X,labels):
            z=dot(W[i],x)+B[i]
            t=sign*(tanh(z+h*x[j])-tanh(z))/(2*N)
            loss+=sum((a*t-int(y==l))**2 for l,a in enumerate(A[i]))/2
        return loss/n

    for i,j,sign in product(range(N),range(d),(-1,1)):
        want=sign*sum(x[j]*A[i][y]*(1-tanh(dot(W[i],x)+B[i])**2)
                      for x,y in zip(X,labels))/n
        h=1e-5
        got=-2*N*(objective(sign,i,j,h)-objective(sign,i,j,-h))/(2*h)
        assert abs(got-want)<1e-8
    print(f"Paired update finite differences passed for all {N*d*2} row coordinates.")


if __name__=="__main__":
    for k in range(1,6):
        check_hierarchy(k)
    paired_update()
