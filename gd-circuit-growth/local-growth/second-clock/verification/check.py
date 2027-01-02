"""Checks for the second-discovery formula. No training simulation."""
from fractions import Fraction as F
from math import exp, log, prod

for k in (3, 5, 7, 9, 13):
    nu = 2*k-2
    top = F(1,2)+F(k,nu)
    assert top == 1+F(1,nu) < 1+F(2,nu)
    for g in (F(i,10) for i in range(1,10*k+1)):
        lin = F(1,2)+g/nu
        assert 1+min(g, 2)/nu > lin
        for w in (F(i,10) for i in range(1,21)):
            if 1+w/nu <= lin:
                assert g-w >= k-1
    print("degree", k, "largest linear exponent", top)

# Conditional on the first Poisson time s, later points of each
# type have rates p_j, independently. P[min_j c_j log(S_j/s)>x|s]
# is exp(-s sum p_j (exp(x/c_j)-1)). Integrate over s~Exp(1).
p = [0.2, 0.5, 0.3]
c = [0.3, 1.0, 4.0]
for x in (0., .1, 1., 2.):
    v = 1/sum(a*exp(x/b) for a,b in zip(p,c))
    assert abs(v-1/(1+sum(a*(exp(x/b)-1) for a,b in zip(p,c)))) < 1e-14
    assert v <= exp(-x/max(c))+1e-14
    assert v >= exp(-x/min(c))-1e-14
    print("illustrative minimum tail at", x, "=", round(v, 8))
