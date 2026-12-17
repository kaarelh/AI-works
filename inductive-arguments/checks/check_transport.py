"""Finite exact checks for Debating posterior odds by compressing the transcript.

Run with Python 3.10+ and no third-party packages. The checks are examples,
not substitutes for the proofs. All tests use fractions, except display.
"""
from fractions import Fraction as F
from itertools import combinations, product
from functools import lru_cache
from math import prod
from random import Random


def allocate(weights, M):
    """Deterministically partition [0,M) as on p.4 of the note."""
    N = len(weights)
    W = sum(weights)
    cells = []
    destinations = []
    left = 0
    for destination, w in enumerate(weights):
        size = min(M - left, (M + N) * w // W)
        cells.append((left, size))
        destinations.extend([destination] * size)
        left += size
    assert left == len(destinations) == M
    return cells, destinations


def dyadic_code(lo, hi):
    """Shortest dyadic interval contained in a half-open arithmetic cell."""
    assert F(0) <= lo < hi <= F(1)
    scale = 1
    while True:
        left = -(-lo * scale // 1)
        if left + 1 <= hi * scale:
            n = scale.bit_length() - 1
            assert scale * (hi - lo) <= 4
            return format(left, f"0{n}b") if n else ""
        scale *= 2


class Direction:
    def __init__(self, sources, targets, M):
        self.S = tuple(sources)
        self.T = tuple(targets)
        self.M = M
        self.cells, self.out = allocate(self.T, M)

    @lru_cache(maxsize=None)
    def alphabet(self, y):
        """Reverse distribution for a single destination, including order."""
        start, count = self.cells[y]
        offset = F(0)
        result = {}
        for x, weight in enumerate(self.S):
            q = F(weight, sum(self.S) * count)
            for u in range(start, start + count):
                result[x, u] = (offset, q)
                offset += q
        assert offset == 1
        return result

    @lru_cache(maxsize=None)
    def check_message(self, steps):
        """Check arithmetic coding, decoding and the score floor.

        Use the one public inverse method, so its description costs zero.
        Steps are (predecessor, challenge, destination).
        """
        lo, size = F(0), F(1)
        weight_ratio = F(1)
        for x, u, y in reversed(steps):
            a, q = self.alphabet(y)[x, u]
            lo += size * a
            size *= q
            weight_ratio *= F(self.T[y], self.S[x])
        code = dyadic_code(lo, lo + size)
        # Receive only the next destination, consuming a single bit as needed.
        offset, width = F(0), F(1)
        pos, bits = 0, 0
        for x, u, y in reversed(steps):
            while True:
                for key, (a, q) in self.alphabet(y).items():
                    left = offset + width * a
                    right = left + width * q
                    if (1 << pos) * left <= bits and bits + 1 <= (1 << pos) * right:
                        assert key == (x, u)
                        offset, width = left, right - left
                        break
                else:
                    bits = 2 * bits + int(code[pos])
                    pos += 1
                    continue
                break
        assert pos == len(code)
        score_exp = self.M ** len(steps) * weight_ratio / (1 << pos)
        rate_exp = F(sum(self.T), sum(self.S)) * F(self.M, self.M + len(self.T))
        assert score_exp >= rate_exp ** len(steps) / 4
        return score_exp


def check_transcript():
    X, Y = (1, 2), (1, 2, 3)
    M, rounds = 16, 2
    A, C = Direction(X, Y, M), Direction(Y, X, M)
    total = F()
    n = 0
    for U in product(range(M), repeat=2 * rounds):
        x = 0
        a, c = [], []
        for i in range(rounds):
            u, v = U[2 * i:2 * i + 2]
            y = A.out[u]
            a.append((x, u, y))
            x = C.out[v]
            c.append((y, v, x))
        total += A.check_message(tuple(a)) * C.check_message(tuple(c))
        n += 1
    mean = total / n
    assert mean <= F(sum(X), X[0])
    print(f"{n} transcripts, E[2^(S_A+S_C)]={mean} <= {sum(X)/X[0]}")


def solve(eqs):
    """Gauss-Jordan for a list of (row, rhs), or None if singular."""
    a = [list(map(F, row)) + [F(b)] for row, b in eqs]
    for i in range(len(a)):
        j = next((j for j in range(i, len(a)) if a[j][i]), None)
        if j is None:
            return None
        a[i], a[j] = a[j], a[i]
        c = a[i][i]
        a[i] = [v/c for v in a[i]]
        for j in range(len(a)):
            if j != i and a[j][i]:
                c = a[j][i]
                a[j] = [z - c * v for z, v in zip(a[j], a[i])]
    return [r[-1] for r in a]


def check_robust(n=100):
    rng = Random(818)
    I = range(4)
    for _ in range(n):
        w = [F(rng.randrange(1, 20)) for i in I]
        K = [[F(i == j) for j in I] for i in I]
        inequalities = [[F(i == j) for i in I] for j in I]
        for i, j in product(I, repeat=2):
            if i != j and rng.randrange(2):
                k = w[j] * F(rng.randrange(1, 5), 4) / w[i]
                K[i][j] = k
                inequalities.append([F(v == j) - k * (v == i) for v in I])
        # Enumerate all vertices after normalizing the mass of X={0,1} to 1.
        vals = []
        for active in combinations(inequalities, 3):
            x = solve([([1, 1, 0, 0], 1)] + [(row, 0) for row in active])
            if x and all(sum(a * b for a, b in zip(row, x)) >= 0
                         for row in inequalities):
                vals.append(x[2] + x[3])
        lp = min(vals)
        # Closure followed by a one-variable convex piecewise-linear minimum.
        for h, i, j in product(I, repeat=3):
            K[i][j] = max(K[i][j], K[i][h] * K[h][j])
        pts = {F(0), F(1)}
        for j in (2, 3):
            if K[0][j] + K[1][j]:
                pts.add(K[1][j] / (K[0][j] + K[1][j]))
        upper = min(sum(max(p * K[0][j], (1-p) * K[1][j])
                        for j in (2, 3)) for p in pts)
        assert lp == upper, (lp, upper)
    print(f"{n} four-state comparison graphs, LP equals transport formula")



def check_parity():
    """Several disjoint, redundant witnesses in a small noisy linear model."""
    rows = (1, 2, 4, 5, 6, 3)
    d, v = 3, 3
    beta = F(2, 3), F(4, 5), F(1, 2), F(3, 4), F(1, 2), F(2, 5)
    blocks = ((0, 1), (3, 4), (5,))
    assert all(sum(1 for j in b if (rows[j] >> i) & 1) % 2 == (v >> i) & 1
               for b in blocks for i in range(d))
    b_masks = [sum(1 << j for j in b) for b in blocks]
    b_probs = [prod(beta[j] for j in b) for b in blocks]
    p = 1 - prod(1 - q for q in b_probs)
    r = (1 + p) / (1 - p)

    def bit(row, s):
        return (row & s).bit_count() % 2

    choices = range(1 << len(rows))
    mu = {R: prod(b if (R >> j) & 1 else 1-b for j, b in enumerate(beta))
          for R in choices}
    wt = {R: mu[R] * 2**R.bit_count() for R in choices}
    sols = {R: [s for s in range(1 << d) if not any(
                ((R >> j) & 1) and bit(row, s) for j, row in enumerate(rows))]
            for R in choices}
    bad = {R: [s for s in sols[R] if bit(v, s)] for R in choices}
    W_bad = sum(wt[R] * len(bad[R]) for R in choices)
    W_total = sum(wt[R] * len(sols[R]) for R in choices)
    odds = (W_total - W_bad) / W_bad
    assert odds >= r

    checks = 0
    incoming = {}
    for R in choices:
        for s in bad[R]:
            assert all(R & mask != mask for mask in b_masks)
            assert len(sols[R]) == 2 * len(bad[R])
            # Inverse through a canonical pairing.
            y = s ^ bad[R][0]
            assert bit(v, y) == 0 and y in sols[R]
            incoming[R, y] = incoming.get((R, y), 0) + 1
            forward = 1/r
            checks += 1
            # Fill exactly the chosen successful blocks.
            for flags in product((0, 1), repeat=len(blocks)):
                if not any(flags):
                    continue
                T = R
                D = F(1, p)
                B = F(1)
                for flag, b, mask, q in zip(flags, blocks, b_masks, b_probs):
                    if flag:
                        T |= mask
                        D *= q
                        B *= prod(beta[j] if (R >> j) & 1 else 1-beta[j]
                                  for j in b) / (1-q)
                    else:
                        D *= 1-q
                assert mu[R] * D / (1-p) == mu[T] * B / p
                assert not bad[T]
                edge_P = (1-1/r) * D / len(sols[T])
                edge_Q = B / len(bad[R])
                assert r * wt[R] * edge_P <= wt[T] * edge_Q
                for y in sols[T]:
                    incoming[T, y] = incoming.get((T, y), 0) + edge_Q
                    forward += edge_P
                    checks += 1
            assert forward == 1
    assert max(incoming.values()) == 1
    print(f"{checks} noisy linear transport edges, exact odds {odds} >= {r}")


if __name__ == "__main__":
    check_transcript()
    check_robust()
    check_parity()

