"""Finite checks of the margin criterion and its Gaussian experiment."""
from itertools import product

import numpy as np
from scipy.integrate import quad
from scipy.special import ndtr


def gaussian_error(label, shift):
    """Bayes risk for a standard Gaussian shift with equiprobable inputs."""
    pos, neg = shift[label == 1], shift[label == -1]

    def integrand(z):
        plus = np.exp(-0.5 * (z - pos) ** 2).sum()
        minus = np.exp(-0.5 * (z - neg) ** 2).sum()
        if plus + minus == 0:
            return 0
        return 4 * plus * minus / ((plus + minus) * len(shift) * np.sqrt(2 * np.pi))

    # Integrate beyond all the centers by nine standard deviations.
    lim = abs(shift).max() + 9
    risk, error = quad(integrand, -lim, lim, epsabs=1e-11, epsrel=1e-11)
    assert error < 1e-9
    edges = np.r_[-np.inf, np.arange(-15, 15.5, 0.5), np.inf]
    mass = np.diff(ndtr(edges[:, None] - shift), axis=0) / len(shift)
    joint = np.stack([mass[:, label == y].sum(axis=1) for y in (1, -1)])
    totals = joint.sum(axis=0)
    bins = np.divide(4 * joint.prod(axis=0), totals,
                     out=np.zeros_like(totals), where=totals > 0).sum()
    assert risk <= bins + 1e-9 <= 1 + 2e-9
    return risk


def check():
    X = np.array(list(product([-1, 1], repeat=5)))
    d = X.shape[1]
    for name, f in [('bit', X[:, 0]), ('majority', np.sign(X.sum(axis=1))),
                    ('parity', X[:, :3].prod(axis=1)),
                    ('even biased', np.where(abs(X.sum(axis=1)) == 1, 1, -1))]:
        p = X.T @ f / len(f)
        vote = X @ p
        assert np.all((vote * f > 0) == (name in ('bit', 'majority')))
        # For each x index the sample constituent is y_i <x_i,x> / sqrt(d).
        summand = (X @ X.T) * f[:, None] / np.sqrt(d)
        assert np.allclose(summand.mean(axis=0), vote / np.sqrt(d))
        covariance = np.cov(summand, rowvar=False, bias=True)
        assert np.allclose(covariance, (X @ X.T - np.outer(vote, vote)) / d)
        error = [gaussian_error(f, gamma * vote) for gamma in (1, 2, 4)]
        assert np.all(np.diff(error) < 1e-9)
        if not np.any(p):
            assert abs(error[0] - (1 - f.mean() ** 2)) < 1e-9
            # X in lexicographic order has antipode in reversed order.
            odd = (f - f[::-1]) / 2
            even = f - odd
            assert odd.mean() == 0 and np.mean(even**2 + odd**2) == 1
        print(f"{name:12} minimum margin {min(vote * f):7.4f}   "
              "Gaussian MSE", *(f"{e:.6f}" for e in error))


if __name__ == '__main__':
    check()
