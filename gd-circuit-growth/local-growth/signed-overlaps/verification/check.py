"""Numerical illustrations for the signed order law at k=3, beta_1=1.
No external packages. Quadrature and finite checks do not prove limits.
"""
from math import atanh, exp, fsum, gamma, lgamma, pi, sqrt, tanh

def simpson(f, a, b, n):
    assert n % 2 == 0
    h = (b - a) / n
    return h / 3 * fsum(
        (1 if i == 0 or i == n else 4 if i % 2 else 2) * f(a + i * h)
        for i in range(n + 1)
    )


def fit_constants(n):
    # Orthogonal projections of the readout and length derivatives for beta=1.
    # Parseval computes the tail from degree three by subtracting degree one.
    def avg(f):
        def integrand(x):
            t = tanh(x)
            return f(x, t, 1-t*t) * exp(-x*x/2) * sqrt(2/pi)
        return simpson(integrand, 0, 11, n)

    a1 = avg(lambda x,t,d: x*t)
    a3 = avg(lambda x,t,d: t*x*(x*x-3)/sqrt(6))
    b1 = avg(lambda x,t,d: x*x*d)
    b3 = avg(lambda x,t,d: x*x*d*(x*x-3)/sqrt(6))
    v = avg(lambda x,t,d: t*t) - a1*a1
    w = avg(lambda x,t,d: t*x*d) - a1*b1
    u = avg(lambda x,t,d: x*x*d*d) - b1*b1
    aa = (a3*a3*u - 2*a3*b3*w + b3*b3*v)/(v*u-w*w)
    bb = 3*a3*a3/(avg(lambda x,t,d:d*d)-a1*a1)
    assert 0 < aa < 1 and 0 < bb < 1
    return aa, bb


a, b = fit_constants(8192)
r = sqrt(b)
pole = atanh(r)/r


def contribution(x, score, weight):
    # weight = lambda_j * H_1j^k. The signed scalar solution has
    # (X_j(x)+score)/score = sqrt(b)*coth(sqrt(b)*(pole-score*x)).
    u = r/tanh(r*(pole - score*x))
    return weight * (u**3 - a - 3*b*(u-1))


def root(f, lo, hi):
    for _ in range(46):
        mid = (lo+hi)/2
        if f(mid) < 0:
            lo = mid
        else:
            hi = mid
    return (lo+hi)/2


def negative(x):
    return contribution(x, -1, -1)


def exponent(s, n, K=2):
    # S2=s, lambda_2 H12^3=K; S3=-1 and lambda_3=1.
    x2 = pole/s
    x0 = root(negative, 0, 1e3)
    assert abs(negative(x0)) < 1e-9

    def Ap(x):
        if x >= x2:
            return 0.0
        return 1/(contribution(x, s, K) + negative(x))

    def Jp(x):
        if x <= -pole:
            return 0.0
        return -1/negative(x)

    def A(x):
        return simpson(Ap, 0, x, n)

    def J(x):
        return simpson(Jp, -pole, x, n)

    def numerator(x):
        return Jp(x)*A(x) - Ap(x)*J(x)

    best = root(numerator, 0, min(x0,x2))
    assert numerator(best*0.99)<0
    assert numerator(best+0.01*(min(x0,x2)-best))>0
    ri = A(x2)/A(best)-1
    assert ri>0
    return 1/ri


def pmf(n, chi):
    return chi*(n+1)*exp(lgamma(2+chi) + lgamma(n+1) - lgamma(n+3+chi))


def nb_check():
    for chi in (0.5,1,3):
        values = [pmf(n, chi) for n in range(1000)]
        n = len(values)
        # P(Z>=n | w) = (1-w)^n (1+n*w), integrated over Beta(chi,1).
        tail = chi*exp(lgamma(chi)+lgamma(n+1)-lgamma(n+chi+1))
        tail *= 1+n*chi/(n+chi+1)
        assert abs(fsum(values)+tail-1) < 1e-9
        assert abs(tail*n**chi/gamma(2+chi)-1) < 0.02


def tuning_check():
    # Leave only rules with scores 1 and -(3/2)^(1/3). The negative
    # contribution still dominates at the second pole if S2 is large.
    s2 = 200
    for v in (1.0, 1.5):
        s4 = -v**(1/3)
        P = lambda x: contribution(x,1,1)+contribution(x,s4,-v)
        assert contribution(0,s2,s2**3)+P(0)>0
        if v == 1:
            assert abs(P(0))<1e-12 and P(pole/s2)>0
        else:
            assert P(pole/s2)<0
    print("Four-rule sign tests passed at S2=%g." % s2)


if __name__ == "__main__":
    print("a=%.8f, b=%.8f, asymptotic field for the negative rule=%.8f" %
          (a,b,a-3*b+2*b**1.5))
    tuning_check()
    nb_check()
    print("Mixed count identities passed for chi=0.5,1,3.")
    for score in (0.1,0.5,1,2,10):
        lo = exponent(score,1024)
        hi = exponent(score,4096)
        assert abs(lo/hi-1)<2e-6
        print("S2=%4.1f: preferred ratio D/D2=%.6g, rank exponent chi=%.6g" %
              (score, 1+1/hi,hi))
