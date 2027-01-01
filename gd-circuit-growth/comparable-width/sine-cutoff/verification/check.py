"""Independent finite checks for the sine kernel, updates, and product flow."""
from itertools import product

import numpy as np
from scipy.integrate import solve_ivp


def kernel():
    d = 7
    omega = 2.5
    tau = omega**2 / (d + 1)
    x = np.array(list(product((-1, 1), repeat=d)))
    # Pair each input with the all-positive augmented input.
    values = np.exp(-omega**2) * np.sinh(tau * (1 + x.sum(axis=1)))
    for k in (1, 3, 5, 7):
        eigen = np.exp(-omega**2) * np.cosh(tau)**(d+1) * np.tanh(tau)**k
        for j in (k-1, k):
            exact = np.mean(values * np.prod(x[:, :j], axis=1))
            assert abs(eigen-exact) < 1e-13
        print(f"Walsh pair {k-1},{k}   {eigen:.9f}")


def gradients():
    rng = np.random.default_rng(614)
    d, m, n = 5, 17, 31
    alpha, omega, M = 2.3, 3.1, 0.64
    labels = rng.choice([-1, 1], size=n)
    x = np.vstack([rng.choice([-1, 1], size=(d, n)), np.ones(n)])
    params = [rng.standard_normal((m, d+1)) / np.sqrt(d+1),
              rng.standard_normal((m, m)) / np.sqrt(m),
              rng.standard_normal((m, m)) / np.sqrt(m),
              rng.standard_normal(m) / np.sqrt(m)]

    def loss_gradient(arrays):
        b, w, v, a = arrays
        z = omega * b @ x
        u = np.sin(z)
        h = np.tanh(w @ u)
        y = np.tanh(v @ h)
        c = alpha / (M * np.sqrt(m))
        err = c * (a @ y) - labels
        rev3 = (1-y**2) * np.outer(a, err)
        rev2 = (1-h**2) * (v.T @ rev3)
        rev1 = omega * np.cos(z) * (w.T @ rev2)
        gradients = [rev1 @ x.T, rev2 @ u.T, rev3 @ h.T, y @ err]
        return err @ err / (2*n), [g*c/n for g in gradients]

    _, expected = loss_gradient(params)
    eps = 1e-5
    for j, parameter in enumerate(params):
        delta = rng.standard_normal(parameter.shape)
        delta /= np.linalg.norm(delta)
        new = params.copy()
        new[j] = parameter + eps*delta
        forward = loss_gradient(new)[0]
        new[j] = parameter - eps*delta
        backward = loss_gradient(new)[0]
        assert abs((forward-backward)/(2*eps)
                   - np.sum(delta*expected[j])) < 5e-9
    print("Gradient checks passed on all four arrays.")


def product_flow():
    # One active pair, time divided by D. Remove initial overlap to
    # illustrate the small-initial-signal limit in a tiny system.
    rng = np.random.default_rng(18)
    m = 12
    c = rng.normal(size=m)/np.sqrt(m)
    v = rng.normal(size=(m, m))/np.sqrt(m)
    a = rng.normal(size=m)
    f = v @ c
    a -= f * (a @ f)/(f @ f)
    a /= np.linalg.norm(a)
    y0 = np.r_[c, a, v.ravel()]
    left = v.T @ v - np.outer(c, c)
    right = v @ v.T - np.outer(a, a)
    L = 3e6
    H = np.sqrt(np.log(L))

    for mode in ("all", "freeze C", "freeze V", "freeze a"):
        def unpack(y):
            return y[:m], y[m:2*m], y[2*m:].reshape(m, m)

        def field(_, y):
            c1, a1, v1 = unpack(y)
            residual = 1 - (a1 @ v1 @ c1)/L
            dc = (v1.T @ a1) * (mode != "freeze C")
            da = (v1 @ c1) * (mode != "freeze a")
            dv = np.outer(a1, c1) * (mode != "freeze V")
            return residual * np.r_[dc, da, dv.ravel()]

        path = solve_ivp(field, (0, H), y0, rtol=1e-11, atol=1e-12)
        assert path.success
        c1, a1, v1 = unpack(path.y[:, -1])
        predictor = (a1 @ v1 @ c1)/L
        print(f"Product experiment {mode:8s}   {predictor:.6f}")
        if mode == "all":
            assert np.linalg.norm(v1.T @ v1 - np.outer(c1, c1) - left) < 1e-7
            assert np.linalg.norm(v1 @ v1.T - np.outer(a1, a1) - right) < 1e-7
            assert predictor > 0.97


if __name__ == "__main__":
    kernel()
    gradients()
    product_flow()
