"""Finite checks for learning a vote. NumPy and SciPy, no Arb required."""
from fractions import Fraction
from itertools import product
from math import asin, comb, pi, sqrt
from pathlib import Path
import numpy as np
from scipy.special import erf, roots_hermitenorm


def votes():
    for k in [1, 3, 7, 11]:
        X = np.array(list(product([-1, 1], repeat=k)), dtype=int)
        Y = np.sign(X.sum(axis=1))
        p = Fraction(comb(k-1, (k-1)//2), 2**(k-1))
        assert np.all(X.T @ Y == p*len(X))
        for r in range((k+1)//2):
            coeff = Fraction(int(Y @ X[:, :2*r+1].prod(axis=1)), len(X))
            assert coeff == p*(-1)**r*Fraction(comb((k-1)//2, r), comb(k-1, 2*r))
    # Exact sum over group counts for three groups, using two negative signs
    # and a positive total (plus all permutations and the opposite event).
    def corr(k):
        wt = [comb(k, j) for j in range(k+1)]
        tail = [sum(wt[i:]) for i in range(3*k+2)]
        bad = 6*sum(wt[i]*wt[j]*tail[(3*k+1)//2-i-j]
                    for i in range((k+1)//2) for j in range((k+1)//2))
        return 1-2*Fraction(bad, 2**(3*k))

    rho = -.5+6*asin(1/sqrt(3))/pi
    assert corr(1) == 1 and abs(corr(255)-rho) < .01
    print("Exact odd-degree majority coefficients verified through 11 bits.")
    print(f"Three votes of k bits. k=255 correlation {float(corr(255)):.6f}, "
          f"limit {rho:.6f}, limiting MSE {1-rho**2:.6f}.")


def scalar(H, sigma, N=256):
    # Integrate over two independent normals directly. The certificate instead
    # conditions on Z and evaluates only one-dimensional integrals.
    x, w = roots_hermitenorm(N)
    w /= sqrt(2*pi)
    ww, D, N0 = w[:, None]*w[None, :], x[:, None], x[None, :]

    def avg(Y):
        return (ww*Y).sum()

    q = 1.
    g = sqrt(2/pi)
    layers = []
    for ell in range(2, H+1):
        v = g*g+q
        Z = g*D+sqrt(q)*N0
        p = np.tanh(sigma*Z)
        mask = 1-p*p
        mu = avg(mask)
        c = avg(mask*(2-6*p*p))
        assert 0 < c <= 2*mu+1.e-12
        layers.append((ell, g, q, v, p, mask, mu, c))
        g = avg(D*p)
        q = avg(p*p)
        assert np.isclose(g, sigma*layers[-1][1]*mu, rtol=1.e-7, atol=1.e-10)
        assert abs(q+mu-1) < 1.e-12

    a, b, tau2 = 1., 0., 0.
    r = {}
    for ell, g, q, v, p, mask, mu, c in reversed(layers):
        # Integrate N' analytically. The first two reverse moments follow.
        B = a*D+b*p
        second = avg(mask**2*(B*B+tau2))
        a0, b0 = avg(D*mask*B), avg(N0*mask*B)/sqrt(q)
        assert abs(b0 - (-sigma**2*g*c*a + sigma*c*b/2)) < 5.e-9
        assert abs(a0 - (mu*a+g*b0)) < 5.e-9
        if ell < H:
            assert tau2 > 0
            # Integrate the sign conditionally on Z. Independently check the
            # second moment from the projected conditional law against E k'^2.
            h = np.tanh(sigma*sqrt(v)*x)
            mean = (a*g/sqrt(v))*x+b*h
            var = tau2 + a*a*q/v
            r[ell] = np.dot(w, h*erf(mean/sqrt(2*var)))
            check = np.dot(w, (1-h*h)**2*(var+mean*mean))
            assert abs(second-check) < 2.e-9
        if ell == 2:
            break
        a, b, tau2 = a0, b0, second-a0*a0
    return r


def overlaps():
    lines = Path(__file__).with_name("certified.txt").read_text().splitlines()
    cases = 0
    for line in lines[2:-1]:
        H, signs = line.split(maxsplit=1)
        H = int(H)
        r = scalar(H, 1.)
        actual = ''.join('+' if r[j] > 0 else '-' for j in range(2, H))
        assert (actual or '(none needed)') == signs
        assert all(abs(z) > 1.e-8 for z in r.values())
        cases += len(r)
    print(f"Direct Gaussian quadrature through H=32 matches all {cases} certified signs.")
    assert min(scalar(8, .5).values()) > 0
    print("Integration-by-parts and conditional second-moment identities passed.")


def reuse():
    # A finite matrix calculation of the three passes, with the same G_l used
    # in the first reverse, forward and second reverse passes.
    rng = np.random.default_rng(9876)
    H, m = 4, 1536
    G = {ell: rng.normal(size=(m, m))/sqrt(m) for ell in range(2, H+1)}
    D = {H: rng.normal(size=m)}
    for ell in range(H, 1, -1):
        D[ell-1] = G[ell].T @ D[ell]
    p = {1: np.sign(D[1])}
    for ell in range(2, H+1):
        p[ell] = np.tanh(G[ell] @ p[ell-1])
    B, target = D[H], scalar(H, 1.)
    for ell in range(H, 2, -1):
        B = G[ell].T @ ((1-p[ell]**2)*B)
        observed = np.mean(np.sign(B)*p[ell-1])
        assert abs(observed-target[ell-1]) < .06
        print(f"Reused matrices, H=4, m={m}. Layer {ell-1} overlap {observed:.5f}, "
              f"scalar prediction {target[ell-1]:.5f}.")


def mask_projection():
    # E[phi'(sigma*(Z+tY))*Z*Y] has a factor t even for the even mask,
    # where Y is the fresh Gaussian and Z the original one.
    x, w = roots_hermitenorm(220)
    w /= sqrt(2*pi)
    Z, Y = x[:, None], x[None, :]
    for t in [.01, .25, .7]:
        for sigma in [.5, 1.]:
            h = np.tanh(sigma*(Z+t*Y))
            mask = 1-h*h
            inner = w @ (mask*Z*Y) @ w
            coeff = t*sigma*sigma*(w @ (mask*(6*h*h-2)) @ w)
            assert abs(inner-coeff) < 1.e-9 and abs(coeff) > 1.e-4
    for d in range(2, 10):
        bits = np.array(list(product([-1., 1.], repeat=d)))
        # Constant mode of the square of the degree-one kernel.
        assert np.isclose(np.mean((bits.sum(axis=1)/d)**2), 1/d)
    print("Fresh Gaussian projection of the top mask and constant-mode scaling passed.")


def sources():
    # Numerically differentiate the scalar linear combination of the named
    # affine preactivations, including ones whose comparison masks are zero.
    m, d, H = 7, 5, 4
    rng = np.random.default_rng(2221)
    x = rng.choice([-1., 1.], size=d)
    shapes = [(m, d)] + [(m, m)]*(H-1)
    raw = [rng.normal(size=s) for s in shapes]
    other = [rng.normal(size=s) for s in shapes]
    a, other_a = rng.normal(size=(2, m))
    keep = [rng.random(m) < .65 for _ in range(H)]
    signs = [rng.choice([-1., 1.], size=m) for _ in range(H)]

    def forward(theta, prescribed):
        h, z = [x], []
        for j, p in enumerate(theta):
            z.append((p @ h[-1])/(sqrt(m) if j else 1.))
            v = np.tanh(z[-1])
            h.append(np.where(keep[j], v, signs[j]) if prescribed else v)
        return h, z

    def reverse(theta, readout, h):
        incoming, k = [None]*H, [None]*H
        v = readout
        for j in reversed(range(H)):
            incoming[j] = v
            k[j] = v*(1-h[j+1]**2)
            if j:
                v = theta[j].T @ k[j]/sqrt(m)
        return incoming, k

    true, _ = forward(raw, False)
    alt, _ = forward(other, True)
    rev, k = reverse(raw, a, true)
    _, kk = reverse(other, other_a, alt)
    errors = []
    for j in range(H):
        gap = ((raw[j+1]-other[j+1]).T @ k[j+1]/sqrt(m)
               if j < H-1 else a-other_a)
        errors.append((alt[j+1]**2-true[j+1]**2)*rev[j]+(1-alt[j+1]**2)*gap)
    # Rows outside I at the bottom are not tracked.
    errors[0][~keep[0]] = 0.
    delta = [rng.normal(size=s) for s in shapes]
    delta[0][~keep[0]] = 0.
    perturbed = [p+1.e-19j*q for p, q in zip(other, delta)]
    _, z = forward(perturbed, True)
    actual = sum(e @ b.imag for e, b in zip(errors, z))/1.e-19
    target = sum((k[j]-kk[j]) @ delta[j] @ alt[j]/(sqrt(m) if j else 1.)
                 for j in range(H))
    assert abs(actual-target) < 1.e-10
    print("Four-layer correction identity with inactive rows agrees with differentiation.")


if __name__ == "__main__":
    votes()
    overlaps()
    reuse()
    mask_projection()
    sources()
