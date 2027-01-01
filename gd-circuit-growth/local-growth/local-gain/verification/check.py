"""Finite checks of the kernel, polynomial and cancellation identities."""
from fractions import Fraction as Q
from itertools import product, combinations
from collections import defaultdict
from math import prod, factorial


def verify_walk(d, k):
    assert d >= k
    law = {0: Q(1)}
    for t in range(2*k + 4):
        for level in range(k, d+1):
            fourier = sum(
                Q((-1)**(x & ((1 << level)-1)).bit_count(), 1 << d)
                * Q(d - 2*x.bit_count(), d)**t
                for x in range(1 << d)
            )
            assert fourier == law.get((1 << level)-1, 0)
            if t < k:
                assert fourier == 0
            if t == k and level == k:
                assert fourier == Q(factorial(k), d**k)
        new = defaultdict(Q)
        for mask, prob in law.items():
            for j in range(d):
                new[mask ^ (1 << j)] += prob / d
        law = new
    print("Cube kernel and walk agree:", d, k)


def verify_power(d, k):
    v = list(range(1, d+1))
    char = lambda x, S: prod(x[j] for j in S)
    level = list(combinations(range(d), k))
    tests = [(S, 1 + i % 5) for i, S in enumerate(level)]
    if k + 2 <= d:
        tests.append((tuple(range(k+2)), 3))
    answer = Q(0)
    for x in product([-1, 1], repeat=d):
        A = sum(a * char(x, S) for S, a in tests)
        answer += Q(A * sum(i*j for i, j in zip(x, v))**k, 2**d)
    assert answer == factorial(k)*sum(a * char(v, S) for S, a in tests if len(S)==k)
    print("Power correlation agrees:", d, k)


def verify_stencil(k):
    nodes = [Q(2*i-k, k) for i in range(k+1)]
    for order in range(1, k+1):
        weights = []
        for i, x in enumerate(nodes):
            p = [Q(1)]
            for j, y in enumerate(nodes):
                if i == j:
                    continue
                nxt = [Q(0)] * (len(p)+1)
                for l, a in enumerate(p):
                    nxt[l] -= a*y/(x-y)
                    nxt[l+1] += a/(x-y)
                p = nxt
            weights.append(p[order])
        for j in range(k+1):
            assert sum(a*x**j for a, x in zip(weights, nodes)) == int(j == order)
        assert sum(a for a in weights if a > 0) == -sum(a for a in weights if a < 0) > 0
    print("Signed interpolation agrees for all orders from 1 through", k)


if __name__ == "__main__":
    for k in (3, 5, 7):
        verify_walk(k+1, k)
        verify_power(k+2, k)
        verify_stencil(k)
