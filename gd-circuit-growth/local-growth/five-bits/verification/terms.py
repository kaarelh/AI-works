"""Projected loss and gradient enclosures on four symmetric five-bit profiles."""
from math import comb, factorial, prod
from itertools import product
from heat import R, Series, need, heat, derivatives, symmetric

cases = {"tie": (4, 1), "P3": (3, 2), "P2": (2, 1, 2), "H": (2, 3)}


def sign(x):
    return int(x > 0) - int(x < 0)


def atoms(rule):
    """One representative per pair of opposite assignments, with multiplicity."""
    n = cases[rule]
    for x in product(*(range(-k,k+1,2) for k in n)):
        if next(u for u in x if u)<0:
            continue
        prob = R(prod(comb(k,(k+u)//2) for k,u in zip(n,x)))/16
        if rule == "tie":
            s,t=x
            target=3*sign(s)-s if s else t
            lin=s+3*t
        elif rule=="P3":
            s,t=x
            target=2*sign(2*s+t)-s
            lin=-s+3*t
        elif rule=="P2":
            s,b,t=x
            target=2*sign(3*s+2*b+t)-s-b
            lin=-2*b+2*t
        else:
            t,s=x
            target=sign(2*t+s)
            lin=4*t+2*s
        yield x,prob,R(8*target-lin)/8


def fields(rule, state, jac=False):
    """Return velocity; also its Jacobian on a box if requested."""
    n=cases[rule]
    r,a = state[-2:]
    w = r*r
    p=len(n)
    d=p+1
    cols=range(d)
    # rows of Y: label correlation, derivative mean, linear moments
    Y=[0]*(p+2)
    Y1=[[0]*d for _ in Y]
    if jac:
        Y2=[[[0]*d for i in cols] for _ in Y]
    small=jac and w > R("0.9")
    if small:
        anchor=heat(R(0), w, 11)
        rem=symmetric((R(factorial(13))/R("0.9")**13).sqrt())
    for x,prob,label in atoms(rule):
        z = sum(u*v for u,v in zip(state,x))
        h = heat(z, w, 5) if jac else derivatives(z, w)
        uheat=h
        if small:
            # Remove the lowest monomial using orthogonality to linear terms.
            uheat=list(h)
            for j in (1,2,3,4):
                v0=rem/factorial(13-j)
                for k0 in range(11, j+1,-2):
                    v0=anchor[k0]/factorial(k0-j)+v0*z*z
                uheat[j]=v0*z*z*(z if j%2==0 else 1)
        idx, coef = [1]*p+[2], [*x,r]
        factor=[label*prob,prob]+[prob*y for y in x]
        for l,b in enumerate(factor):
            k=int(l==1)
            f=h if l else uheat
            Y[l]+=h[k]*b
            for i in cols:
                u=idx[i]+k
                Y1[l][i]+=f[u]*coef[i]*b
                if jac:
                    for j in range(i+1):
                        q=(f if i==p or j==p else h)[u+idx[j]]*coef[i]*coef[j]+(f[u] if i==j==p else 0)
                        Y2[l][i][j]+=q*b
    T,m=Y[:2]
    T1,m1=Y1[:2]
    A=Y[2:]+[r*m]
    A1=Y1[2:]+[[r*m1[i]+(m if i==p else 0) for i in cols]]
    rates = (*n,1)
    D=1-m-sum(z*z/t for z,t in zip(A,rates))
    D1=[-m1[i]-2*sum(z*v[i]/t for z,v,t in zip(A,A1,rates)) for i in cols]
    vel = [a*(T1[i]-a*D1[i]/2)/rates[i] for i in cols]+[T-a*D]
    if not jac:
        return vel
    T2,m2=Y2[:2]
    J = [[None]*(d+1) for _ in range(d+1)]
    for i in cols:
        for j in range(i+1):
            b2 = r*m2[i][j]+(m1[i] if j == p else 0)+(m1[j] if i == p else 0)
            A2=[v[i][j] for v in Y2[2:]]+[b2]
            D2 = -m2[i][j]-2*sum((z*c+v[i]*v[j])/t for z,v,c,t in zip(A,A1,A2,rates))
            v=a*(T2[i][j]-a*D2/2)
            J[i][j]=v/rates[i]
            J[j][i]=v/rates[j]
        J[d][i] = T1[i]-a*D1[i]
        J[i][d] = J[d][i]/rates[i]
    J[d][d] = -D
    return vel,J
