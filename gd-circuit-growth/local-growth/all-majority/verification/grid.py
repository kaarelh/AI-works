"""Enclose derivatives of two Gaussian convolutions at dyadic centers.

Write F_i(z,w)=E(1-tanh(z+sqrt(w) G))**i for i=1,2.
Return rows of derivative pairs through a specified order using
the inverse Fourier integral and periodization.
"""
from math import factorial, comb
from functools import lru_cache
from flint import acb as C, arb as R, ctx


def require(cond, msg):
    if not cond:
        raise ArithmeticError(msg)


# Uniform bound |(d/dz)^k F_i| <= C_{i,k} F_i, via polynomials
# P_{i,k}(t) = (1-t)^(-i) (d/dz)^k (1-tanh z)^i at t=tanh z.
@lru_cache(None)
def polynomial(i, k):
    if k == 0:
        return (1,)
    p = polynomial(i, k-1)
    q = [0] * (k + 1)
    for j, coeff in enumerate(p):
        q[j] -= i * coeff
        q[j+1] -= (i+j) * coeff
        if j:
            q[j-1] += j * coeff
    return tuple(q)


@lru_cache(None)
def derivative_bound(i, k):
    # Markov's polynomial inequality on [-1,1]. The grid spacing
    # is 1/k^2, so its maximum bounds the true maximum up to factor 2.
    if not k:
        return 1
    c = polynomial(i, k)
    h = k*k
    coeff = [v*h**(k-j) for j,v in enumerate(c)]
    def point(t):
        x = 0
        for v in reversed(coeff):
            x = t*x+v
        return abs(x)
    return (2*max(point(j) for j in range(-h,h+1))+h**k-1)//h**k


def tail_constant():
    # Bound on the error relative to 2^i exp(-2iz + 2i^2 w) if z >= 6w+15.
    for i in [1,2]:
        for k in range(6):
            p = polynomial(i,k)
            slope = sum(j * abs(v) for j,v in enumerate(p))
            require((2*slope + i*(2*i)**k)*R(-30).exp()<R('1e-6'),
                    'asymptotic derivative estimate')


@lru_cache(maxsize=4)
def base(period, n, prec):
    require(ctx.prec == prec, "base precision")
    step=2*R.pi()/period
    t=[step*i for i in range(1,n//2)]
    return t, [step/(R.pi()*x/2).sinh() for x in t]


def centers(w0, stop, order, dz):
    # z grid 0,dz,2dz,...,stop*dz. All floating arguments are small
    # exact dyadics. Choose Fourier sizes from analytic error estimates.
    lim=stop*dz
    require(lim<=6*w0+17 and w0>=0 and w0<=22, 'grid range')
    prec=256+32*int(w0+1)
    ctx.prec=prec
    w=R(w0)
    period=128
    # This is only a target for table precision. Both errors are included.
    goal=R(-4*lim+8*w-35).exp()
    while True:
        alias=R(2000)*factorial(order)*(1+lim)*(2*w-2*(period-lim)).exp()
        if lim<period/2 and alias<goal:
            break
        period*=2
    n=int(period/dz)
    require(n*dz==period, 'DFT spacing')
    while True:
        cutoff=R.pi()*(n-2)/period
        if (cutoff>=1 and (1.5+w*cutoff-order/cutoff)>1):
            bound=3*(cutoff**order)*(-R('1.5')*cutoff-w*cutoff**2/2).exp()
            if bound<goal:
                break
        n*=2
    freq,amp=base(period,n,prec)
    # Omit the rest of the positive frequencies when already negligible.
    h=n//2-1
    while h>=64:
        t=freq[h//2-1]
        if not (t>1 and R('1.5')+w*t-order/t>1):
            break
        hbound=3*(t**order)*(-R('1.5')*t-w*t*t/2).exp()
        if not hbound<goal:
            break
        bound=hbound
        h//=2
    amp=[v*(-w*t*t/2).exp() for t,v in zip(freq[:h],amp)]
    err=R(0,bound+alias)
    stride=int(dz*n/period)
    rows=[[] for _ in range(stop+1)]
    for j in range(order+1):
        out=C.dft([0]+amp+[0]*(n-1-h))
        for i,row in enumerate(rows):
            z=out[i*stride]
            v=(-z.imag,z.real,z.imag,-z.real)[j%4]
            if j==0:
                v+=2*R(i)*dz/period
            if j==1:
                v+=R(2)/period
            row.append(v+err)
        amp=[v*t for t,v in zip(freq,amp)]
    # Return F_i derivatives with outward rounding into compact balls.

    for row in rows:
        ctx.prec=prec
        a=[1-row[0]]+[-v+0 for v in row[1:]]
        b=[2*u+v for u,v in zip(a,a[1:])]
        ctx.prec=96
        yield [v+0 for v in a[:-1]], [v+0 for v in b]
