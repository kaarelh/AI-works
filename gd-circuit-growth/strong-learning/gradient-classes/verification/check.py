"""Finite checks for the directional class and sphere arguments; standard library only."""
from fractions import Fraction as F
from itertools import product
from math import factorial


def signs(n):
    return product((-1, 1), repeat=n)


def sign(x):
    return int(x > 0) - int(x < 0)


def isolation():
    # Isolate (G0+G1)(G2-G3) among other quadratic forms.
    # Signs assigned to the first and second factor are varied on very
    # different scales so that the form missing a factor keeps its sign.
    values = []
    for a, b in signs(2):
        x, y, z, w = F(1), F(-1) + F(a, 1000), F(1), F(1)-F(b, 10)
        polys = [(x+y)*(z-w), (x+y)*(z+w), (x-y)*(z-w),
                 (x-y)*(z+w), (x+y)*(z+w) + (x-y)*(z-w)]
        assert all(polys)
        values.append([F(a*b*sign(q), 4) for q in polys])
    assert [sum(col) for col in zip(*values)] == [1, 0, 0, 0, 0]
    print("Alternating four-point average isolates a quadratic with two shared factors.")


def harmonic():
    # On the two-sphere integrate the zonal harmonic P_l(t) against the
    # hemisphere sign and compare to the Gaussian formula in the proof.
    P0, P1 = [F(1)], [F(0), F(1)]
    for degree in range(1, 22):
        if degree % 2:
            h = (degree-1)//2
            # For k=3, alpha_{2h+1}=(-1)^h (2h)! / [2^{2h+1} h! (h+1)!].
            pred = F((-1)**h * factorial(2*h), 2**(2*h+1)*factorial(h)*factorial(h+1))
            assert sum(c/(i+1) for i, c in enumerate(P1)) == pred
        # Legendre recurrence.
        p2 = [F(0)] * (degree+2)
        for i, c in enumerate(P1):
            p2[i+1] += c * F(2*degree+1, degree+1)
        for i, c in enumerate(P0):
            p2[i] -= c * F(degree, degree+1)
        P0, P1 = P1, p2
    print("Hemisphere eigenvalues match exact Legendre integration through odd degree 21.")


def decision_list():
    for n in range(1, 8):
        coeff = [F(1, 2**i) for i in range(1, n+1) for _ in range(2)] + [F(1, 2**n)]
        offsets = [int(v * 2**n) for v in coeff]
        counts = [0] * (2*n+1)
        levels = set()
        for x in signs(2*n+1):
            y = next((x[i] for i in range(0, 2*n, 2) if x[i] == x[i+1]), x[-1])
            w = sum(a*b for a, b in zip(offsets, x))
            assert y == sign(w)
            levels.add(w)
            counts = [c + a*y for a, c in zip(x, counts)]
        assert [F(c, 2**(2*n+1)) for c in counts] == coeff
        assert len(levels) >= 2**n
    print("First-agreeing-pair correlation and score signs agree through 7 pairs.")


def selector():
    for n in range(2, 6):
        pi = [F(1, 2**i) for i in range(1, n)] + [F(1, 2**(n-1))]
        counts = [0] * (3*n-2)
        total = F(0)
        for z in signs(3*n-2):
            x, controls = z[:n], z[n:]
            chosen = next((i for i in range(n-1) if controls[2*i] == controls[2*i+1]), n-1)
            y = x[chosen]
            for i, bit in enumerate(z):
                counts[i] += y*bit
            total += (y - sum(a*b for a, b in zip(pi, x)))**2
        assert [F(c, 2**(3*n-2)) for c in counts] == pi + [0]*(2*n-2)
        assert total / 2**(3*n-2) == 1 - sum(p*p for p in pi)
    print("Selector correlation and conditional squared-error formulas agree through 5 data bits.")


def ties():
    # Verify all Fourier coefficients below degree five by direct averaging.
    from itertools import combinations
    from math import prod

    def edge(i, j):
        return (j - i) % 5 in (1, 2)

    triples = [t for t in combinations(range(5), 3)
               if all(sum(edge(i, j) for j in t) == 1 for i in t)]
    assert len(triples) == 5
    for i in range(5):
        assert [t for t in triples if i in t and (i+1) % 5 in t] == [
            tuple(sorted([i, (i+1) % 5, (i+3) % 5]))]
    counts = {s: 0 for r in range(5) for s in combinations(range(10), r)}
    expected = {s: 0 for s in counts}
    ties = 0
    for x in signs(10):
        u = [(a-b)//2 for a, b in zip(x[::2], x[1::2])]
        mask = {i for i in range(5) if u[i]}
        source = [i for i in mask if all(j == i or edge(i, j) for j in mask)]
        if not mask:
            y = prod(x[::2])
            ties += 1
        elif source:
            assert len(source) == 1
            y = (-1)**(len(mask)-1) * u[source[0]]
        else:
            t = next(t for t in triples if set(t) <= mask)
            y = prod(u[i] for i in t)
        for s in counts:
            counts[s] += y * prod(x[i] for i in s)
    for mask0 in signs(5):
        mask = {i for i in range(5) if mask0[i] == 1}
        if not mask or any(all(j == i or edge(i, j) for j in mask) for i in mask):
            continue
        t = next(t for t in triples if set(t) <= mask)
        for choices in product((0, 1), repeat=3):
            s = tuple(2*i + b for i, b in zip(t, choices))
            expected[s] += (2**10 // (4*8)) * (-1)**sum(choices)
    assert counts == expected and ties == 2**10 // 32
    print("Tournament rule has 1/32 ties and the stated Fourier coefficients below degree 5.")


if __name__ == "__main__":
    isolation()
    harmonic()
    decision_list()
    selector()
    ties()
