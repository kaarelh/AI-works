"""Check the proof's routing construction for all partial requests at W=2 and W=4.

Each of the 2W gate argument slots is either blank or references any
of W sources. The script checks the fixed switch pattern, the broadcast
offsets, and the upper bound on prescribed rows. No third-party imports.
"""
from functools import lru_cache
from itertools import product


def inverse(p):
    inv = [None] * len(p)
    for i, j in enumerate(p):
        assert inv[j] is None
        inv[j] = i
    return tuple(inv)


@lru_cache(None)
def switches(p):
    """Return, for each switch layer, the source position read by each row.

    p[src] gives the required output. The entrance and exit pair
    neighboring wires. The upper and lower recursive networks operate
    on the even and odd positions respectively.
    """
    n = len(p)
    if n == 2:
        return (inverse(p),)
    inv = inverse(p)
    colors = [None] * n
    for src in range(n):
        if colors[src] is not None:
            continue
        todo = [(src, 0)]
        while todo:
            u, c = todo.pop()
            if colors[u] is not None:
                assert colors[u] == c
                continue
            colors[u] = c
            todo.extend([(u ^ 1, 1 - c), (inv[p[u] ^ 1], 1 - c)])
    entry = inverse([i // 2 * 2 + colors[i] for i in range(n)])
    exit_rows = tuple(j // 2 * 2 + colors[inv[j]] for j in range(n))
    halves = [
        switches(tuple(p[i] // 2 for i in range(n) if colors[i] == c))
        for c in (0, 1)
    ]
    inner = tuple(
        tuple(2 * layer[i % 2][i // 2] + i % 2 for i in range(n))
        for layer in zip(*halves)
    )
    return (entry, *inner, exit_rows)


@lru_cache(None)
def route(n, assignments):
    """Route requested inputs, then erase rows outside the required paths."""
    p = dict(assignments)
    assert len(p) == len(assignments) == len(set(p.values()))
    unused = iter(sorted(set(range(n)) - set(p.values())))
    perm = tuple(p[i] if i in p else next(unused) for i in range(n))
    layers = switches(perm)
    k = n.bit_length() - 1
    assert len(layers) == 2 * k - 1
    live = {i: i for i in p}
    for t, layer in enumerate(layers):
        bit = 1 << min(t, len(layers) - 1 - t)
        assert all(j ^ row in (0, bit) for j, row in enumerate(layer))
        live = {j: live[row] for j, row in enumerate(layer) if row in live}
        assert len(live) == len(p)
    assert live == {j: i for i, j in assignments}
    return live, len(layers) * len(p)


def check(w, requests):
    n = 2 * w
    k = n.bit_length() - 1
    groups = [[] for _ in range(w)]
    for j, src in enumerate(requests):
        if src is not None:
            groups[src].append(j)
    intervals, first, second = [], [], []
    for i, slots in enumerate(groups):
        if slots:
            start = len(second)
            first.append((i, start))
            intervals.append((start, start + len(slots)))
            second.extend((start + t, j) for t, j in enumerate(slots))
    wires, count = route(n, tuple(first))
    for t in range(k):
        stride = 1 << t
        nxt = {}
        for lo, hi in intervals:
            for j in range(lo, min(hi, lo + 2 * stride)):
                nxt[j] = wires[j if j < lo + stride else j - stride]
        count += len(nxt)
        wires = nxt
    final, extra = route(n, tuple(second))
    assert {j: wires[i] for j, i in final.items()} == {
        j: src for j, src in enumerate(requests) if src is not None
    }
    assert count + extra <= len(second) * (5 * k - 2)


if __name__ == "__main__":
    for width in (2, 4):
        count = 0
        for request in product([None, *range(width)], repeat=2 * width):
            check(width, request)
            count += 1
        print(f"W={width}: all {count:,} partial argument maps passed.")
