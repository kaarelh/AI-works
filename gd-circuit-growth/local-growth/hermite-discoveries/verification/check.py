"""Check radial Hermite shifts and the example's two intensity factors."""
from fractions import Fraction as F
from math import exp, factorial, sqrt


def radial_time(k, L, intervals=1024):
    # y' = (He_k(R y)/R^k) d_y(He_k(R y)/R^k) / (k nu)
    # Integrate y from 1 to infinity by u=1/y, then Simpson quadrature.
    nu = 2*k-2
    coeff = []
    for j in range(k//2+1):
        a = factorial(k) / (factorial(j)*factorial(k-2*j)*(-4*L)**j)
        coeff.append((j, a))

    def integrand(u):
        value = sum(a*u**(2*j) for j, a in coeff)
        derivative = sum((k-2*j)*a*u**(2*j) for j, a in coeff)
        return k*nu*u**(nu-1)/(value*derivative)

    vals = [integrand(i/intervals) for i in range(intervals+1)]
    weights = [1]+[4 if i%2 else 2 for i in range(1,intervals)]+[1]
    return sum(a*b for a,b in zip(weights, vals))/(3*intervals)


for k in (3, 5, 7, 9):
    nu = 2*k-2
    shift = F((k-1)**2 * k*(k-1), 2*k*k)
    poly_correction = F(-k*(k-1), 4)
    drift = -nu * poly_correction / k
    assert shift == drift * F(nu, nu+2)
    L = 100000
    estimate = (radial_time(k, L)-1)*L
    assert abs(estimate/float(shift)-1) < 0.0005
    print(f"k={k} pure Gaussian shift {shift}, radial check {estimate:.6f}")

curvature = lambda a: F(2*4*3*a, 4+2*a)
sign_det = curvature(2)**2 * curvature(1)
gaussian_det = curvature(1)**3
assert sign_det == 144 and gaussian_det == 64
ratio = 4*sqrt(float(gaussian_det/sign_det))
prob = exp(-2/3)/(ratio+exp(-2/3))
print(f"Sign to Gaussian weight ratio before tilt {ratio:.6f}")
print(f"Gaussian probability before {1/(1+ratio):.6f}, after {prob:.6f}")
