"""Exact finite checks of the input and coordinate refinement tests."""
from fractions import Fraction
from collections import Counter
from itertools import product
from functools import lru_cache
from math import prod
import argparse


@lru_cache(None)
def cube(k):
    return tuple(product((-1, 1), repeat=k))


def dots(x, vectors):
    return tuple(sum(a*b for a, b in zip(x,v)) for v in vectors)


def cells(items):
    buckets = {}
    for j,key in enumerate(items):
        buckets.setdefault(key, []).append(j)
    return tuple(tuple(xs) for xs in buckets.values())


def moments(X, y, P):
    for C in P:
        yield tuple(sum(X[j][i] for j in C) for i in range(len(X[0])))
        yield tuple(sum(y[j]*X[j][i] for j in C) for i in range(len(X[0])))


def trajectory(X, y):
    P = (tuple(range(len(y))),)
    while True:
        yield P
        v = tuple(moments(X, y, P))
        Q = cells(dots(x, v) for x in X)
        # Every old unsigned/signed moment is a sum of new ones.
        if P == Q:
            break
        assert len(Q)>len(P)
        P=Q


def blocktest(X,y):
    k = len(X[0])
    directions = ()
    while True:
        P = cells(dots(x,directions) for x in X)
        vectors = directions + tuple(moments(X,y,P))[1::2]
        blocks = {}
        for i in range(k):
            sig = tuple(v[i] for v in vectors)
            if not any(sig):
                continue
            sign = 1 if sig > (0,)*len(sig) else -1
            key = tuple(sign*a for a in sig)
            blocks.setdefault(key,[0]*k)[i] = sign
        V = tuple(map(tuple,blocks.values()))
        if directions==V:
            return P
        assert len(V)>len(directions)
        directions=V


def risk(y,P):
    return 1-sum(Fraction(sum(y[i] for i in C)**2,len(y)*len(C)) for C in P)


def msp(X,y):
    k=len(X[0])
    # Fast Walsh transform. Parity sign depends on bit ordering but zeros do not.
    a=list(y)
    for j in range(k):
        b = 1<<j
        for i in range(len(a)):
            if not i & b:
                a[i],a[i+b]=a[i]+a[i+b],a[i]-a[i+b]
    terms = [i for i,v in enumerate(a) if v]
    active = 0
    while True:
        prev = active
        for i in terms:
            if (i&~active).bit_count()<=1:
                active |= i
        if prev==active:
            return all(i & ~active == 0 for i in terms)


def examples():
    X=cube(3)
    y=[1 if a+a*b+a*b*c>0 else -1 for a,b,c in X]
    assert [risk(y,P) for P in trajectory(X,y)] == [1,Fraction(3,4),0]
    X=cube(4)
    y=[1 if a+b+a*c+b*d>=0 else -1 for a,b,c,d in X]
    cells_t = list(trajectory(X,y))
    assert [len(P) for P in cells_t]==[1,9]
    assert msp(X,y) and risk(y,cells_t[-1])==Fraction(1,4)
    assert tuple(moments(X,y,cells_t[0]))[1]==(6,6,-2,-2)
    assert blocktest(X,y)==cells_t[-1]
    for k in range(2,10):
        X=cube(k)
        y=[prod(x) for x in X]
        assert len(list(trajectory(X,y)))==1
        if k%2:
            y=[1 if sum(x)>0 else -1 for x in X]
            assert risk(y,next(P for j,P in enumerate(trajectory(X,y)) if j==1))==0
    print("Prefix-majority, paired-swap, parity and majority examples passed.")


def exhaustive(k):
    X=cube(k)
    counts=Counter()
    for y in product((-1,1),repeat=len(X)):
        cells_t=list(trajectory(X,y))
        assert len(cells_t)<=k+1
        assert cells_t[-1]==blocktest(X,y)
        if risk(y,cells_t[-1])==0:
            assert msp(X,y)
            counts[len(cells_t)-1]+=1
        elif msp(X,y):
            counts["MSP exception"]+=1
        else:
            counts["non-MSP"]+=1
    print(f"k={k}",sum(counts.values()),"rules")
    for key in (*range(k+1),"MSP exception","non-MSP"):
        print(f"  {key}: {counts[key]}")


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--all-four',action='store_true',help='include all 65536 four-bit rules')
    args=parser.parse_args()
    examples()
    for k in range(1,5 if args.all_four else 4):
        exhaustive(k)
