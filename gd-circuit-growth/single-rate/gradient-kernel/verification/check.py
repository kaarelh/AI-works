"""Finite checks of formulas in the paper. Requires NumPy."""
from itertools import product
import numpy as np


def cube(k):
    return np.array(list(product((-1., 1.), repeat=k)))


def gaussian_kernel(t, diag):
    """Numerical tanh and mask covariances by Gauss-Hermite quadrature."""
    q, v = np.polynomial.hermite.hermgauss(60)
    q, v = q * np.sqrt(2.), v / np.sqrt(np.pi)
    u = np.sqrt(1. + diag) * q
    r = np.clip((1. + t[:, None, None]) / (1. + diag), -1., 1.)
    gauss = r * u[None, :, None] + np.sqrt(1. - r*r) * u[None, None, :]
    a, b = np.tanh(u), np.tanh(gauss)
    return ((v*a) @ b @ v, (v*(1.-a*a)) @ (1.-b*b) @ v)


def kernel_test():
    """Build the full population matrix, conditional on finitely many w,b."""
    rng = np.random.default_rng(193)
    x = cube(4)
    n, d = x.shape
    y = x[:, 0] * x[:, 1] * x[:, 2]
    z = np.column_stack([np.ones(n), x])
    t, where = np.unique(x @ x.T / d, return_inverse=True)
    q, _ = gaussian_kernel(t, 1.)
    kappa = np.ones_like(q)
    for _ in range(3):
        q, mask = gaussian_kernel(q, q[-1])
        kappa *= mask
    K = kappa[where.reshape(n, n)]
    assert np.linalg.eigvalsh(K)[0] > 0
    overlap = []
    for _ in range(12):
        w = rng.normal(size=d)/np.sqrt(d)
        b = rng.normal()
        features = (y * (1. - np.tanh(b + x @ w)**2))[:, None] * z
        Sigma = features.T @ K @ features / n**2
        gram = z @ Sigma @ z.T
        direct = (z @ z.T) * features[:, 0][None, :] / n
        assert np.allclose(gram, direct @ K @ direct.T)
        scale = np.sqrt(np.diag(gram))
        lam = np.clip(gram / scale[:, None] / scale, -1., 1.)
        np.fill_diagonal(lam, 1.)
        overlap.append(2. / np.pi * np.arcsin(lam))
    q = np.mean(overlap, axis=0).reshape(-1)
    T = 1. + q
    for level in range(3):
        q, mask = gaussian_kernel(q, q[-1])
        if level < 2:
            T = 1. + q + T * mask
    gram = (q + T * mask).reshape(n, n)
    U = (gram + gram.T) / (2*n)
    eigenvalues, eigenvectors = np.linalg.eigh(U)
    assert eigenvalues.min() > 0.
    beta = 0.2 / eigenvalues.max()
    residual = y.copy()
    for t in range(51):
        expected = eigenvectors @ ((1. - beta*eigenvalues)**t * (eigenvectors.T @ y))
        assert np.max(np.abs(residual-expected)) < 1.e-12
        residual -= beta * U @ residual
    print('conditional signs, four-layer covariance recursion and spectral iterates passed')


def interpolation_test():
    """Check the exact polynomial identities and the singular affine span."""
    x = cube(5)
    z = np.column_stack([np.ones(len(x)), x])
    k = 3
    nuisance = 2**(x.shape[1]-k)
    rng = np.random.default_rng(170)
    for encoding in ((-1., 1.), (0., 1.)):
        total = 0
        for truth in product(encoding, repeat=2**k):
            if not any(truth):
                continue
            scale = np.repeat(1. + rng.uniform(size=2**k), nuisance)
            labels = np.repeat(truth, nuisance)
            active = z * labels[:, None]
            # Any strictly positive covariance on the full cube preserves this span.
            Sigma = active.T @ np.diag(1. + rng.uniform(size=len(z))) @ active
            projector = Sigma @ np.linalg.pinv(Sigma)
            projected = z @ projector
            approx = np.zeros(len(x))
            for ix, value in enumerate(truth):
                if value == 0:
                    continue
                at = ix*nuisance
                xi = x[at, :k]
                if encoding[0] == -1.:
                    v = projected[:, :1] + projected[:, 1:k+1] * xi
                    indicator = np.prod(scale[:, None] * v, axis=1)
                else:
                    u = scale * (projected[:, 0] + projected[:, 1:k+1] @ xi)
                    w = scale * projected[:, k+1]
                    indicator = np.ones_like(u)
                    for j in range(1, k+1):
                        indicator *= u**2 - ((k + 1 - 2*j)*w)**2
                assert indicator[at] > 0.
                approx += value * indicator / indicator[at]
            assert np.max(np.abs(approx - labels)) < 1.e-8
            total += 1
        print(encoding, total, 'nonzero truth-table interpolation identities passed')


def empirical_test():
    """Check the centered covariance under real labels and two test points."""
    rng = np.random.default_rng(22)
    x = cube(5)
    n, d = x.shape
    z = np.column_stack([np.ones(n), x])
    fields = rng.normal(size=(4, n))
    y = rng.uniform(-1., 1., size=n)
    test = z[[2, 21]]
    samples = (test @ z.T)[:, None, :] * (fields * y) / np.sqrt(d)
    centered = samples - samples.mean(axis=-1, keepdims=True)
    for i, j in product(range(4), repeat=2):
        S = z.T @ np.diag(y**2 * fields[i]*fields[j]) @ z / n
        gram = test @ S @ test.T / d
        gram -= np.outer(samples[:, i].mean(axis=1), samples[:, j].mean(axis=1))
        assert np.allclose(gram, centered[:, i] @ centered[:, j].T / n)
    print('empirical score covariance at two test points passed')


def deep_check():
    """Differentiate preactivations and loss in a four-hidden-layer network."""
    rng = np.random.default_rng(883)
    d, n = 6, 8
    widths = [5, 9, 9, 9]
    m, M = widths[0], widths[-1]
    beta, gamma = 0.02, M**0.25
    X = rng.choice([-1., 1.], size=(n, d))
    y = rng.choice([-1., 1.], size=n)
    W = [rng.normal(size=(m, d)) / np.sqrt(d)]
    W += [rng.normal(size=(b, a)) for a, b in zip(widths, widths[1:])]
    b = [rng.normal(size=w) for w in widths]
    a = rng.normal(size=M)
    eta = beta * M / gamma**2

    def forward():
        hs = [np.tanh(X @ W[0].T + b[0])]
        for i in range(1, len(widths)):
            z = hs[-1] @ W[i].T / np.sqrt(widths[i - 1]) + b[i]
            hs.append(np.tanh(z))
        return hs, z, y - gamma * (hs[-1] @ a) / M

    H, Z, r = forward()
    increments = [(a, beta * (r @ H[-1]) / (n * gamma))]
    grad = (beta / gamma) * r[:, None] * a
    for i in range(len(widths) - 1, -1, -1):
        grad = grad * (1 - H[i]**2)
        prev = H[i - 1] / np.sqrt(widths[i - 1]) if i else X
        increments.extend([(W[i], grad.T @ prev / n), (b[i], grad.mean(axis=0))])
        if i:
            grad = grad @ W[i] / np.sqrt(widths[i - 1])
    eps = 1.e-5
    J = []
    for arr, predicted in increments:
        for ij in np.ndindex(arr.shape):
            val = arr[ij]
            arr[ij] = val + eps
            _, high_z, high_r = forward()
            arr[ij] = val - eps
            _, low_z, low_r = forward()
            arr[ij] = val
            measured = -eta * (high_r**2 - low_r**2).mean() / (4 * eps)
            assert abs(measured - predicted[ij]) < 1.e-9
            if all(arr is not excluded for excluded in (a, W[0], b[0])):
                J.append((high_z - low_z) / (2 * eps))
    J = np.stack(J, axis=-1)
    for p in range(n):
        for q in range(n):
            A = np.zeros((m, m))
            for i in range(1, len(widths)):
                u = H[i-1][p]
                v = H[i-1][q]
                scaled = W[i] / np.sqrt(len(u))
                A = ((1 + np.mean(u*v)) * np.eye(widths[i])
                     + (scaled * (1-u*u)) @ A @ (scaled * (1-v*v)).T)
            assert np.max(np.abs(A - J[p] @ J[q].T)) < 1.e-8
    print('four hidden layers, all parameter updates and logit Jacobian products passed')


if __name__ == '__main__':
    deep_check()
    interpolation_test()
    kernel_test()
    empirical_test()
