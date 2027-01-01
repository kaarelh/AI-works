"""Finite algebra checks for the gated example and the expansion. Needs NumPy."""
from itertools import permutations, product
import numpy as np


def gated_rule():
    # d=16, p=1. Every hidden block has size 3.
    d, r = 16, 4
    masks = np.arange(2**d, dtype=np.int64)
    chars = 1 - 2*((masks[:, None] >> np.arange(d)) & 1)
    blocks = chars[:, 1:].reshape(-1, r+1, 3).prod(axis=2)
    f = np.where((blocks[:, 1:] == 1).all(axis=1), chars[:, 0], blocks[:, 0])
    # Unnormalized Walsh transform in integer arithmetic.
    w = f.copy()
    for j in range(d):
        v = w.reshape(-1, 2, 2**j)
        a, b = v[:, 0].copy(), v[:, 1].copy()
        v[:, 0], v[:, 1] = a+b, a-b

    # f = B0 + (X1-B0) prod_{j=1}^r (1+B_j)/2.
    b = [7 << (1+3*j) for j in range(r+1)]
    expected = np.zeros_like(w)
    expected[b[0]] = 2**d
    for sub in product((0, 1), repeat=r):
        degree_mask = sum(j*t for j, t in zip(b[1:], sub))
        expected[1 + degree_mask] += 2**(d-r)
        expected[b[0] + degree_mask] -= 2**(d-r)
    assert np.array_equal(w, expected)
    degree = (chars < 0).sum(axis=1)
    assert np.flatnonzero((degree < 3) & (w != 0)).tolist() == [1]
    s = 2.**(-r)
    risk = np.mean((f-s*chars[:, 0])**2)
    assert risk == 1-s*s and np.mean(f == chars[:, 0]) == (1+s)/2
    print(f"Gated parity on {d} bits. Exact Walsh table, s={s}, optimal quadratic MSE={risk}.")


def forward(params, inputs):
    # Normalized variables W, V_2, ..., V_H, b_1, ..., b_H, a.
    H = len(params)//2
    hs = [inputs]
    for j in range(H):
        hs.append(np.tanh(hs[-1] @ params[j].swapaxes(-1, -2) + params[j+H][..., None, :]))
    a = params[-1]
    score = np.mean(hs[-1]*a[..., None, :], axis=-1)
    reverse = [None]*H
    back = a[..., None, :]
    for j in reversed(range(H)):
        reverse[j] = (1-hs[j+1]**2)*back
        back = reverse[j] @ params[j]
    return score, hs, reverse


def direction(hs, reverse, r):
    m = hs[1].shape[-1]
    n = hs[0].shape[-2]
    fields = [k*r[..., None] for k in reverse]
    weights = [k.swapaxes(-1, -2) @ hs[j]/n/(m if j else 1)
               for j, k in enumerate(fields)]
    biases = [k.mean(axis=-2) for k in fields]
    return weights + biases + [(hs[-1]*r[..., None]).mean(axis=-2)]


def orbit():
    d, m, H = 4, 6, 3
    X = np.array(list(product([-1., 1.], repeat=d)))
    n = len(X)
    rng = np.random.default_rng(175)
    base = [rng.normal(size=(m, d))/np.sqrt(d)]
    base += [rng.normal(size=(m, m))/np.sqrt(m) for _ in range(H-1)]
    base += [rng.normal(size=m) for _ in range(H+1)]

    # Check the gradient conversion for direct training of W, U, b, a.
    f = X[:, 0]
    y, h, k = forward(base, X)
    g = direction(h, k, f-y)
    delta = [rng.normal(size=z.shape) for z in base]
    v = sum((a*b).sum()/(1 if 0 < j < H else m)
            for j, (a, b) in enumerate(zip(g, delta)))
    moved = [a+1j*1.e-18*b for a, b in zip(base, delta)]
    z, _, _ = forward(moved, X)
    dv = -np.mean((f-z)**2).imag/(2.e-18)
    assert np.isclose(v, dv, atol=1.e-11, rtol=1.e-11)
    print("All-layer metric gradient agrees with a complex-step loss derivative.")

    # Replace the Gaussian average in the formal recurrence by an exact orbit
    # average. Signed permutations and readout reversal act as in the proof.
    permuted = [base[0][:, p]*sign for p in permutations(range(d))
                for sign in X for _ in (1, -1)]
    count = len(permuted)
    params = [np.tile(u, (count,)+(1,)*u.ndim) for u in base]
    params[0] = np.array(permuted)
    params[-1][1::2] *= -1
    _, h, k = forward(params, X)

    def gram(z):
        return (z @ z.swapaxes(-1, -2))/z.shape[-1]

    K = gram(h[-1])
    for j in range(H):
        presynaptic = gram(h[j]) if j else X @ X.T
        K += gram(k[j])*(1+presynaptic)
    K = K.mean(axis=0)/n
    bits = np.array(list(product([False, True], repeat=d)))
    Q = np.stack([X[:, b].prod(axis=1) for b in bits], axis=1)/np.sqrt(n)
    diag = Q.T @ K @ Q
    assert np.max(abs(diag-np.diag(np.diag(diag)))) < 1.e-12
    rates = []
    for j in range(d+1):
        z = np.diag(diag)[bits.sum(axis=1) == j]
        assert z.min() > 0 and np.ptp(z) < 1.e-12
        rates.append(z.mean())
    print(f"Signed orbit of {count} networks. Rates by Fourier level:",
          " ".join(f"{z:.6f}" for z in rates))

    eta = .3/max(rates)
    steps = 6
    slope = 1-(1-eta*rates[1])**np.arange(steps+1)

    def response(s):
        state = params
        coefs = []
        for t in range(steps+1):
            scores, h, k = forward(state, X)
            avg = scores.mean(axis=0)
            a = np.mean(avg*f)
            assert np.max(abs(avg-a*f)) < 1.e-12
            coefs.append(a)
            # Shared residual from the averaged score, as in the reference,
            # distinct from training each member on its own residual.
            g = direction(h, k, s*f-avg)
            state = [u+eta*v for u, v in zip(state, g)]
        return np.array(coefs)

    s = 1.e-4
    plus, minus = response(s), response(-s)
    assert np.max(abs(plus+minus)) < 1.e-12
    assert np.max(abs((plus-minus)/(2*s)-slope)) < 1.e-7
    print(f"Reference recurrence through step {steps}. Pure bit response, oddness and linear slope passed.")


if __name__ == '__main__':
    gated_rule()
    orbit()
