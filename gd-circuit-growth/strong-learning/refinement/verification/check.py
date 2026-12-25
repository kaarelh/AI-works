"""Exact refinement, moment and projection calculations on finite cubes."""
from itertools import product
from fractions import Fraction as F


def test(k, rule):
    rows = [x + (1,) for x in product((-1, 1), repeat=k)]
    def add(group, label):
        return tuple(sum(x[i]*label(x) for x in group) for i in range(k+1))
    def dot(x, y):
        return sum(a*b for a,b in zip(x,y))
    cells = [rows]
    counts = [1]
    while True:
        probes = [add(c, h) for c in cells for h in (rule, lambda x:1)]
        new = {}
        for idx, cell in enumerate(cells):
            for x in cell:
                key = (idx, tuple(dot(x,y) for y in probes))
                new.setdefault(key, []).append(x)
        if len(new) == len(cells):
            break
        cells = list(new.values())
        counts.append(len(cells))

    mse, second = 0, True
    for cell in cells:
        p = F(sum(rule(x) for x in cell), len(cell))
        mse += sum((rule(x)-p)**2 for x in cell)
        assert not any(add(cell, lambda x: rule(x)-p))
        for i in range(k):
            second &= not any(add(cell, lambda x:x[i]*(rule(x)-p)))
    return counts, mse/len(rows), second


def chain(z):
    s, x = z[0], z[1:-1]
    y = [x[0]]+[a*b for a,b in zip(x,x[1:])]
    return int(any(t>0 for t in y[::2]) if s == 1 else all(t>0 for t in y[1::2]))


for l in [2,3]:
    k = 2*l+1
    history, mse, second = test(k, chain)
    assert history == [1]+[2**j for j in range(2,k+1)] and mse == 0
    print('chain length', 2*l, 'cell counts', history, 'MSE', mse)
for r in range(2,6):
    def gate(x):
        from math import prod
        return int(x[0] == 1 and prod(x[1:-1]) == 1)
    history, mse, second = test(r+1, gate)
    assert history == [1,2] and mse == F(1,8) and second == (r>2)
    print('gated parity size', r, 'MSE', mse, 'second-moment test', second)
