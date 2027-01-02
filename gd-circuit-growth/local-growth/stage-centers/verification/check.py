"""Exact modular rank certificate for stable two-neuron fits on signs."""
from itertools import product
from math import prod


def determinant(A, p):
    """Row reduction in F_p."""
    n = len(A)
    assert all(len(row) == n for row in A)
    A = [[x % p for x in row] for row in A]
    value = 1
    for j in range(n):
        r = next((i for i in range(j,n) if A[i][j]),None)
        if r is None:
            return 0
        if r != j:
            A[r], A[j] = A[j], A[r]
            value = -value
        value = value * A[j][j] % p
        inverse = pow(A[j][j], -1, p)
        for i in range(j+1, n):
            scalar = A[i][j] * inverse % p
            A[i] = [(a - scalar*b) % p for a,b in zip(A[i], A[j])]
    return value


def gram(rows, p):
    return [[sum(x*y for x,y in zip(a,b)) % p
             for b in zip(*rows)] for a in zip(*rows)]


def phi(x, n, p):
    t = prod(pow(a, 2*b, p) for a, b in zip(n, x)) % p
    return (t-1)*pow(t+1, -1, p) % p


def certificate(p, n):
    internal = []
    external = []
    for x in product((-1, 1), repeat=len(n)):
        z = [phi(x, n, p), phi(x[:-1]+(-x[-1],), n, p)]
        u = [(1-t*t) % p for t in z]
        internal.append(list(x)+z+[xj*g for g in u for xj in x])
        external.append([1]+u)
    return tuple(determinant(gram(rows, p), p) for rows in (internal,external))


if __name__ == '__main__':
    p = 1009
    n = (2,3,4,5,6,7)
    inside,outside = certificate(p,n)
    print('Prime:',p)
    print('Exponential weights:',n)
    print('Internal Gram determinant:',inside)
    print('External Gram determinant:',outside)
    assert inside and outside
