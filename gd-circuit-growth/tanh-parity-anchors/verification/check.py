"""Small exact finite checks of the paper's identities, using only Python."""
from fractions import Fraction as Q
from itertools import product
from math import prod, comb


def dot(x, y):
    return sum(i * j for i, j in zip(x, y, strict=True))


bits = (-1, 1)
k, p, m = 5, 10, 2
n = p * m
base = (1,) * (k * m) + (1, -1) * ((p - k) * m // 2)
anchors = {s: base + (s,) * (2 * n) + (1, -1) * n + (s,) for s in bits}
assert dot(*anchors.values()) == n - 1
for x in product(bits, repeat=p):
    z = tuple(a for a in x for _ in range(m)) + (1,) * (4 * n + 1)
    for s in bits:
        assert dot(z, anchors[s]) == m * sum(x[:k]) + s * (2 * n + 1)
print("Encoded geometry on 1024 inputs passed.")

for r in (1, 2):
    p = k * r
    a2 = 2 // r
    for x in product(bits, repeat=p):
        for j in range(1, k + 1):
            threshold = -k + 2*j - 1
            ratio = Q(-threshold, p * a2)
            assert abs(ratio) <= Q(1, 2)
            v = Q(19, 100)
            u = v * (1 + ratio) / (1 - ratio)
            assert Q(3, 100) < u < Q(95, 100)
            signal = sum(
                weight * (Q(sum(x[:k]) + s * sum(x[k:]), p) + t*a2)
                for s in (bits if r == 2 else (1,))
                for t, weight in ((-1, v), (1, u))) / (2*r)
            assert signal == (v+u)*(sum(x[:k])-threshold)/(2*p)
        parity = [(-1)**(k-j) for j in range(k+1)]
        hj = [1 if sum(x[:k]) > -k+2*j-1 else -1 for j in range(1, k+1)]
        assert sum((parity[j]-parity[j-1])*hj[j-1]//2
                   for j in range(1, k+1)) == prod(x[:k])
print("Two- and four-anchor thresholds and telescoping passed.")

for m in range(1, 7):
    W = 2**m
    for degree in range(m):
        assert sum((-1)**i.bit_count() * i**degree for i in range(W)) == 0
    n = 3*W - 1
    for a in range(m+1):
        q = {i: comb(n, i) for i in range(n+1)}
        signed = sum(abs(sum((-1)**i.bit_count()*q.get(j*W+i-a, 0)
                             for i in range(W))) for j in range(4))
        for _ in range(m):
            q = {i: q.get(i,0)-q.get(i+1,0) for i in range(-m,n+1)}
        assert signed <= 2**(m*(m-1)//2)*sum(abs(x) for x in q.values())
print("Thue–Morse moments and binomial differences passed.")

for p in (5, 10):
    theta = Q(1, 2*p)
    walk = [Q(1)] + [Q(0)] * (2**p-1)
    for _ in range(20):
        walk = [(1-p*theta)*v+theta*sum(walk[b ^ (1 << j)] for j in range(p))
                for b,v in enumerate(walk)]
        assert sum(walk) == 1
        assert all(0 <= v <= Q(1, 2**b.bit_count()) for b,v in enumerate(walk))
print("Random-walk coefficient bounds passed.")
