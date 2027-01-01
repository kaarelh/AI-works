"""Compute the limiting best cubic-sign error and witness moment."""
from math import acos, sqrt, pi, exp
from scipy.integrate import quad
from scipy.special import ndtr

a = 289*sqrt(10/1117171)
b = 531/sqrt(1117171)
def density(x):
    return exp(-x*x/2)/sqrt(2*pi)
def disagree(x):
    return 2*density(x)*ndtr(-a*x/b)
p = quad(disagree, 0, 12, epsabs=1e-13)[0]
m = quad(lambda x: x*disagree(x), 0, 12, epsabs=1e-13)[0]
c = a*sqrt(2/pi)/m
w = quad(lambda x: x*(2*density(x)-(2+c)*disagree(x)), 0, 12)[0]
assert abs(w) < 1e-10 and abs(p-acos(a)/pi) < 1e-10
print(f"error {p:.10f}, witness coefficient {c:.10f}, |moment| < 1e-10")
