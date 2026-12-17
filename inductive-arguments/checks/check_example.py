"""Check the calculations and finite instances in example.tex.

Use Python 3.10+ with its standard library. Public guarantees concern
arbitrary laws and follow from the proofs. Exhaustive tests below are
additional checks of the finite combinatorics and gate recursions.
"""
from collections import Counter
from fractions import Fraction as F
from functools import lru_cache
from itertools import combinations, permutations, product
from math import comb, exp, factorial, log

ONE = F(1)


def make_gate(m, r, delta, kappa=1):
    """Issue probability for the stable or fixed-predictor rule."""
    @lru_cache(None)
    def gate(s, t):
        if t == 0:
            return F(0)
        if s == 0 or t == 1:
            return delta
        odds = F(s, m-s+1)/kappa
        return min(ONE, delta + odds*(delta + gate(s-1, t-1)/r))
    return gate


def check_scalar():
    for m in [1, 2, 5, 10, 18, 30]:
        for r, kappa in [(F(17, 3), ONE), (F(6), F(5, 4))]:
            d_min = 1 / ((1+r)*(1+1/(kappa*r))**m-r)
            at = make_gate(m, r, d_min, kappa)
            below = make_gate(m, r, d_min/2, kappa)
            assert at(m, m+1) == 1
            assert below(m, m+1) == F(1, 2)
            if kappa == 1 and m in [5, 18]:
                print(f"Fixed pattern, {m} hits, smallest slack {float(d_min):.9f}")
    gate = make_gate(52, F(6), F(1, 2000))
    g = [gate(52-e, 5-e) for e in range(5)]
    print("Polynomial example", [float(a) for a in g])
    print("One exceptional value, issued error rate", float(1/(1+52*g[1])))
    assert g[0] == 1



def masked_gate(N, M, r, delta):
    """Optimal common gate for the two hypothetical error counts."""
    @lru_cache(None)
    def gate(a, b):
        assert 0 < a+b and a <= N and b <= M
        rhs = F(0)
        if a < N:
            rhs += (N-a)*(delta + gate(a+1, b)/r)
        if b < M:
            rhs += 3*(M-b)*(delta + gate(a, b+1)/r)
        return min(ONE, delta + rhs/(3*a+b))
    return gate


def check_masked():
    r, delta = F(6), F(1, 1000)
    for N, M in list(product(range(10), repeat=2)) + [(38, 13)]:
        gate = masked_gate(N, M, r, delta)
        for a, b in product(range(N+1), range(M+1)):
            bad = (3*a+b)*gate(a, b) if a+b else F(0)
            good = F(0)
            if a < N:
                good += (N-a)*gate(a+1, b)
            if b < M:
                good += 3*(M-b)*gate(a, b+1)
            total_weight = 3*a+b+(N-a)+3*(M-b)
            assert bad - good/r <= total_weight*delta
            if a+b and gate(a, b) < 1:
                assert bad - good/r == total_weight*delta
    assert gate(1, 0) == gate(0, 1) == 1
    print("Masked gate, one visible error",
          [float(gate(a, 2-a)) for a in [2, 1, 0]])
    visible_only = make_gate(50, r, delta, F(3))
    print("Worst-ratio perfect-fit gate", float(visible_only(50, 51)))
    one_bad_A = 3/(3+37*gate(2, 0)+39*gate(1, 1))
    one_bad_B = 1/(1+38*gate(1, 1)+36*gate(0, 2))
    print("Issued error rates if exactly one mistake", float(one_bad_A), float(one_bad_B))
    assert max(one_bad_A, one_bad_B) < F(122, 1000)



def check_disclosure():
    # Uniform hidden index, finite alphabet, actual hints drawn by the
    # disclosure-optimal randomized response channel (page 8).
    for K, n, kappa in [(2, 5, 3), (3, 3, 2), (4, 2, 5)]:
        p = F(kappa, kappa+K-1)
        q = F(1, kappa+K-1)
        worst_ratio = F(0)
        for y in product(range(K), repeat=n):
            hits = Counter()
            for u in product(range(K), repeat=n):
                factors = [p if v == w else q for v, w in zip(y, u)]
                all_product = F(1, K)
                for factor in factors:
                    all_product *= factor
                lik = [all_product/factor for factor in factors]
                worst_ratio = max(worst_ratio, max(lik)/min(lik))
                for i, prob in enumerate(lik):
                    s = sum(v == w for j, (v, w) in enumerate(zip(y, u)) if i != j)
                    hits[s] += prob/n
            for s in range(n):
                assert hits[s] == comb(n-1, s)*p**s*(1-p)**(n-1-s)
        assert worst_ratio == kappa
    print("Disclosure-optimal noise checked on alphabets 2, 3, 4")


def check_selection():
    # All binary labels and two-member libraries on five tasks. Bias the
    # first predictor by one half. Worst-case relative weights can favor
    # each positive summand by kappa, since the sum must be nonpositive.
    n = 5
    kappa, r, delta = F(3, 2), F(2), F(1, 5)
    gate = make_gate(n-1, r, delta, kappa)
    rows = list(product([0, 1], repeat=n))
    checked = 0
    for f1, f2 in combinations(rows, 2):
        for truth in rows:
            a, b = (sum(x == y for x, y in zip(f, truth)) for f in (f1, f2))
            total = 0
            for i, y in enumerate(truth):
                u = a - (f1[i] == y)
                v = b - (f2[i] == y)
                # Twice the difference in the biased number of hits.
                gap2 = 2*(u-v)+1
                t = max(1, (abs(gap2)+3)//4)
                s, prediction = (u, f1[i]) if gap2 > 0 else (v, f2[i])
                term = gate(s, t)*(1 if prediction != y else -1/r)-delta
                total += term*(kappa if term > 0 else 1)
            assert total <= 0
            checked += 1
    print("Biased selectors and truth tables checked", checked)


def matchings(n, h):
    for rows in combinations(range(n), h):
        for cols in permutations(range(n), h):
            yield tuple(zip(rows, cols))


def swap(n, M, e):
    # Exterior rows and columns of this matching already link to hubs.
    # Recover a correct state by deleting e. Its remaining matching
    # determines all hub links uniquely.
    assert e in M and all(0 <= u < n for pair in M for u in pair)
    return tuple(f for f in M if f != e)


def allocation_gate(m, h, d, kappa, r, delta):
    g = [delta]
    for s in range(1, h*m+1):
        L = F(h*s, d*d*(h*(m+1)-s))/kappa
        g.append(min(ONE, delta + L*(delta+g[-1]/r)))
    return g


def check_switches():
    for n in range(1, 6):
        for d in range(1, n+1):
            k = n-d+1
            inv = Counter(swap(n, M, e) for M in matchings(n, k) for e in M)
            assert set(inv) == set(matchings(n, k-1))
            assert set(inv.values()) == {d*d}
    print("Inverse counts checked through n = 5")

    for n, d, h, m in [(2, 1, 2, 2), (3, 2, 2, 1), (3, 2, 1, 1)]:
        kappa, r, delta = F(5, 4), F(2), F(1, 10)
        g = allocation_gate(m, h, d, kappa, r, delta)
        slots = [(i, j, a) for i, j, a in product(range(n), range(n), range(m))]
        k = n-d+1
        hmatch = list(matchings(n, h))
        bad = list(matchings(n, k))
        inv_shares = Counter()
        for record in product([0, 1], repeat=len(slots)):
            counts = Counter(slot[:2] for slot, bit in zip(slots, record) if bit)
            score = min(sum(counts[e] for e in H) for H in hmatch)
            for M in bad:
                # A set of h usable edges depending on both state and history.
                useful = sorted(M, key=lambda e: counts[e])[:h]
                total = delta
                for pos, (i, j, a) in enumerate(slots):
                    e = (i, j)
                    if not record[pos] or e not in useful:
                        continue
                    new = record[:pos]+(0,)+record[pos+1:]
                    score2 = min(sum(counts[f] - (e == f) for f in H) for H in hmatch)
                    assert score-1 <= score2 <= score
                    share = F(1, d*d*(m+1-counts[e]))
                    inv_shares[swap(n, M, e), new] += share
                    total += share/kappa*(delta+g[score2]/r)
                assert total >= g[score]
        assert max(inv_shares.values()) <= ONE
        print(f"Joint exchanges checked for n={n}, d={d}, h={h}, m={m}")


def kl(q, p):
    return q*log(q/p)+(1-q)*log((1-q)/(1-p))


def check_allocation():
    n, h, m, d = 18, 14, 16, 2
    kappa = F(5, 4)
    g = allocation_gate(m, h, d, kappa, F(13, 2), F(1, 1000))
    s = 15*(h-2)
    assert g.index(1) == s
    print("Matching threshold", s, "number of matchings", comb(n, h)**2*factorial(h))
    q = (s-5)/(m*h)
    lo, hi = 0, q
    for _ in range(90):
        p = (lo+hi)/2
        if m*h*kl(q, p) > log(100):
            lo = p
        else:
            hi = p
    r_lower = h*lo/(float(kappa)*d*d*(1-lo))
    print("Confidence bounds", lo, r_lower, r_lower/(1+r_lower))
    assert 0.862 < r_lower/(1+r_lower) < 0.86201

    n = 400
    hall = sum(comb(n, a)*comb(n, a-1)*0.9**(a*(n+1-a)) for a in range(1, n+1))
    spurious = exp(-800*kl(0.5, 99/499))
    print("Matching failure bound", hall, "spurious significance", spurious)
    assert hall < 4e-16 and hall+n*n*1e-12 < 2e-7 and spurious < 3e-79


if __name__ == "__main__":
    check_scalar()
    check_selection()
    check_masked()
    check_disclosure()
    check_switches()
    check_allocation()

