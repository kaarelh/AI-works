"""Checks of finite constructions in source/realizations.tex, standard library only."""
from fractions import Fraction as Q
from itertools import product
from math import prod


def cube(p):
    return product((-1, 1), repeat=p)


def sign(x):
    return int(x > 0) - int(x < 0)


def four():
    # Each odd rule is freely specified on a slice of the four-cube.
    cases = 0
    for labels in cube(8):
        f = dict(zip(cube(3), labels))
        coef = [Q(sum(f[x] * prod((1,) + x)
                      * ((1,) + x)[i] for x in f), 8) for i in range(4)]
        # Check every leading coefficient of -a(t v.x)^3/3 at a
        # rational perturbation of any missing coordinates.
        c = [a if a else Q(1, 1000) for a in coef]
        v = [1 / a for a in c]
        for i in range(4):
            assert prod(c) * prod(v[:i] + v[i + 1:]) == c[i]
        cases += 1
    print("Odd four-bit rules with correct leading cubic coefficients:", cases)


# Pairs represent a+b*x where x=2/sqrt(3)-1, hence x^2=1/3-2x.
one = (Q(1), Q(0))
zero = (Q(0), Q(0))
variable = (Q(0), Q(1))


def add(*args):
    return tuple(map(sum, zip(*args)))


def mul(u, v):
    a, b = u
    c, d = v
    return a*c+b*d/3, a*d+b*c-2*b*d


def scale(k, u):
    return tuple(k * s for s in u)


def divide(u, v):
    a, b = v
    conjugate = a-2*b, -b
    den, imaginary = mul(v, conjugate)
    assert imaginary == 0 and den != 0
    return scale(1/den, mul(u, conjugate))


def five():
    # tanh(k h) / tanh(h) at tanh(h)^2=x, by the angle addition law.
    t = [zero]
    for _ in range(5):
        t.append(divide(add(t[-1], one), add(one, mul(variable, t[-1]))))
    for order in (3, 5):
        target = 0
        neuron = zero
        for z in cube(5):
            k = sum(z)
            char = prod(z[:order])
            target += char * sign(k) * (-1 if abs(k) == 5 else 1)
            neuron = add(neuron, scale(char * sign(k), t[abs(k)]))
        if order == 3:
            assert target == -8 and neuron != zero
            triple = neuron
        else:
            assert target == 8 and add(neuron, triple) == zero
    print("Five-bit majority with reversed unanimity: exact ratio -1")
    for z in cube(5):
        u = sum(z[:4])
        lim = 3*sign(u) - u if u else z[4]
        expected = -sign(u) if abs(u) == 4 else sign(u) if u else z[4]
        assert lim == expected
    print("Four-bit majority with a tie-breaking bit: 32 assignments checked")


def exceptions():
    cases = inputs = 0
    for p in range(5, 13):
        for j in cube(3):
            chosen = [value == 1 for value in j]
            if not any(chosen):
                continue
            cases += 1
            w = [p - sum(chosen) - (not use) for use in chosen]
            count = 0
            for z in cube(p):
                core, tail = z[:3], z[3:]
                minority = [i for i, x in enumerate(core) if x != sign(sum(core))]
                flip = any(chosen[i] and all(y == core[i] for y in tail)
                           for i in minority)
                value = sum(a*x for a, x in zip(w, core)) + sum(tail)
                assert (value == 0) == flip
                assert 2*sign(value) - sum(core) == prod(core) * (1 if flip else -1)
                count += flip
                inputs += 1
            assert count == 2 * sum(chosen)
    print("Parity variants on 5 through 12 bits:", cases, "rules,", inputs, "assignments")


if __name__ == "__main__":
    four()
    five()
    exceptions()
