"""Independent checks on Wick contractions and constants in the vote kernel."""
from itertools import product
from math import exp, pi, sqrt, prod
import numpy as np
from scipy.integrate import quad

# Polynomials in the three independent standard-normal coordinates of one triple.
def average(*polynomials):
    total = 0
    for terms in product(*polynomials):
        coeff = prod(t[0] for t in terms)
        exps = [sum(t[1].count(i) for t in terms) for i in range(3)]
        if not any(e % 2 for e in exps):
            total += coeff * prod(prod(range(1,e,2)) for e in exps)
    return total


for x in product((-1,1), repeat=3):
    for z in product((-2,1,3), repeat=3):
        mates = [tuple(j for j in range(3) if j != i) for i in range(3)]
        pair = lambda a,i: prod(a[j] for j in mates[i])
        S = [(x[i], mates[i]) for i in range(3)]
        T = [(pair(x,i), (i,)) for i in range(3)]
        U = [(1, (0,1,2))]
        V = [(pair(z,i), (i,)) for i in range(3)]
        W = [(x[i], (i,)) for i in range(3)]
        Sz = sum(x[i]*pair(z,i) for i in range(3))
        assert average(S,S) == 3
        assert average(S,S,S) == 6*prod(x)
        assert average(U,T,S) == 3*prod(x)
        assert average(V,T,S) == 2*Sz
        assert average(U,U,S) == 0
        assert average(V,U,S) == Sz
        assert average(V,W) == Sz
print("All one-block Gaussian moment identities passed for 216 choices.")

# The projection lower bound and within-block orthogonality via quadrature.
from numpy.polynomial.hermite_e import hermegauss
nodes, weights = hermegauss(5)
values = np.array(list(product(nodes, repeat=6))).T
weights = np.prod(np.array(list(product(weights/sqrt(2*pi), repeat=6))), axis=1)
b = 2/(3*pi)
z1,z2,z3 = values[3:]
for scale in (0., .7, -2.):
    H = sqrt(b)*values[:3] + scale*np.array([z2*z3,z1*z3,z1*z2])
    for B in (0., -0.7, 1.4):
        q = -0.38
        score = q*np.roll(H,1,axis=0)*np.roll(H,2,axis=0) + B*H
        cov = (score*weights) @ score.T
        assert np.max(abs(cov-cov[0,0]*np.eye(3))) < 1e-10
        assert cov[0,0]+1e-10 >= q*q*(b*b+2*scale**4)
print("Noise variance and orthogonality checks passed.")

def normal_mean(fn):
    return quad(lambda t: fn(t)*exp(-t*t/2)/sqrt(2*pi),
                -12,12,epsabs=1e-13,epsrel=1e-13)[0]


def mask(z):
    return 1-np.tanh(z)**2


def derivative_means(variance, derivative):
    return [normal_mean(lambda t: poly(t)*derivative(t*sqrt(variance)))/variance**j
            for j,poly in enumerate((lambda t: 1, lambda t: t*t-1,
                                     lambda t: t**4-6*t**2+3))]


m0,q0,_ = derivative_means(1,mask)
c = m0*m0
v1 = 1-m0
m1,q1,j1 = derivative_means(v1,mask)
h = m1*m1*c
v2 = 1-m1
for name, derivative in [("tanh",mask),("arctan",lambda u: 2/pi/(1+u*u))]:
    m2,q2,_ = derivative_means(v2, derivative)
    lam, beta = c*m2*q1, h*m1*q2
    kappa = 2/pi
    a = kappa/27*normal_mean(lambda n: ((lam*n)**2/((lam*n)**2+beta**2))**3)
    C = 2*sqrt(kappa)*beta*normal_mean(lambda n: 1/sqrt(3*((lam*n)**2+beta**2)))
    def avg_der(fn, order):
        return normal_mean(lambda n: (n if order == 1 else n**3-3*n)
                           * fn(sqrt(3)*n))/sqrt(3)**order
    J0 = lambda s: 1/sqrt((lam*s)**2+3*beta**2)
    HH = lambda s: s*J0(s)**3
    v_star = m1*m1*m2*m2*q0*q0/c
    D = sqrt(kappa)*(2*lam*avg_der(lambda s: s*J0(s),3)
                     -6*lam**3*avg_der(HH,1)
                     -c*lam*(lam*c*m2*j1+(q1/m1)*v_star)*avg_der(HH,3))
    assert lam < 0 and beta < 0 and a > 0 and C < 0
    print(f"{name:6}   a={a:.9f}   b={b:.9f}   C_*={C:.9f}   D_*={D:.9f}")
