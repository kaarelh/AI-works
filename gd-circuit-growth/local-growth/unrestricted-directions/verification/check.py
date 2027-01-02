"""Exact finite checks of the Walsh derivative identity and damping slack."""
from fractions import Fraction as F
from itertools import product

d = 7
states = list(product((-1, 1), repeat=d))


def mean(fn):
    return sum((F(fn(x)) for x in states), F()) / len(states)


def bitflip(x, i):
    return x[:i] + (-x[i],) + x[i + 1:]


def derivative(fn, x, i):
    return F(fn(x) - fn(bitflip(x, i)), 2) * x[i]


def residual(x):
    return (2 * x[1] * x[3] * x[6] + x[0] * x[1] * x[2] * x[4] * x[5]
            - 5 * x[2] * x[4] * x[6])


def test(x):
    return (sum((2 * j - 3) * x[j] for j in range(d)) + 1) ** 4


total = F(0)
for i in range(d):
    assert mean(lambda x: x[i]*residual(x)*test(x)) == mean(
        lambda x: derivative(residual, x, i)*test(x) +
        residual(x)*derivative(test, x, i))
    for mask in range(1 << d):
        def coefficient(x):
            v = derivative(residual, x, i)
            for j in range(d):
                if mask >> j & 1:
                    v *= x[j]
            return v
        total += mean(coefficient)**2 / (1 + mask.bit_count())
assert total == mean(lambda x: residual(x)**2) == 30
print("Walsh product identities", d, "weighted derivative square", total)
assert 2 * 960 - 890 > 1019
assert 2 * 875 - 725 > 1019
assert 340 + 815 > 1000 + 140
assert 360 + 830 > 1000 + 50
assert 2 * 820 > 1000 + 50
assert 480 + 360 > 830
assert 470 + 360 > 820
for k in range(3, 102, 2):
    assert (F(1, 2*k-2) + F(1, 100*k*k)) * (k - 2) < F(1, 2)
print("Stack and damping comparisons passed; seed exponents checked through k=101.")
