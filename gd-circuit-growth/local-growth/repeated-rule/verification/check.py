"""Finite degree-three illustrations. Run with standard Python 3.
These scalar and integral checks are not simulations of training.
"""
from math import atanh, exp, fsum, pi, sqrt, tanh


def simpson(f, a, b, n):
    assert n % 2 == 0
    h = (b - a) / n
    return h / 3 * fsum(
        (1 if i == 0 or i == n else 4 if i % 2 else 2) * f(a + i * h)
        for i in range(n + 1)
    )


def fit_constants(n):
    # Subtract the degree-one term in the two tangent directions.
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


aa, bb = fit_constants(8192)

# k=3, beta_1=beta_2=1. Strengths (2,0.1,1), H12=3, H13=-1.
# The leading coefficient does not use the magnitude or sign of H23.
assert abs(aa-3*bb) < 2*bb**1.5
r = sqrt(bb)
pole = atanh(r)/r
s2 = .3
pc = aa - 3*bb + 2*bb**1.5


def term(xi, score, weight):
    # weight=lambda_j/σ_j^k. At k=3 the positive and negative
    # scalar solutions both use the signed coth formula below.
    z = score*r/tanh(r*(pole-score*xi))
    return weight*(z**3-aa*score**3-3*bb*score**2*(z-score))


def u3(xi):
    return term(xi,-1.,1.)


def u23(xi):
    return term(xi,s2,100.)+u3(xi)


assert pc>0 and u3(0)<0 and u3(pole/s2)>0 and u23(0)>0
lo, hi = 0., pole/s2
for _ in range(60):
    mid = (lo+hi)/2
    if u3(mid)>0:
        hi = mid
    else:
        lo = mid
critical = (lo+hi)/2


def calculate(n):
    def two(x):
        return 0 if x>=pole/s2 else 4/u23(x)

    def three(x):
        return 0 if x<=-pole else 4/u3(x)

    fraction = simpson(two,0,critical,n)/simpson(two,0,pole/s2,n)
    b3 = simpson(three,0,-pole,n)
    constant = (2/9)*(1-fraction)*pc**4*b3**2
    return fraction,b3,constant


result = calculate(16384)
assert max(abs(x-y) for x,y in zip(result,calculate(8192))) < 1e-9
u_star, b3, constant = result
assert 0<u_star<1 and b3>0 and constant>0
print(f"Tangent projections a={aa:.9f}, b={bb:.9f}")
print(f"Old height coefficient P_c={pc:.9f}")
print(f"Critical scalar time={critical:.9f}, endpoint={pole/s2:.9f}")
print(f"Critical ratio u*={u_star:.9f}, B3={b3:.9f}")
print(f"Leading probability coefficient C={constant:.10g}")

# Independent check of integration over the limiting spacing density.
scale = pc**2*b3
integral = simpson(lambda v: .5*(1-u_star)*v*exp(-1.5*v), 0, 50, 65536)
assert abs(integral*scale**2/constant-1)<1e-10

# At both orientations, the signed transverse maximum is positive and
# its height decreases along the old span for this example interval.
def height(w,h23,zeta):
    hh = h23*w
    r0 = sqrt(bb*(1+hh**2))
    numerator = 2*r0**3 + zeta*(3*bb-aa)*(-1+hh**3)
    return numerator/(1+w**2)**1.5


for zeta in (-1,1):
    for h23 in (-.02,.02):
        for direction in (-1,1):
            last = height(0,h23,zeta)
            for i in range(1,10001):
                current = height(direction*i/100.,h23,zeta)
                assert 0<current<last
                last = current
print("Both transverse extrema and spacing integral passed finite checks.")
