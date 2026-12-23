"""Sanity checks for the Boolean compiler, Gaussian boxes and code sizes."""
import itertools
import math

import numpy as np


def check_compiler():
    rng = np.random.default_rng(70813)
    d = 4
    p = d + 1
    x = np.array([(*a, 1.) for a in itertools.product((-1., 1.), repeat=d)])
    count = 0
    for C in (1, 2, 3, 5):
        for N in (C, C+1, 2*C+1, 17):
            for H in (1, 2, 5):
                count += 1
                r = 1/(64*H)
                wires = x.copy()
                exact = x.copy()
                approx = x.copy()
                input_group = np.arange(p)
                for j in range(H):
                    n_in = wires.shape[1]
                    width = rng.integers(1, C+1) if j else C
                    group = (np.arange(N)*width)//N
                    s = np.bincount(group)
                    assert s.min() >= N/(2*C)
                    parents = rng.integers(0, n_in, size=(width, 2))
                    gates = rng.choice(('NAND', 'copy', 'neg'), size=width)
                    parents[gates != 'NAND', 1] = parents[gates != 'NAND', 0]
                    signs = np.where(gates == 'copy', 1., -1.)
                    wires = (wires[:, parents] * signs[None, :, None]).max(axis=2)
                    full = input_group[None, :] == parents[group].reshape(-1, 1)
                    full = full * np.repeat(signs[group], 2)[:, None]
                    full /= np.abs(full).sum(axis=1, keepdims=True)
                    exact = (exact @ full.T).reshape(len(x), N, 2).max(axis=2)
                    np.testing.assert_allclose(exact, wires[:, group], atol=1e-13)
                    length = np.linalg.norm(full, axis=1)
                    if j:
                        assert (N*length**2 <= 2*C + 1e-12).all()
                    raw = full * ((4*math.sqrt(C) if j else 2)/length[:, None])
                    raw += rng.choice((-1., 1.), size=raw.shape)*(r/math.sqrt(N) if j else r/p)
                    if j:
                        g = np.linalg.norm(raw)/math.sqrt(2*N)
                        raw *= (g/math.sqrt(N))/np.linalg.norm(raw, axis=1, keepdims=True)
                    mass = np.abs(raw).sum(axis=1, keepdims=True)
                    assert (mass > 1).all()
                    clipped = raw/mass
                    assert np.abs(clipped-full).sum(axis=1).max() <= r+1e-14
                    approx = (approx @ clipped.T).reshape(len(x), N, 2).max(axis=2)
                    assert np.max(np.abs(approx-exact)) <= (j+1)*r+1e-14
                    input_group = group
                assert (approx[:, 0]*wires[:, 0] > .5).all()
    print(f'Boolean compiler and raw box corner checks passed for {count} circuits.')


def check_constants():
    count = 0
    for M, H, B in itertools.product((1, 2, 10, 10000), (1, 2, 32, 1024), (0, .001, 1, 200, 1e9)):
        count += 1
        r = 1/(64*H)
        U = math.log(math.e*M*H*(H+B))
        T = 32*U
        D = math.ceil(H+32*T*B/r**2)
        assert D <= 2**23*H**2*U*(H+B)
        assert math.log(4*D*(M+1)) < T
    print(f'Code length and probability inequalities passed for {count} cases.')


if __name__ == '__main__':
    check_compiler()
    check_constants()
