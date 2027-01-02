"""Examples for distances, the subset estimate and the recovery order."""
from fractions import Fraction as F

for k in (3, 5, 7, 9, 11):
    mu = F(k-1) + F(1, 100)
    assert 2*mu < 2*k
    for p in (2, 2*mu, 2*k, 2*k+1):
        drift = mu/p - F(1, 2)
        dense = mu/p - mu/(2*k)
        assert (drift <= 0 and dense >= 0) == (2*mu <= p <= 2*k)
    for j in range(1, k):
        for r in [mu * i/20 for i in range(1, 21)]:
            assert -r*j/(2*k) + (r+j-k)/2 == (r-k)*(k-j)/(2*k) < 0
    print("degree", k, "lower cutoff", float(2*mu), "upper cutoff", 2*k)
for delta in [F(1, 10), F(1, 50), F(1, 500)]:
    strengths = [1, delta, F(1, 2)]
    loadings = [1, 1/delta, 1]
    assert strengths[0] > max(strengths[1:])
    assert delta * loadings[1] > strengths[2] * loadings[2]
    print("cubic second strength", delta, "limiting gain fraction", 4*delta**2)
