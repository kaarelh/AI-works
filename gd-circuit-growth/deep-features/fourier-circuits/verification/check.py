"""Exact finite checks for the mixed-degree vote argument. Standard library only."""
from fractions import Fraction as F
from itertools import product
from math import comb, prod


def partitions(q, j):
    if q == 1:
        yield (j,)
        return
    for k in range(1+j//q):
        for item in partitions(q-1, j-q*k):
            yield item+(k,)


def weighted():
    n = 0
    for q in range(1, 7):
        b = q*q+1
        a = b+q*q+1
        w = [a*i-b-i*i for i in range(1,q+1)]
        assert min(w)>0
        for l in range(1,7):
            for r in range(1,q+1):
                for m in partitions(q,r*l):
                    if sum(m)<l:
                        continue
                    n += 1
                    wt = sum(i*j for i,j in zip(w,m))
                    assert wt < w[r-1]*l or (wt==w[r-1]*l and m[r-1]==l)
    print("Leading term inequalities, including ties with the claimed term:",n)


def P(k,s,a):
    return sum((-1)**j*comb((k-s)//2,j)*comb((k+s)//2,a-j) for j in range(a+1))


def projections():
    # A bit, a negative bit, two products of pairs, a product of three.
    ks=(2,2,1)
    d=9
    X=list(product((-1,1), repeat=d))
    def counts(x):
        return x[0]-x[1], x[2]*x[3]+x[4]*x[5], prod(x[6:])
    raw=[counts(x) for x in X]
    types=sorted(set(raw))
    assert len(types)==prod(k+1 for k in ks)
    # One representative per type suffices after grouping by the vote values.
    reps={counts(x):x for x in X}
    Q=list(product(*(range(k+1) for k in ks)))
    degree={a:sum((i+1)*j for i,j in enumerate(a)) for a in Q}
    value={(s,a):prod(P(k,t,j) for k,t,j in zip(ks,s,a)) for s in types for a in Q}
    masses={s:F(raw.count(s),len(raw)) for s in types}
    norm={a:prod(comb(k,j) for k,j in zip(ks,a)) for a in Q}
    for a,b in product(Q,repeat=2):
        assert sum(masses[s]*value[s,a]*value[s,b] for s in types)==(a==b)*norm[a]
    for s in types:
        # Krawtchouk kernel of the raw cube acting on every type indicator.
        direct={t:[0]*(d+1) for t in types}
        for x,t in zip(X,raw):
            dot=sum(u*v for u,v in zip(x,reps[s]))
            for j in range(d+1):
                direct[t][j]+=P(d,dot,j)
        for t in types:
            scores=[F(0)]*(d+1)
            for a in Q:
                scores[degree[a]]+=F(value[s,a]*value[t,a], norm[a])*masses[t]
            assert [F(x,len(X)) for x in direct[t]]==scores
            assert sum(scores)==int(s==t)
    print("Type indicators, evaluation types, raw degrees:",len(types),len(types),d+1)


def truncated(k,s,n):
    # Evaluate the coefficients at integer arguments using the recurrence.
    out=[F(1),F(s)]
    for i in range(1,n):
        out.append((s*out[-1]-(k-i+1)*out[-2])/(i+1))
    return out


def specialize():
    n=16
    total=0
    for k in range(n):
        for s in range(-k,k+1,2):
            for i,value in enumerate(truncated(k,s,n)):
                assert value==P(k,s,i)
                if i>k:
                    assert value==0
                    assert prod(k-j for j in range(i) if k!=j)!=0
                    total+=1
    print("Out-of-range factors at valid counts and simple denominator roots:",total)


weighted()
projections()
specialize()
