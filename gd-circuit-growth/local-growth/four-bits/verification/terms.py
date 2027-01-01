"""Projected loss and gradient enclosures on the four-cube."""
from math import comb, factorial
from heat import R, Series, need, heat, derivatives, symmetric

# n, p, c, b as in the text, the two coefficients scaled by 4.
cases = {"equal": (2, 2, 1, 1), "pair": (2, 2, 2, 0),
         "one": (1, 3, 3, 1), "three": (3, 1, 2, 0)}


def atoms(rule):
    n, p, c, b = cases[rule]
    for x in range(-n, n+1, 2):
        for y in range(-p, p+1, 2):
            if x > 0 or (x == 0 and y > 0):
                continue
            prob = R(comb(n, (x+n)//2)*comb(p, (y+p)//2))/16
            if x or y:
                prob *= 2
            label = -R((-1)**((x+y+4)//2)*(c*x+b*y))/4
            yield x, y, prob, label


def fields(rule, state, jac=False):
    """Return velocity; also its Jacobian on a box if requested."""
    n, p = cases[rule][:2]
    s, t, r, a = state
    w = r*r
    T = m = u = v = 0
    cols = range(3)
    T1, m1, u1, v1 = ([0]*3 for _ in range(4))
    if jac:
        T2, m2, u2, v2 = ([[0]*3 for _ in cols] for _ in range(4))
    small=jac and w > R("0.9")
    if small:
        anchor=heat(R(0), w, 11)
        rem=symmetric((R(factorial(13))/R("0.9")**13).sqrt())
    for x, y, prob, label in atoms(rule):
        z = x*s+y*t
        h = heat(z, w, 5) if jac else derivatives(z, w)
        uheat=h
        if small:
            # Since the target is orthogonal to the linear terms, remove
            # the first Taylor monomial from each function tested below.
            uheat=list(h)
            for j in (1,2,3,4):
                v0=rem/factorial(13-j)
                for k0 in range(11, j+1,-2):
                    v0=anchor[k0]/factorial(k0-j)+v0*z*z
                uheat[j]=v0*z*z*(z if j%2==0 else 1)
        T += h[0]*(prob*label)
        u += h[0]*(prob*x)
        v += h[0]*(prob*y)
        m += h[1]*prob
        idx, coef = (1, 1, 2), (x, y, r)
        for i in cols:
            l = h[idx[i]]*coef[i]*prob
            T1[i] += uheat[idx[i]]*coef[i]*(prob*label)
            u1[i] += l*x
            v1[i] += l*y
            m1[i] += h[idx[i]+1]*coef[i]*prob
            if jac:
                for j in cols:
                    k, c = idx[i]+idx[j], coef[i]*coef[j]
                    l = h[k]*c
                    z2 = h[k+1]*c
                    if i == j == 2:
                        l += h[2]
                        z2 += h[3]
                    if i == 2 or j == 2:
                        corrected = uheat[k]*c+(uheat[2] if i == j else 0)
                    else:
                        corrected = l
                    T2[i][j] += corrected*(prob*label)
                    u2[i][j] += l*(prob*x)
                    v2[i][j] += l*(prob*y)
                    m2[i][j] += z2*prob
    b = r*m
    b1 = [r*m1[i]+(m if i == 2 else 0) for i in cols]
    D = 1-m-u*u/n-v*v/p-b*b
    D1 = [-m1[i]-2*(u*u1[i]/n+v*v1[i]/p+b*b1[i]) for i in cols]
    rates = (n, p, 1)
    vel = [a*(T1[i]-a*D1[i]/2)/rates[i] for i in cols]+[T-a*D]
    if not jac:
        return vel
    J = [[None]*4 for _ in range(4)]
    for i in cols:
        for j in cols:
            b2 = r*m2[i][j]+(m1[i] if j == 2 else 0)+(m1[j] if i == 2 else 0)
            D2 = -m2[i][j]-2*((u*u2[i][j]+u1[i]*u1[j])/n
                               +(v*v2[i][j]+v1[i]*v1[j])/p
                               +b*b2+b1[i]*b1[j])
            J[i][j] = a*(T2[i][j]-a*D2/2)/rates[i]
        J[3][i] = T1[i]-a*D1[i]
        J[i][3] = J[3][i]/rates[i]
    J[3][3] = -D
    return vel, J
