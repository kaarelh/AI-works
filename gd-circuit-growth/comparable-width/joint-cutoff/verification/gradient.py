"""Check parameter conventions, reverse pass, and paired eigenvalues."""
from itertools import product
import numpy as np
from numpy.polynomial.hermite_e import hermegauss


def derivatives_test():
    g = np.random.default_rng(23)
    m, d, n, alpha = 13, 5, 31, 1.7
    initial = [g.normal(size=(d+1, m)) / np.sqrt(d+1),
               g.normal(size=(m, m)) / m,
               g.normal(size=(m, m)) / np.sqrt(m),
               g.normal(size=m) / np.sqrt(m)]
    labels = g.choice([-1, 1], size=n)
    X = np.hstack((g.choice([-1, 1], size=(n, d)), np.ones((n, 1))))

    # Row-vector convention, storing the transpose of each weight matrix.
    def value_and_update(params):
        b, w, v, a = params
        x1 = np.tanh(X @ b)
        x2 = np.tanh(x1 @ w)
        x3 = np.tanh(x2 @ v)
        r = labels - alpha * (x3 @ a) / np.sqrt(m)
        grad3 = r[:, None] * (1-x3**2) * a[None, :]
        grad2 = (grad3 @ v.T) * (1-x2**2)
        grad1 = (grad2 @ w.T) * (1-x1**2)
        arrays = [X.T @ grad1, x1.T @ grad2, x2.T @ grad3, x3.T @ r]
        return r @ r / (2*n), [p / (np.sqrt(m)*n) for p in arrays]

    epsilon = 1e-5
    _, update = value_and_update(initial)
    for i, param in enumerate(initial):
        direction = g.normal(size=param.shape)
        direction /= np.linalg.norm(direction)
        alt = initial.copy()
        alt[i] = param + epsilon * direction
        right = value_and_update(alt)[0]
        alt[i] = param - epsilon * direction
        left = value_and_update(alt)[0]
        assert abs((right-left)/(2*epsilon) + alpha*np.sum(update[i]*direction)) < 1e-9


def kernel_test():
    d = 7
    nodes, weights = hermegauss(96)
    weights /= np.sum(weights)

    def psi(r):
        score = r*nodes[:, None] + np.sqrt(1-r*r)*nodes[None, :]
        return (weights*np.tanh(nodes)) @ np.tanh(score) @ weights

    inputs = np.array(list(product([-1, 1], repeat=d)))
    table = np.array([psi((1+2*k-d)/(d+1)) for k in range(d+1)])
    values = table[np.sum(inputs == 1, axis=1)]
    eigenvalues = np.array([np.mean(values * np.prod(inputs[:, :j], axis=1))
                            for j in range(d+1)])
    assert np.max(abs(eigenvalues[::2] - eigenvalues[1::2])) < 1e-12
    assert np.min(eigenvalues) > 0
    print("d=7 paired eigenvalues", *(f"{v:.8g}" for v in eigenvalues[::2]))


if __name__ == "__main__":
    derivatives_test()
    print("Raw-coordinate finite differences passed in every layer.")
    kernel_test()
