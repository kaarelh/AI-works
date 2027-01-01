"""Checks of the deterministic Gaussian recursion. Run with Python and NumPy."""
import math
import numpy as np

rng = np.random.default_rng(2087)


def standard_mix(cov, rows):
    val, Q = np.linalg.eigh(cov)
    assert val.min() > -1e-7
    return (rng.normal(size=(rows, len(val))) * np.sqrt(val.clip(min=0))) @ Q.T


def gram(h):
    return h.T @ h / len(h)


def simple_program():
    # x standard. y=Ax, z=A^T tanh(y), w=A(z+x). The last two calls
    # each carry a distinct response. The first and third Gaussian
    # coordinates are correlated in the scalar recursion.
    pts, weights = np.polynomial.hermite.hermgauss(120)
    mu = weights @ (1 - np.tanh(np.sqrt(2)*pts)**2) / math.sqrt(math.pi)
    expected = [mu, (1-mu) + mu**2, 1 + 2*mu]
    m = 230
    trials = []
    for _ in range(180):
        A = rng.normal(size=(m, m)) / np.sqrt(m)
        x = rng.normal(size=m)
        y = A @ x
        z = A.T @ np.tanh(y)
        w = A @ (z+x)
        trials.append([x @ z / m, z @ z / m, y @ w / m])
    observed = np.mean(trials, axis=0)
    assert max(abs(observed - expected)) < .12
    print("Repeated and reverse Gaussian calls")
    print("  predicted", np.round(expected, 4))
    print("  measured ", np.round(observed, 4))


def trace_chain():
    # Check the derivative insertion formula sqrt(m) dF/dG_ij =
    # sum of one direct perturbation per occurrence of G.
    m = 7
    G = rng.normal(size=(m, m))
    x = rng.normal(size=m)
    zero = np.zeros((3, m))

    def call(g, t):
        a = g / np.sqrt(m)
        y = a @ x + t[0]
        q = np.tanh(y)
        z = a.T @ q + t[1]
        r = z+x
        w = a @ r + t[2]
        return np.mean(np.sin(w) * y), q, r

    _, q, r = call(G, zero)
    eps = 1e-6
    for i in range(m):
        for j in range(m):
            shift = np.zeros_like(G)
            shift[i, j] = eps
            lhs = np.sqrt(m)*(call(G+shift, zero)[0]-call(G-shift, zero)[0])/(2*eps)
            t = zero.copy()
            t[0, i] = x[j]
            t[1, j] = q[i]
            t[2, i] = r[j]
            rhs = (call(G, t*eps)[0] - call(G, -t*eps)[0])/(2*eps)
            assert abs(rhs - lhs) < 1e-8
    print("Differentiation through every occurrence: pass")


def one_gradient_step():
    # Repeated example makes the covariance singular. Use a pilot for the
    # reverse covariance and a fresh joint Gaussian for both forwards.
    d, n, rows = 4, 5, 60000
    X = rng.choice([-1, 1], size=(d, n)).astype(float)
    X[:, -1] = X[:, 0]
    target = np.sign(X[0] + X[1] + X[2])
    eta = .48
    G = X.T @ X + 1
    base = standard_mix(X.T @ X / d + 1, rows)
    h = np.tanh(base)
    h0 = np.tanh(standard_mix(gram(h), rows) + rng.normal(size=(rows, 1)))
    back = standard_mix(gram(1-h0**2), rows)
    shift = eta*target[:, None]*G/n
    h1 = np.tanh(base + (back * (1 - h**2)) @ shift)
    joint = standard_mix(gram(np.column_stack([h, h1])), rows)
    y0, y1 = np.split(joint, 2, axis=1)
    a = rng.normal(size=(rows, 1))
    b2 = rng.normal(size=(rows, 1))
    h2 = np.tanh(y0+b2)
    p2 = a*(1-h2**2)
    a1 = a + (eta*target*h2).mean(axis=1, keepdims=True)
    b21 = b2 + (eta*target*p2).mean(axis=1, keepdims=True)
    D = (h.T @ h1 / rows) * (eta * target[:, None]/n)
    feedback = ((1-h**2).T @ (1-h1**2) / rows)*shift
    predicted = (a1*np.tanh(y1+b21+p2@(D+feedback))).mean(axis=0)
    missing = (a1*np.tanh(y1+b21+p2@D)).mean(axis=0)

    results = []
    m = 400
    for _ in range(140):
        A = rng.normal(size=(m, m))/np.sqrt(m)
        a = rng.normal(size=(m, 1))
        b2 = rng.normal(size=(m, 1))
        z = rng.normal(size=(m, d)) @ X / np.sqrt(d) + rng.normal(size=(m, 1))
        h = np.tanh(z)
        h2 = np.tanh(A @ h + b2)
        p2 = a * (1-h2**2)
        p1 = (A.T @ p2) * (1-h**2)
        r = target - (a*h2).mean(axis=0)
        a += (eta*r*h2).mean(axis=1, keepdims=True)
        b2 += (eta*r*p2).mean(axis=1, keepdims=True)
        A += (p2*(eta*r)) @ h.T / (n*m)
        z += (p1*(eta*r)) @ G / n
        final = (a*np.tanh(A @ np.tanh(z) + b2)).mean(axis=0)
        results.append(final)
    measured = np.mean(results, axis=0)
    assert max(abs(measured-predicted)) < .035
    assert abs(predicted[0]-predicted[-1]) < 1e-6
    assert np.linalg.norm(measured-predicted) < np.linalg.norm(measured-missing)
    print("One simultaneous all-layer step, repeated input")
    print("  predicted            ", np.round(predicted, 4))
    print("  measured             ", np.round(measured, 4))
    print("  omitting the feedback", np.round(missing, 4))


if __name__ == "__main__":
    simple_program()
    trace_chain()
    one_gradient_step()
