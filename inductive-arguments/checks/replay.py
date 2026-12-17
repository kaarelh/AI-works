"""Reference arithmetic for chapters A, F, and G. Python 3.10+. No dependencies.

The caller supplies a finite, fixed predictor library and a fixed benchmark.
Functions below return exact decision probabilities. None draw decision coins.
A length value must be the cost in a single prefix code chosen before the data.
The callable examples are built in. This module doesn't isolate outside code.
"""
from fractions import Fraction as F
from typing import NamedTuple


class Decision(NamedTuple):
    gain: F
    evidence_one: F
    evidence_zero: F
    probability_one: F | None


def finalize(one, zero, length, k):
    if not (isinstance(length, int) and isinstance(k, int) and length >= 0 and k >= 0):
        raise ValueError("This implementation uses nonnegative integer lengths and margins.")
    gain = one * zero
    p = one / (one + zero) if gain >= 2**(2*length + 2*k) else None
    return Decision(gain, one, zero, p)


def likelihood(p, y):
    if y not in (0, 1) or not 0 <= p <= 1:
        raise ValueError("Invalid bit or probability")
    return F(p) if y == 1 else F(1) - F(p)


def sign_replay(outcomes, benchmark, predictor, length, k):
    """Both callbacks receive the tuple of preceding outcomes, with no present bit."""
    one = zero = F(1)
    history = ()
    for y in outcomes:
        p, q = F(benchmark(history)), F(predictor(history))
        if not 0 < p < 1:
            raise ValueError("The benchmark needs full support.")
        r = likelihood(q, y)/likelihood(p, y)
        if q >= p:
            one *= r
        else:
            zero *= r
        history += (y,)
    return finalize(one, zero, length, k)


def parity(a, x):
    return (a & x).bit_count() & 1


def parity_replay(observations, target, predictor, length, k):
    """Binary vectors are nonnegative integer bit masks. Predictor returns Pr(Y=1)."""
    if target <= 0:
        raise ValueError("Zero target is known to have clean label zero.")
    one = zero = F(1)
    history = ()
    for x, y in observations:
        a = likelihood(predictor(history, x), y)
        c = likelihood(predictor(history, x ^ target), y)
        zero *= a + c
        one *= 2*a/(a+c) if a+c else 0
        history += ((x,y),)
    return finalize(one, zero, length, k)


def isotonic_factors(scores):
    """Chapter F. Ascending ranks, under + the real rank tends to be high."""
    raw = tuple(map(F, scores))
    total = sum(raw)
    if total <= 0 or min(raw) < 0:
        raise ValueError("Need a nonzero vector of nonnegative scores")
    g = [len(raw)*s/total for s in raw]
    stack = []
    for v in g:
        stack.append((v,1))
        while len(stack) > 1:
            l, k = stack[-2]
            r, m = stack[-1]
            if l*m <= r*k:
                break
            stack[-2:] = [(l+r,k+m)]
    b = [s/k for s,k in stack for _ in range(k)]
    a = [v/u if u else F(0) for v, u in zip(g,b)]
    return g, a, b


def orientation_given_pair(px, py_given_x, s):
    """Chapter C. Return Pr(fixed-left), or None on inadequate gain."""
    px, py_given_x = F(px), F(py_given_x)
    if not (0 <= px <= 1 and 0 <= py_given_x <= 1 and s >= 1):
        raise ValueError("Invalid prediction or support parameter")
    if px * py_given_x * s**2 < 1:
        return None
    return px / (px + py_given_x)


def example():
    # Exactly one publicly designated predictor. It may have the wrong conclusion.
    selected = frozenset(range(1, 46, 3))
    data = tuple(int(i in selected or i % 5 == 0) for i in range(46))

    def predictor(h):
        if len(h) not in selected:
            return F(1, 2)
        past = [h[j] for j in sorted(selected) if j < len(h)]
        return past[0] if past else F(1,2)

    forecast = sign_replay(data, lambda h: F(1,2), predictor, length=0, k=7)
    assert forecast.gain == 2**14
    print("Copied bits on public positions", forecast)

    # A stored parity works everywhere except on the disputed input.
    secret, v = 13, 6
    points = (2,7,3,1,4,9,0,14,11,8,12,15,5,10,13,2)
    labels = tuple((x, parity(secret,x)) for x in points)

    def patched(h,x):
        return parity(secret,x) ^ int(x == v)

    # The predeclared library contains the 16 indexed patched predictors.
    result = parity_replay(labels, v, patched, length=4, k=4)
    print("Patched predictor", patched((), v), "true answer", parity(secret,v))
    print("Replay", result)
    assert result.probability_one > F(1,2)
    assert result.gain == 2**16


if __name__ == '__main__':
    example()
