"""Exact finite gate identities and an illustration of the sign separation."""

from fractions import Fraction as F
from itertools import combinations, product
from math import asin, pi, prod, sqrt


def hypercube(p):
    return product((-1, 1), repeat=p)


def walsh_character(x, indices):
    return prod(x[i] for i in indices)


def activation(x, ratios):
    # ratios[i] is exp(2*w[i]).
    exponential = prod(r**s for r, s in zip(ratios, x))
    return (exponential - 1) / (exponential + 1)


def coefficient(values, indices):
    return sum(y * walsh_character(x, indices)
               for x, y in values.items()) / len(values)


def projected_gate(ratios):
    p = len(ratios)
    values = {x: activation(x, ratios) for x in hypercube(p)}
    low = [coefficient(values, (i,)) for i in range(p)]
    projected = {x: y - sum(s*t for s, t in zip(x, low))
                 for x, y in values.items()}
    assert all(projected[tuple(-s for s in x)] == -v
               for x, v in projected.items())
    assert all(coefficient(projected, (i,)) == 0 for i in range(p))
    spectrum = {}
    for k in range(3, p + 1, 2):
        spectrum[k] = sum(coefficient(projected, subset)**2
                          for subset in combinations(range(p), k))
    assert sum(spectrum.values()) == sum(v*v for v in projected.values()) / (2**p)
    return projected, spectrum


def check():
    base = [F(4)] * 5
    g, levels = projected_gate(base)
    assert coefficient(g, (0, 1, 2)) == -F(27 * 289, 106600)
    assert coefficient(g, range(5)) == F(27 * 531, 106600)
    print("Five inputs, lower-degree threshold error",
          f"{asin(sqrt(float(levels[5] / sum(levels.values()))))/pi:.9f}")

    values = {x: activation(x, base) for x in hypercube(5)}
    mixed = coefficient({x: -2*t*(1-t*t) for x, t in values.items()},
                        range(5))
    assert mixed == -F(1049956053372, 2365928703125)
    print("Mixed seven-input coefficient at zero extra weights", mixed)

    print("Integer M | exact top coefficient / ((exp(2w6)-1)(exp(2w7)-1)/4)"
          " | limiting threshold error below degree seven")
    for m in (64, 256, 1024, 4096):
        ratios = [F(4 if i <= 5 else 1) + F(i, m) for i in range(1, 8)]
        gate, levels = projected_gate(ratios)
        top = coefficient(gate, range(7))
        assert levels[7] > 0 and top < 0
        scaled = 4 * top / ((ratios[5]-1) * (ratios[6]-1))
        error = asin(sqrt(float(levels[7] / sum(levels.values())))) / pi
        print(f"{m:9d} | {float(scaled): .9f} | {error:.9g}")
    assert abs(float(scaled - mixed)) < 0.002
    print("Finite identities and orientation checks passed.")


if __name__ == "__main__":
    check()
