#!/usr/bin/env python3
"""Finite checks of the coefficient identities, tree costs and small-time dynamics."""
from fractions import Fraction as F
import itertools
import numpy as np


def solve_exact(rows, right):
    a = [[F(x) for x in row] + [F(b)] for row, b in zip(rows, right)]
    n = len(a)
    for col in range(n):
        pivot = next(i for i in range(col, n) if a[i][col])
        a[col], a[pivot] = a[pivot], a[col]
        scale = a[col][col]
        a[col] = [v / scale for v in a[col]]
        for j in range(n):
            if j != col:
                scale = a[j][col]
                a[j] = [x - scale * y for x, y in zip(a[j], a[col])]
    return [row[-1] for row in a]


def weights(i):
    l = [F(i + 2*j) for j in range(4)]
    return solve_exact([[1]*4, list(range(4)), [1/(x+2) for x in l],
                        [x/(x+1) for x in l]], [0, 0, 0, 1])


def shifts():
    # Kill both unknown order-two inputs and all first-subdiagonal
    # terms except the structured V term. Fractions, no tolerance.
    for i in range(1, 129):
        w = weights(i)
        l = [F(i+2*j) for j in range(4)]
        def test(fn):
            return sum(r*fn(x, j) for j, (r, x) in enumerate(zip(w, l)))
        for fn in [lambda x, j: 1, lambda x, j: x/(x+2),
                   lambda x, j: j*x/(x+2), lambda x, j: 1/(x+2),
                   lambda x, j: 3-j]:
            assert test(fn) == 0
        assert test(lambda x, j: x/(x+1)) == 1
        assert test(lambda x, j: 1/((x+1)*(x+2))) == -1
        x, y = F(i), F(i+2)
        a, b = solve_exact([[1, 1], [x/(x+1), y/(y+1)]], [1, 0])
        assert a+b == 1 and a*x/(x+1) + b*y/(y+1) == 0
    print('Exact two- and four-order cancellations verified for orders 1 through 128.')


def cube(k):
    return np.array(list(itertools.product((-1., 1.), repeat=k)))


def basis(cols):
    u, s, _ = np.linalg.svd(np.column_stack(cols), full_matrices=False)
    # Small exhaustive examples have a clear numerical rank gap.
    assert np.all((s < 1e-10) | (s > 1e-5))
    return [v for v, value in zip(u.T, s) if value > 1e-5]


def tree_costs():
    # Span recursion for forests, with one child forest at the root of a
    # tree and products of smaller independent forests at each total size.
    for k in range(2, 6):
        X = cube(k)
        x = np.column_stack([np.ones(len(X)), X])
        Y = np.sum(x[:, :-1]*x[:, 1:], axis=1) / k
        P = x @ x.T / len(X)
        last = X[:, -1]*X[:, -2]
        for both in (False, True):
            U = [[x[:, 0]/np.sqrt(len(X))]]
            for n in range(1, 2*k):
                vals = U[n-1] + [P @ (Y*v) for v in U[n-1]]
                if both:
                    vals += [P @ v for v in U[n-1]]
                for i in range(1, 1+n//2):
                    vals += [a*b for a in U[i] for b in U[n-i]]
                U.append(basis(vals))
                R = np.array(U[n])
                if n < 2*k-1:
                    assert np.max(np.abs(R @ last)) < 1e-10
                else:
                    assert np.linalg.norm(Y - R.T @ (R @ Y)) < 1e-10
    print('Forest spans give first exact chain costs 3, 5, 7, 9 for k = 2, 3, 4, 5.')


def moment_jump():
    # Numerical check using the Gaussian integrals of the first layer.
    z, p = np.polynomial.hermite.hermgauss(160)
    z, p = z*np.sqrt(2), p/np.sqrt(np.pi)
    X = cube(4)
    x = np.column_stack([np.ones(len(X)), X])
    Pi = x @ x.T / len(X)
    Y = X[:, 0] + X[:, 0]*X[:, 1] + .25*X[:, 3]
    score = Pi @ Y
    mu2 = Y @ score / len(X)
    assert abs(np.mean(Y)) < 1e-14 and mu2 > 1
    beta = .25
    P = beta*score
    for b in (0., .5, 1.):
        h = np.tanh(b+z)
        c = p @ (1-h*h)
        e = p @ (-2*h*(1-h*h))
        assert abs(e - (p*z) @ (1-h*h)) < 1e-11
        # e is the coefficient in the weight-one Gaussian projection.
        def vary(w):
            v = c*(Pi @ w)
            xi = (p*z) @ (1-h*h) * np.mean(w)
            return (1-h*h) @ p * v + xi*((p*z) @ (1-h*h))
        for u in [Y*score, -P*score-Y*P/2]:
            assert np.max(np.abs(vary(u)-c*c*(Pi @ u)-e*e*np.mean(u))) < 2e-11
        if b:
            c0, h0 = p @ (1-np.tanh(z)**2), np.tanh(z)
            assert abs((p*z) @ (1-h0**2)) < 1e-14
            def isolate(u):
                return (vary(u) - c*c/(c0*c0)*(c0*c0*(Pi @ u))) / (e*e)
            assert np.max(np.abs(isolate(Y*score)-mu2)) < 2e-10
            coeff = 2*isolate(-P*score-Y*P/2)/(3*mu2)
            assert np.max(np.abs(coeff+beta)) < 2e-10
    print('Gaussian derivative and variance contribution checked, including a centered label.')


def check_delayed_equation():
    # Evaluate the linearized data equation by explicit coefficient integration.
    # The strictly causal matrix includes a dense first subdiagonal U plus
    # (c Pi(Y .) + c' E[Y .])/(l+1), and arbitrary later diagonals.
    rng = np.random.default_rng(106)
    X = cube(3)
    x = np.column_stack([np.ones(len(X)), X])
    P = x @ x.T / len(X)
    n = len(X)
    Y, Q, R2, u, w, omega, z2, b1 = rng.normal(size=(8, n))
    U = rng.normal(size=(n, n))
    A = lambda v: P @ (Y*v)
    V = lambda v: 0.8*A(v) - 0.6*np.mean(Y*v)
    c0, c2 = .65, .15
    s = np.array([c0, 0., c2])
    residual = [Y, Q, R2]
    for i in range(1, 8):
        got = np.zeros((3, n))
        for j, weight in enumerate(weights(i)):
            ell = i + 2*j
            a = [u, np.zeros(n), w+j*omega*u+z2*u]
            # Degrees in the input start at ell-1, in the response at ell.
            v = np.zeros((3, n))
            for m in range(3):
                rhs = sum(residual[p]*s[q]*a[m-p-q]
                          for p in range(m+1) for q in range(m+1-p))
                if m == 2:
                    rhs += Y*b1*v[0]
                    rhs += Y*c0*(U @ (c0*v[0]) + V(c0*v[0])/(ell+1))
                v[m] = (P @ rhs)/(ell+m)
            out = c0*v.copy()
            out[2] += c2*v[0] + (3-j)*omega*out[0]
            got += (float(weight)*ell/(c0*c0))*out
        desired = np.array([u*0, P@(Q*u), -c0*c0*A(V(A(u)))])
        assert np.max(np.abs(got-desired)) < 2e-10
    print('Explicit linearized equation leaves the predicted transpose correction at seven orders.')


def matprod(a, b, n):
    return sum(a[r] @ b[n-r] for r in range(n+1))


def prod(a, b, n):
    return sum(a[r]*b[n-r] for r in range(n+1))


def polynomial_rhs(params, X, Y, depth, k):
    # Finite empirical network. Fields are samples by neurons.
    W, b, a = params[:3]
    V = params[3:3+depth-1]
    biases = params[3+depth-1:]
    m = a[0].size
    h, dh = [], []
    for j in range(depth):
        if j == 0:
            z = [X @ W[i].T + b[i] for i in range(k+1)]
        else:
            z = [matprod(h[-1], V[j-1].transpose(0,2,1), i)+biases[j-1][i]
                 for i in range(k+1)]
        r = [np.tanh(z[0])]
        dr = [1-r[0]**2]
        for i in range(1, k+1):
            r.append(sum(l*z[l]*dr[i-l] for l in range(1, i+1))/i)
            dr.append(-prod(r, r, i))
        h.append(np.array(r))
        dh.append(np.array(dr))
    error = [-matprod(h[-1], a, i)[:, None]/m for i in range(k+1)]
    error[0] += Y[:, None]
    da = np.mean(prod(error, h[-1], k), axis=0)
    gradV, gradb = [], []
    back = a[:k+1]
    for j in reversed(range(depth)):
        back = np.array([prod(back, dh[j], i) for i in range(k+1)])
        q = np.array([prod(error, back, i) for i in range(k+1)])
        if j:
            gradV.append(matprod(q.transpose(0,2,1), h[j-1], k)/(len(X)*m))
            gradb.append(np.mean(q[k], axis=0))
            back = np.array([matprod(back, V[j-1], i) for i in range(k+1)])
    return [q[k].T @ X/len(X), np.mean(q[k], axis=0), da,
            *reversed(gradV), *reversed(gradb)]


def dynamics():
    rng = np.random.default_rng(73)
    X = cube(3)
    Y = X[:, 0]+X[:, 0]*X[:, 1]+X[:, 1]*X[:, 2]
    m, order = 7, 3
    for depth in (2, 3, 4):
        params = [rng.normal(size=(m,3))/np.sqrt(3), rng.normal(size=m),
                  rng.normal(size=m)]
        params += [rng.normal(size=(m,m))/np.sqrt(m) for _ in range(depth-1)]
        params += [rng.normal(size=m) for _ in range(depth-1)]
        jets = [np.zeros((order+1,)+v.shape) for v in params]
        for a, v in zip(jets, params):
            a[0] = v
        for i in range(order):
            grad = polynomial_rhs(jets, X, Y, depth, i)
            for a, v in zip(jets, grad):
                a[i+1] = v/(i+1)
        def rhs(v):
            return polynomial_rhs([p[None] for p in v], X, Y, depth, 0)
        def step(v, a, k):
            return [p+a*q for p, q in zip(v, k)]
        errors = []
        for t in (.08, .04, .02):
            h = t/32
            v = params
            for _ in range(32):
                k1 = rhs(v)
                k2 = rhs(step(v, h/2, k1))
                k3 = rhs(step(v, h/2, k2))
                k4 = rhs(step(v, h, k3))
                v = step(v, h/6, [a+2*b+2*c+d for a,b,c,d in zip(k1,k2,k3,k4)])
            approx = [sum(c*t**i for i,c in enumerate(p)) for p in jets]
            errors.append(np.sqrt(sum(np.sum((a-b)**2) for a,b in zip(v, approx))))
        ratios = np.array(errors[:-1])/np.array(errors[1:])
        assert np.min(ratios) > 13 and np.max(ratios) < 19
        print(f'Finite depth {depth} cubic Taylor errors decrease by factors '
              + ', '.join(f'{v:.2f}' for v in ratios) + ' under time halving.')


if __name__ == '__main__':
    shifts()
    tree_costs()
    moment_jump()
    check_delayed_equation()
    dynamics()
