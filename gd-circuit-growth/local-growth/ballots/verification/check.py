"""Gate inequalities and exact checks on a complete bipartite graph."""
from itertools import product, combinations
from math import prod
from random import Random
from flint import arb, ctx

ctx.prec = 128
x = (2/arb(3).sqrt()-1).sqrt()
b = 2*x**3*(1+x*x)**2/((1+3*x*x)*(1+10*x*x+5*x**4))
V1 = V2 = C2 = C4 = arb(0)
def rule(s):
    return (1 if s>0 else -1)*(-1 if abs(s)==5 else 1)
def E3(z):
    return sum(prod(w) for w in combinations(z, 3))
for z in product([-1, 1], repeat=5):
    s = sum(z)
    score = 4*rule(s)-s
    assert score == -E3(z)+prod(z)
    r = ((1+x)/(1-x))**s
    y = (r-1)/(r+1)
    deriv = 1-y*y
    # The residual after subtracting b times the score is linear.
    assert abs(y - b*score - s*(x-3*b)) < 1e-28
    V1 += deriv/32
    V2 += deriv**2/32
    C2 += -2*y*deriv*z[0]/32
    C4 += prod(z[:4])*deriv/32
assert V2-V1*V1 > arb(8)/100
assert 3*b*abs(C2) < arb(3)/100
assert C4 > arb(5)/100
print("32 gate values and all three derivative bounds checked.")
rng = Random(12409)
def trial(z):
    rows = [z[5*i:5*i+5] for i in range(5)]
    cols = list(zip(*rows))
    c = sum(map(E3,rows))-sum(map(E3,cols))
    n = sum(x*x for x in z)
    D = sum(z[i]**2*z[j]**2 for i,j in combinations(range(25),2)
            if i//5!=j//5 and i%5!=j%5)
    assert 5*sum(x**4 for x in z)+4*D >= n*n
    assert 5*c*c <= 4*n**3-D*n
    if all(abs(x)==1 for x in z):
        r = sum(rule(sum(x)) for x in rows) - sum(rule(sum(x)) for x in cols)
        assert 4*r == -c+sum(map(prod,rows))-sum(map(prod,cols))
    return 5*c*c == 4*n**3
assert trial([1]*5+[0]*20)
for _ in range(500):
    trial([rng.choice([-1, 1]) for _ in range(25)])
    trial([rng.randint(-3, 3) for _ in range(25)])
print("Cubic equality on a star and inequality on 1000 test arrays checked.")
