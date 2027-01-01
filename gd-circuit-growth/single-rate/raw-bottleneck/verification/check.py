"""Finite arithmetic checks of the raw-weight gradient and kernel formulas."""
from itertools import combinations, product
import numpy as np


def gradient():
    rng = np.random.default_rng(76)
    M, p, d, n, H = 9, 4, 5, 7, 6
    L = H-2
    widths = [d, M, M, M, p, M, M]
    gamma, beta = M**0.48, 0.05
    eta = beta / gamma**2
    inputs = rng.choice([-1., 1.], size=(n, d))
    labels = rng.choice([-1., 1.], size=n)
    U = [None] + [rng.normal(size=(b, c)) / np.sqrt(c)
                  for c, b in zip(widths, widths[1:])]
    b = [None] + [rng.normal(size=w) for w in widths[1:]]
    a = rng.normal(size=M)

    def forward():
        features = [inputs]
        for k in range(1, H+1):
            z = features[-1] @ U[k].T + b[k]
            features.append(np.tanh(z))
            if k == L:
                Z = z
        return features, Z, labels - gamma * (features[-1] @ a) / M

    h, Z, residual = forward()
    increments = [(a, beta / (gamma*M) * (residual @ h[-1])/n, H+1)]
    dv = (beta/(gamma*M)) * residual[:, None]*a
    for l in range(H, 0, -1):
        dv *= (1. - h[l]**2)
        increments.extend([(U[l], dv.T @ h[l-1]/n, l),
                           (b[l], dv.mean(axis=0), l)])
        dv = dv @ U[l]
    J, step = [], []
    eps = 1.e-5
    for matrix, expected, layer in increments:
        for ix in np.ndindex(matrix.shape):
            m = matrix[ix]
            matrix[ix] = m+eps
            _, zhi, rhi = forward()
            matrix[ix] = m-eps
            _, zlo, rlo = forward()
            matrix[ix] = m
            numeric = -eta*(rhi**2 - rlo**2).mean()/(4*eps)
            assert abs(numeric-expected[ix]) < 1.e-10
            if layer <= L:
                J.append((zhi-zlo)/(2*eps*np.sqrt(M)))
                step.append(expected[ix])
    J = np.stack(J, axis=-1)
    for i, j in product(range(n), repeat=2):
        A = (1. + inputs[i] @ inputs[j])/M * np.eye(M)
        for l in range(2, L+1):
            x, y = h[l-1][i], h[l-1][j]
            A = ((1. + x @ y)/M * np.eye(widths[l])
                 + (U[l]*(1-x*x)) @ A @ (U[l]*(1-y*y)).T)
        assert np.max(np.abs(A - J[i] @ J[j].T)) < 1.e-8
    v = ((1.-h[H]**2)*a) @ U[H]
    reverse = np.sqrt(p/M) * ((1.-h[H-1]**2)*v) @ U[H-1]
    g = reverse * (1.-h[L]**2) * residual[:, None]
    gram = np.einsum('ijk,abk->ijab', J, J)
    predicted = (beta*np.sqrt(M/p)/gamma)*np.einsum('ijab,ab->ij', gram, g)/n
    assert np.max(np.abs(predicted - np.sqrt(M)*(J @ np.array(step)))) < 1.e-9
    print('six-layer raw physical updates and bottleneck Jacobian identities passed')


def low_levels():
    # Three blocks, three votes per block, one unused bit.
    d, k = 10, 3
    X = np.array(list(product((-1, 1), repeat=d)))
    z = X[:, :-1].reshape(len(X), k, 3).sum(axis=2)/np.sqrt(3)
    y = np.sign(z).prod(axis=1)
    h = np.abs(z[:, 0]).mean()
    for j in range(k+2):
        chars = np.column_stack([X[:, S].prod(axis=1) for S in combinations(range(d), j)])
        part = chars @ (chars.T @ y)/len(X)
        goal = h**k * z.prod(axis=1) if j == k else 0.
        assert np.allclose(part, goal)
        if j == k-1:
            for i in range(k):
                reduced = chars @ (chars.T @ (y * z[:, i]))/len(X)
                assert np.allclose(reduced, h**k * np.delete(z, i, axis=1).prod(axis=1))
    print('majority parity projections and lowered slopes passed')


def mask():
    # Test the finite polynomial inverse in the unmasking argument.
    # Quadrature here checks the moment equations, not an asymptotic claim.
    nodes, weights = np.polynomial.hermite.hermgauss(80)
    weights /= np.sqrt(np.pi)
    x, y = nodes*np.sqrt(0.6), nodes*np.sqrt(0.12)
    mon = np.column_stack([x**i for i in range(6)])
    for bias in [-2., 0., 1.3]:
        factor = (1.-np.tanh(x[:, None]+y[None, :]+bias)**2) @ weights
        system = mon.T @ ((factor * weights)[:, None] * mon)
        q = np.linalg.solve(system, mon.T @ weights)
        error = (mon @ q)*factor-1.
        assert np.linalg.norm(mon.T @ (weights*error)) < 1.e-11
    print('masked Hermite moment equations through degree five passed')


def scaling():
    # Algebra independent of model size. Scores are rescaled before the CLT.
    rng = np.random.default_rng(93)
    for d in [100, 10000, 1000000]:
        p = rng.normal(size=400)
        q = p + rng.normal(size=400)/np.sqrt(d)
        A = (p+q)/2
        B = np.sqrt(d)*(p-q)
        assert np.allclose(p, A + B/(2*np.sqrt(d)))
        assert np.allclose(q, A - B/(2*np.sqrt(d)))
    print('two-scale score reconstruction passed')


if __name__ == '__main__':
    gradient()
    low_levels()
    mask()
    scaling()
