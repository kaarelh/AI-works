"""Verify the unit factor at three hidden layers. Requires python-flint 0.9."""
from flint import arb as R, ctx

ctx.prec = 150
pi = R.pi()
c = (2/pi).sqrt()
error = R(0, "1e-12")


def grid(res, symmetric):
    for i in range(0 if symmetric else -12*res, 12*res+1):
        x = R(i)/res
        p = (-x*x/2).exp() / (2*pi).sqrt() / res
        yield x, p*(2 if symmetric and i else 1)


inner = list(grid(24, False))
outer = list(grid(64, True))


def integrate(rule, fun):
    total = None
    for x, p in rule:
        vals = list(fun(x))
        if total is None:
            total = [R(0) for _ in vals]
        total = [s+p*v for s, v in zip(total, vals)]
    return [v+error for v in total]


def smooth(a, v, count=2):
    assert 0 < v < 4
    std = v.sqrt()

    def at(g):
        h = (a+std*g).tanh()
        m = 1-h*h
        if count == 2:
            return h, m
        if count == 3:
            return h, m, -2*h*m
        return (h, m, -2*h*m, (6*h*h-2)*m, (16-24*h*h)*h*m,
                m*m, (20*h*h-4)*m*m)

    return integrate(inner, at)


def show(name, a):
    print(name, a)
    return a


def old(q, total):
    assert 1 <= q < 1.5 and R('.09') < total-q < 2

    def at(g):
        h, d = smooth(q.sqrt()*g, total-q)
        return d, d*d, h*h

    mean, norm2, second = integrate(outer, at)
    return mean, norm2, 1+second, 2-mean


_, _, q2, total2 = old(R(1), R(2))
mean, norm2, q3, total3 = old(q2, total2)
_, norm3, _, _ = old(q3, total3)
tau = c/norm2.sqrt()
for name in ['q2', 'total2', 'mean', 'norm2', 'q3', 'total3', 'norm3', 'tau']:
    show(name, globals()[name])
assert tau < 1.5


def layer2(g):
    h, d = smooth(q2.sqrt()*g, total2-q2)
    f, m = smooth(g/q2.sqrt(), 2-1/q2+tau*tau*d*d)
    return m, tau*d*m, h*f


mu, beta, cov0 = integrate(outer, layer2)
r = show('r', 1-mu)
cov = show('cov', 1+cov0)
show('beta', beta)
assert 1/norm3.sqrt() < 2
scale = beta/norm3.sqrt()
assert 0 < scale < R('.6')
assert 0 < cov/q3.sqrt() < R('1.2')
residual = show('residual', 1+r-cov*cov/q3)
assert R('.4') < residual < 1


def layer3(g):
    _, d, dp = smooth(q3.sqrt()*g, total3-q3, 3)
    b = scale*d
    _, m, mp, mpp, mppp, mm, mmpp = smooth(cov*g/q3.sqrt(), residual+b*b, 7)
    return (d*(m+b*b*mpp)/norm3.sqrt(), mm+b*b*mmpp,
            b*mpp, scale*dp*(mp+b*b*mppp))


rho, s2, t, u = integrate(outer, layer3)
_, maxmask = smooth(R(0), total2-q2)
B = tau*maxmask
V2 = s2-rho*rho*B*B/(1+B*B)
amin = 5-2/q2
amax = amin+2*B*B
main = c*tau*rho*mean/(s2*amax*(1+2/(q2*amin))).sqrt()
first = c*abs(t)*r/V2.sqrt()
second = (abs(u)+abs(t))**2/((2*pi*R(1).exp()).sqrt()*V2)
for name in ['rho', 's2', 't', 'u', 'B', 'V2', 'main', 'first', 'second']:
    show(name, globals()[name])
assert 0 < rho and rho*rho < s2
lower = show('lower', main-first-second)
assert lower > R('.037')
print('The three-hidden-layer sign overlap at unit gain is strictly positive for positive label correlation.')
