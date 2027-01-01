"""Certified tanh Gaussian moments and their univariate Taylor coefficients."""
from math import factorial
from functools import lru_cache
from flint import arb as R, acb as C, arb_series as Series, ctx

ctx.prec = 104
ORDER = 5
ctx.cap = ORDER + 1


def need(condition, description):
    if not condition:
        raise ArithmeticError(description)


def symmetric(x):
    return R(0, abs(x).upper())


PERIOD = 80
N = 2560
J = 19
delta = 2*R.pi()/PERIOD
frequencies = [delta*k for k in range(1, N//2)]
need(frequencies[-1] > 100, "frequency cutoff")
base = [delta/(R.pi()*t/2).sinh() for t in frequencies]
remainder = [symmetric(5*100**k*R(-150).exp()
                      + 10**5*factorial(k)*R(-112).exp()) for k in range(J+1)]
bound = [4*factorial(k)/(R("1.5")**(k+1)) for k in range(J+3)]


@lru_cache(None)
def row(i):
    need(0 <= i <= 134, "variance grid")
    c = -R(i)/256
    amp = [b*(c*t*t).exp() for b, t in zip(base, frequencies)]
    result = []
    for j in range(J+1):
        out = C.dft([0]+amp+[0]*(N//2))
        y = []
        for k in range(18*32+1):
            u = out[k]
            v = (-u.imag, u.real, u.imag, -u.real)[j % 4]
            if j == 0:
                v += 2*R(k)/(32*PERIOD)
            elif j == 1:
                v += R(2)/PERIOD
            y.append(v + remainder[j])
        result.append(y)
        amp = [a*t for a, t in zip(amp, frequencies)]
    return result


def heat(z, w, k):
    """Return intervals for M_0(z,w),...,M_k(z,w)."""
    need(w.upper() >= 0 and k <= J, "heat domain")
    flip = float(z.mid()) < 0
    if flip:
        z = -z
    iz, iw = round(32*float(z.mid())), round(128*float(w.mid()))
    need(0 <= iz <= 18*32, "space grid")
    data = row(iw)
    du = (w-R(iw)/128)/2
    dz = z-R(iz)/32
    # Shift first in w/2, then in z. Each stage ends with a
    # Lagrange remainder using the first unused derivative.
    a = [None]*(J+1)
    for j in (J-1, J):
        i = j
        while i >= 0:
            v = symmetric(bound[j+2])
            for r in range(j, i-1, -2):
                v = data[r][iz]+du*v/((r-i)//2+1)
            a[i] = v.intersection(symmetric(bound[i]))
            i -= 2
    out = []
    for j in range(k+1):
        v = symmetric(bound[J+1])
        for r in range(J, j-1, -1):
            v = a[r]+dz*v/(r-j+1)
        out.append((-v if flip and j % 2 == 0 else v).intersection(symmetric(bound[j])))
    return out


def derivatives(z, w):
    """Compose M_0 through M_3 with two input series through ORDER."""
    a = [[v] for v in heat(z[0], w[0], 3+2*ORDER)]
    # dM_j = M_{j+1} dz + M_{j+2} dw/2.
    du = [i*w[i]/2 for i in range(ORDER+1)]
    dz = [i*z[i] for i in range(ORDER+1)]
    for i in range(1, ORDER+1):
        for j in range(4+2*(ORDER-i)):
            a[j].append(sum((dz[h]*a[j+1][i-h] + du[h]*a[j+2][i-h]
                             for h in range(1, i+1)), R(0))/i)
    return [Series(v) for v in a[:4]]
