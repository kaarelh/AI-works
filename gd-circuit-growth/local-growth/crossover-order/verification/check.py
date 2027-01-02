"""Finite checks of the crossover law at degree three, beta_1=1.
These quadratures and scalar differential equations do not verify training.
Run with standard Python 3, without external packages.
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
r = sqrt(bb)
pole = atanh(r)/r


def coefficient(n):
    # lambda=(1, .8, .5), H12=.5, H13=2.
    # sigma_j=lambda_j for degree three, S12=.4, S13=1.
    data = [(.8, .5), (.5, 2.)]

    def term(x, strength, h):
        score = strength*h
        z = r/tanh(r*(pole-score*x))
        return strength*h**3*(z**3 - aa - 3*bb*(z-1))

    def field(x):
        if x >= pole:
            return 0
        return 4/sum(term(x, *pair) for pair in data)

    life = simpson(field, 0, pole, n)
    return (.8**-2 - 1)/(2*life)


def axial_time(rho, initial, steps):
    # Two-rule check in the frame u2=(1,0), u1=(rho,sqrt(1-rho**2)).
    # At v=T1=1 subtract the fitted rule using just the first nonzero
    # terms of the fitted strength and direction expansions. This tests
    # the leading derivative, not the full stationary-fit solver.
    strength = .7
    a, b = rho, sqrt(1-rho*rho)
    shift = bb*strength*rho**2
    aa1, bb1 = a+shift*(1-a*a), b-shift*a*b
    norm = sqrt(aa1**2+bb1**2)
    aa1, bb1 = aa1/norm, bb1/norm
    fit = 1+aa*strength*rho**3

    def velocity(s, angle, fitted):
        t = a+b*angle
        U = strength + t**3
        G = strength + a*t*t
        transverse = b*t*t
        if fitted:
            tf = aa1+bb1*angle
            U -= fit*tf**3
            G -= fit*aa1*tf*tf
            transverse -= fit*bb1*tf*tf
        return transverse/G - angle, 4*exp(-4*s)/(U*G)

    def advance(s, angle, h, fitted):
        k1, l1 = velocity(s, angle, fitted)
        k2, l2 = velocity(s+h/2, angle+h*k1/2, fitted)
        k3, l3 = velocity(s+h/2, angle+h*k2/2, fitted)
        k4, l4 = velocity(s+h, angle+h*k3, fitted)
        return angle+h*(k1+2*k2+2*k3+k4)/6, h*(l1+2*l2+2*l3+l4)/6

    angle = initial
    s, v, h, fitted = 0., 0., 1/steps, False
    while s < 6:
        new, dv = advance(s,angle,h,fitted)
        if not fitted and v+dv>=1:
            lo, hi = 0., h
            for _ in range(45):
                t = (lo+hi)/2
                new, dv = advance(s,angle,t,False)
                if v+dv<1:
                    lo = t
                else:
                    hi = t
            s, angle, v, fitted = s+t, new, 1., True
        else:
            s, angle, v = s+h, new, v+dv
    assert fitted
    return v


def derivative(rho, steps):
    h = rho*1e-2
    return (axial_time(rho,h,steps)-axial_time(rho,-h,steps))/(2*h*rho**2)


print(f"First fit: a*={aa:.8f}, b*={bb:.8f}")
coeff = coefficient(8192)
assert abs(coeff-coefficient(4096)) < 1e-10
print(f"P(132)=1-exp(-C a^4), C={coeff:.8f}")
for level in (0, .5, 1, 2, 3):
    expected = 1-exp(-coeff*level**4)
    print(f"a={level}: P(132)={expected:.6f}")
t = .7**-2
pred = -4*t/.7*(1-(1-1/t)**1.25)
print(f"Scaled time derivative, predicted limit {pred:.6f}")
err = float("inf")
for rho in (.08, .04, .02, .01):
    obs = derivative(rho,1024)
    assert abs(obs-derivative(rho,512))<.0001
    assert abs(obs-pred)<err
    err = abs(obs-pred)
    print(f"rho={rho}: {obs:.6f}")
assert err < .1
