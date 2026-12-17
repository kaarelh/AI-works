"""Exact sanity checks. Run with CPython 3.10 or later. No external packages."""
from fractions import Fraction as F
from itertools import combinations, product
from math import comb
from random import Random

rng = Random(10502)


def proportional(weights):
    return [F(x, sum(weights)) for x in weights]


def distribution(n):
    return proportional([rng.randrange(1,5) for _ in range(n)])


def dot(x,y):
    return sum(a*b for a,b in zip(x,y))


def vertices(rows, dim):
    """Extreme points of nonnegative x with a dot x <= b for each (a,b)."""
    rows=list(rows)
    rows += [([-int(i==j) for j in range(dim)],0) for i in range(dim)]
    for active in combinations(rows, dim):
        mat=[[F(x) for x in a]+[F(b)] for a,b in active]
        for j in range(dim):
            k=next((k for k in range(j,dim) if mat[k][j]),None)
            if k is None:
                break
            mat[j],mat[k]=mat[k],mat[j]
            mat[j]=[x/mat[j][j] for x in mat[j]]
            for k in range(dim):
                if k!=j and mat[k][j]:
                    a=mat[k][j]
                    mat[k]=[x-a*y for x,y in zip(mat[k],mat[j])]
        else:
            x=[row[-1] for row in mat]
            if all(dot(a,x)<=b for a,b in rows):
                yield x


def finite_game(T,A,B):
    """Solve both finite-horizon LPs by exact rational vertex enumeration."""
    R,N=len(A),len(A[0])
    pl=[]
    for t,i in product(range(T),range(N)):
        row=[int(t==0)]
        for s,j in product(range(1,T),range(R)):
            row.append((t==s)*B[j][i]-(t+1==s)*A[j][i])
        pl.append((row,int(t==T-1)))
    dl=[([int(i<N) for i in range(T*N)],1),
        ([-int(i<N) for i in range(T*N)],-1)]
    for s,j in product(range(T-1),range(R)):
        dl.append(([(t==s)*A[j][i]-(t==s+1)*B[j][i]
                    for t,i in product(range(T),range(N))],0))
    u=max(vertices(pl,1+R*(T-1)),key=lambda x:x[0])
    p=min(vertices(dl,T*N),key=lambda x:sum(x[-N:]))
    value=u[0]
    assert value == sum(p[-N:]) >= 1
    U=[[value]+[0]*(R-1)]+[u[1+t*R:1+(t+1)*R] for t in range(T-1)]+[[1]+[0]*(R-1)]
    S=[p[t*N:(t+1)*N] for t in range(T)]
    # Independently compute the attained scores along every reachable path.
    def verify(t,j,capital):
        if t==T:
            assert j==0 and capital>=value
            return 1
        count=0
        for i in range(N):
            if not B[j][i]:
                continue
            P=proportional([U[t+1][k]*A[k][i] for k in range(R)])
            Q=proportional([U[t][k]*B[k][i] for k in range(R)])
            for k,w in enumerate(P):
                if w:
                    count+=verify(t+1,k,capital*Q[j]*A[k][i]/(w*B[j][i]))
        return count
    n=verify(0,0,F(1))
    # A fixed reverse tree, plus improvised forward choices.
    reverse={(t,i,k):distribution(R) for t,i,k in product(range(T),range(N),range(R))}
    def play(t,j):
        if t==T:
            return F(1)
        D=proportional([x*y for x,y in zip(S[t],B[j])])
        mean=0
        for i,v in enumerate(D):
            if not v:
                continue
            P=distribution(R) if t+1<T else [1]+[0]*(R-1)
            for k,w in enumerate(P):
                if w and A[k][i]:
                    score=reverse[t,i,k][j]*A[k][i]/(w*B[j][i])
                    mean+=v*w*score*play(t+1,k)
        return mean
    assert play(0,0)<=value
    return value,n


def early_finish():
    """Test the first-return bound with a stationary reverse tree."""
    R,N,T=3,2,4
    p=distribution(N)
    B=[[1]*N]+[[rng.randint(1,4) for _ in p] for _ in range(R-1)]
    A=[[F(rng.randint(0,3),4) for _ in p]]
    for j in range(1,R):
        a=[rng.randint(1,3) for _ in p]
        A.append([F(x)*dot(B[j],p)/dot(a,p) for x in a])
    Q={(k,i):distribution(R) for k,i in product(range(R),range(N))}
    def mean(t,j):
        result=0
        for i,v in enumerate(proportional([x*y for x,y in zip(p,B[j])])):
            P=distribution(R) if t+1<T else [1]+[0]*(R-1)
            for k,w in enumerate(P):
                if w:
                    score=Q[k,i][j]*A[k][i]/(w*B[j][i])
                    result+=v*w*score*(mean(t+1,k) if k else 1)
        return result
    assert mean(0,0)<=dot(A[0],p)


def rank(vectors):
    basis={}
    for v in vectors:
        while v and v.bit_length() in basis:
            v ^= basis[v.bit_length()]
        if v:
            basis[v.bit_length()]=v
    return len(basis)


def cube(k):
    d=2*k+1
    n=1<<d
    L=[z for z in range(n) if z.bit_count()<=k]
    phi=[sum(1<<i for i,s in enumerate(L) if s & z == s) for z in range(n)]
    # Majority case. Each slot adds rank to other members of its label class
    # and none adds rank to the opposite class.
    for side in [L,[z for z in range(n) if z not in L]]:
        assert rank(phi[z] for z in side) == n//2
    # Fundamental circuit where the all-ones point is expanded in the lower ball basis.
    C=[n-1]+[z for z in L if k & (k-z.bit_count()) == 0]
    checksum=0
    for z in C:
        checksum ^= phi[z]
    assert checksum == 0 and rank(phi[z] for z in C) == len(C)-1
    if k & (k-1)==0:
        assert len(C) == 4**k
    if k==1:
        for y in range(1<<n):
            for x in range(n):
                valid=0
                for a in (0,1):
                    V=[phi[z] for z in range(n) if z!=x and (y>>z)&1!=a]
                    valid+=rank(V+[phi[x]])>rank(V)
                assert valid==1
    return len(C)


def primes():
    def disc(c):
        return 64-27*(1+4*c)**2
    assert (disc(-1),disc(1))==(-179,-13*47)
    A=[int(all(disc(c)%p for p in (2,3,5,7,11))) for c in range(143)]
    B=[A[c]*int(disc(c)%13==0) for c in range(143)]
    assert sum(A)==117 and sum(B)==18
    a,b=2*A,2*B
    worst=max((F(143*sum(b[i:i+j])+(1000-j)*18,143*sum(a[i:i+j])+(1000-j)*117),i,j)
              for i in range(143) for j in range(143))
    assert worst[0]==F(18228,116766)
    return worst


if __name__=='__main__':
    print("Worst miss probability, start, length:",primes())
    print("Circuit sizes for k=1..5:",[cube(k) for k in range(1,6)])
    print("Exact values for the two-world cycle:",
          [finite_game(t,[[1,1],[1,0],[0,3]],[[1,1],[0,1],[1,0]])[0] for t in (2,3)])
    results=[]
    for t in [2]*50+[3]*6:
        def random_row():
            return [rng.randint(0,3),rng.randint(1,3)]
        A=[[1,1],random_row(),random_row()]
        B=[[1,1],random_row(),random_row()]
        results.append(finite_game(t,A,B))
    print("LP instances, verified paths, nontrivial values:",
          len(results),sum(n for v,n in results),sum(v>1 for v,n in results))
    for _ in range(500):
        early_finish()
    print("Verified 500 first-return tests by exact enumeration.")
