"""Finite numerical illustrations for the overlapping-rules theorem."""

from itertools import combinations

import numpy as np


def signs(n):
    return 2.0 * ((np.arange(1 << n)[:, None] >> np.arange(n)) & 1) - 1


EXCEPTIONAL = np.arctanh(np.sqrt(2 / np.sqrt(3) - 1))


def check_selector(shared):
    x = signs(14 - int(shared))
    a = x[:, :5]
    b = x[:, 4:9] if shared else x[:, 5:10]
    address = x[:, -4:].prod(axis=1)

    def vote(bits):
        total = bits.sum(axis=1)
        return np.sign(total) * (1 - 2 * (np.abs(total) == 5))

    neuron = np.tanh(EXCEPTIONAL * a.sum(axis=1))
    readout = -0.25 / np.mean(neuron * a[:, :3].prod(axis=1))
    correction = vote(a) - readout * neuron
    coeff = np.mean(correction * a[:, 0])
    np.testing.assert_allclose(correction, coeff * a.sum(axis=1), atol=1e-12)
    targets = np.where(address > 0, vote(a), vote(b))
    prediction = (vote(a) + vote(b)) / 2
    remainder = targets - prediction
    risk = np.mean(remainder**2)
    fifth = (a.prod(axis=1) + b.prod(axis=1)) / 8
    degree_ge_five = np.mean((remainder + fifth) ** 2)
    expected = 0.5 - int(shared) / 32
    np.testing.assert_allclose((risk, degree_ge_five), (expected, expected + 1 / 32))
    print(f"selector, q=2, shared={shared}: risk={risk:.7f}, "
          f"energy in degrees >=5={degree_ge_five:.7f}")


def check_constants(h):
    x = signs(5)
    neuron = np.tanh(h * x.sum(axis=1))
    dp = 1 - neuron**2
    ddp = -2 * neuron * dp
    v = dp.var()
    c2 = np.mean(ddp * x[:, 0])
    c3 = np.mean(neuron * x[:, :3].prod(axis=1))
    c4 = np.mean(dp * x[:, :4].prod(axis=1))
    assert v > 0.08 and 3 * abs(c2 * c3) < 0.03 and c4 > 0.05
    print(f"forest, h={h:.7f}: V={v:.7f}, 3|C2 C3|={3 * abs(c2 * c3):.7f}, "
          f"C4={c4:.7f}")
    peak = 10 * abs(c3) / 5**1.5
    external = (np.ones((4, 4)) - np.eye(4)) * abs(c3) / np.sqrt(5)
    ratio = np.linalg.norm(external, 2) / (3 * peak)
    np.testing.assert_allclose(ratio, 0.5)
    print(f"  external growth exponent={ratio:.7f}")


def check_overlap(h, weak=False):
    n_bits = 11 if weak else 9
    x = signs(n_bits)
    n = len(x)
    c = 0.4
    k = (n_bits - 1) // 2
    w = np.zeros((2, n_bits))
    blocks = [(*range(k), 2*k), (*range(k, 2*k), 2*k)]
    for row, block in zip(w, blocks):
        row[list(block)] = [h] * k + [0.01 if weak else h]

    def project(y):
        return y - x @ ((x.T @ y) / n)

    val = np.tanh(x @ w.T)
    dp = 1 - val**2
    ddp = -2 * val * dp
    columns = [project(np.column_stack((val[:, j], c * dp[:, j, None] * x)))
               for j in range(2)]
    jac = np.column_stack(columns)
    gram = jac.T @ jac / n
    min_joint = np.linalg.eigvalsh(gram)[0]
    assert min_joint > 1e-7
    residual = c * project(val[:, 1])
    np.testing.assert_allclose(residual @ columns[0] / n, 0, atol=1e-13)
    hessian = gram[:n_bits+1, :n_bits+1].copy()
    mixed = (residual * dp[:, 0]) @ x / n
    hessian[0, 1:] -= mixed
    hessian[1:, 0] -= mixed
    hessian[1:, 1:] -= c * x.T @ ((residual * ddp[:, 0])[:, None] * x) / n
    min_partial = np.linalg.eigvalsh(hessian)[0]
    assert min_partial > 1e-7
    print(f"  overlap, q=2, weak={weak}: zero projected gradient at first fit")
    print(f"  smallest Hessian eigenvalues: one fit={min_partial:.7f}, "
          f"both fits={min_joint:.7f}")
    for tri in combinations(blocks[1], 3):
        assert len(set(tri) - set(blocks[0])) >= 2


if __name__ == "__main__":
    for common in (False, True):
        check_selector(common)
    for weight in (np.log(2), EXCEPTIONAL):
        check_constants(weight)
        check_overlap(weight)
    print("private reference family:")
    check_overlap(np.log(2), weak=True)
