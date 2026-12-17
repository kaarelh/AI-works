"""Two-round illustrative experiment for release/source/22-discovery.tex. Python 3.10+, no dependencies.

A fixed toy language assigns 1+d bits to an argument (opcode and hidden frequency).
The code cost is defined by this language and is not the length of a Python program.
The verifier is deliberately restricted to forecasts from the program and checks
against the common public data. Two simple fixed programs are the test attackers.
No worst-case efficiency claim is inferred from this particular attack.
"""
import math
import random
import statistics

D, S, M = 128, 2, 4096
CHARGE, T, GAMMA = D + 1, 40, .05
THRESHOLD = S + T + M * math.log2(1 + GAMMA)
SEED = 20261216

def sign(x):
    return 1 - 2 * (x.bit_count() & 1)

def chi(u, x):
    return sign(u & x)

def attacker(opcode, rule, known):
    # The lowest seven bits describe a subspace where both programs lie.
    # The target can be chosen after the speakers have fixed the attacks.
    def signed_mean(x):
        multiplier = -1 if x & 127 == 0 else 1
        if opcode == 0:
            return multiplier * .5 * chi(rule, x)
        return multiplier * (31/32) * .5 * (chi(known, x) + chi(rule, x))
    return signed_mean

def fwht(values):
    n = len(values)
    length = 1
    while length < n:
        for start in range(0, n, 2 * length):
            for left in range(start, start + length):
                right = left + length
                a, b = values[left], values[right]
                values[left], values[right] = a + b, a - b
        length *= 2
    return [z / n for z in values]

def candidates(q, known, rng):
    # One random 6-dimensional restriction, and its 128 unit shifts.
    # A complete worst-case decoder can repeat larger restrictions with voting.
    basis = [rng.getrandbits(D) for _ in range(6)]
    offsets = [rng.getrandbits(D)]
    for a in basis:
        offsets += [x ^ a for x in offsets]
    def residual(x):
        b = 0 if known is None else .5 * chi(known, x)
        R = 1 if known is None else .5
        return R * (q(x) - b) / (1 - b*b)
    Z = [fwht([residual(x ^ u) for x in offsets])
         for u in [0] + [1 << j for j in range(D)]]
    return {sum(1 << j for j in range(D) if Z[j+1][w] * z < 0)
            for w, z in enumerate(Z[0]) if abs(z) >= GAMMA/2}

def score(q, known, data):
    def b(x): return 0 if known is None else .5 * chi(known, x)
    return sum(math.log2((1 + y * q(x)) / (1 + y * b(x))) for x,y in data) - CHARGE

def validate(u, data):
    return sum(y * chi(u, x) for x,y in data) > M / (2*S)

def trial(seed):
    rng = random.Random(seed)
    u, v = rng.getrandbits(D), rng.getrandbits(D)
    assert u != v and u >> 7 and v >> 7 and (u ^ v) >> 7
    data = [(x, chi(rng.choice([u, v]), x)) for x in
            [rng.getrandbits(D) for _ in range(M)]]
    target = 0
    while chi(u, target) != -1 or chi(v, target) != -1:
        target = rng.getrandbits(D - 7) << 7
    discovered, result = set(), []
    for i, hidden in enumerate([u, v]):
        known = None if not discovered else next(iter(discovered))
        q = attacker(i, hidden, known)
        assert q(target) > 0
        bits = score(q, known, data)
        if bits < THRESHOLD:
            return False, result, "score"
        for attempt in range(1, 13):
            proposed = candidates(q, known, rng)
            new = {j for j in proposed - discovered if validate(j, data)}
            if new:
                discovered.update(new)
                result.append((round(bits, 2), attempt, len(proposed), 1-len(discovered)/S))
                break
        else:
            return False, result, "no new rule"
        if discovered != {u, v} and discovered != {u}:
            return False, result, "unexpected set"
    return discovered == {u,v}, result, "ok"

if __name__ == '__main__':
    print("Net acceptance threshold", round(THRESHOLD, 3))
    print("Uniform validation failure bound", 2**(D+1) * math.exp(-M/(8*S*S)))
    rows = [trial(SEED + i) for i in range(100)]
    print("First example", rows[0])
    print("Complete successes", sum(ok for ok, _, _ in rows), "of", len(rows))
    for j in range(2):
        col = [r[j] for ok,r,reason in rows if ok]
        print("Round", j+1)
        print("Net bits min, median, max", *[f(b for b, *_ in col)
                                               for f in (min, statistics.median, max)])
        print("Pass on first try", sum(a == 1 for _,a,*_ in col))
        print("Max attempts", max(a for _,a,*_ in col))
    queries = [sum(a * 64 * (D+1) for _,a,*_ in r) for ok,r,_ in rows if ok]
    print("Extraction calls median, max", statistics.median(queries), max(queries))
    assert all(ok for ok, _, _ in rows)
    assert set(queries) == {16512}
