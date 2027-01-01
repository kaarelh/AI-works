"""Numerical checks for the response-integral identities. Python 3 + NumPy."""
import math
import numpy as np

rng = np.random.default_rng(450616)


def action(q, p):
    m = q.shape[0]
    cols = []
    for e in np.eye(m*m):
        G = e.reshape(m, m)
        cols.append(np.concatenate([(G @ q).ravel(), (G.T @ p).ravel()]))
    return np.asarray(cols).T


def density_test():
    for m, f, b in ((3, 5, 3), (4, 2, 7), (5, 2, 0), (6, 2, 1), (12, 1, 1)):
        Q, Y = rng.normal(size=(2, m, f))
        P, Z = rng.normal(size=(2, m, b))
        if f > 2:
            Q[:, 1] = Q[:, 0]
        if b > 1:
            P[:, 0] = 0
        if b:
            P[:, -1] = Q[:, -1]
        sigma2 = .19
        L = action(Q / np.sqrt(m), P / np.sqrt(m))
        S = L @ L.T + sigma2 * np.eye(m*(f+b))
        a = np.r_[Y.ravel(), Z.ravel()]
        full_ld = np.linalg.slogdet(S)[1]
        full_quad = a @ np.linalg.solve(S, a)
        M = np.hstack([Q, P, Y, Z])
        eig, U = np.linalg.eigh(M.T @ M / m)
        root = (U * np.sqrt(eig.clip(min=0))) @ U.T
        q, p, y, z = np.split(root, [f, f+b, 2*f+b], axis=1)
        small = action(q, p)
        S0 = small @ small.T + sigma2 * np.eye(small.shape[0])
        a0 = np.r_[y.ravel(), z.ravel()]
        val = m * (a0 @ np.linalg.solve(S0, a0))
        left = np.linalg.eigvalsh(q.T @ q)
        right = np.linalg.eigvalsh(p.T @ p)
        ld = m * sum(np.log(sigma2 + v).sum() for v in (left, right))
        for u in left:
            for v in right:
                ld += np.log(sigma2*(sigma2 + u + v)/((sigma2+u)*(sigma2+v)))
        assert abs(ld - full_ld) < 1e-8
        assert abs(val - full_quad) < 1e-8
    print("Projected Gaussian determinant and quadratic form on five shapes: pass")


def adaptive_test():
    # One weight A~N(0,1). y=Aq+e, z=A*tanh(y)+g, e,g iid N(0,s).
    # Posterior predictive density at (y,z) equals joint fixed-query density
    # evaluated at the realized adaptive query.
    s = .27
    for _ in range(30):
        q, y, z = rng.normal(size=3)
        p = np.tanh(y)
        F = np.array([q, p])
        a = np.array([y, z])
        S = np.outer(F, F) + s*np.eye(2)
        full = a @ np.linalg.solve(S, a) + np.linalg.slogdet(S)[1]
        var_y = q*q+s
        mean_z, var_z = p*q*y/var_y, s + p*p*s/var_y
        seq = y*y/var_y + (z-mean_z)**2/var_z + np.log(var_y*var_z)
        assert abs(full-seq) < 1e-10
    print("Adaptive one-weight joint density equals chronological conditional density: pass")


def triangular_test():
    m = 5
    # Toy scalar triangular response with paired observations x and y.
    x, y = rng.normal(size=(2, m))

    def response(c):
        return np.array([x.mean(), np.tanh(y*c[0]+x).mean(),
                         (np.sin(c[1]*y)*np.cos(c[0]*x)).mean()])

    for _ in range(20):
        v = rng.uniform(-1, 1, size=3)
        c = np.zeros(3)
        for j in range(3):
            c[j] = response(c)[j] + v[j]
        assert np.allclose(c - response(c), v)
        J = np.eye(3) - np.column_stack(
            [(response(c+e)-response(c-e))*5e5 for e in 1e-6*np.eye(3)])
        assert abs(np.linalg.det(J)-1) < 1e-10
    print("Triangular shift recovery and unit Jacobian: pass")


def fourier_test():
    # B(r;xi)=xi, xi~N(0,1). Fourier smoothing of the average vs direct
    # integration of the triangle against its Gaussian density.
    for m in [1, 3, 10]:
        tau = .24
        v = np.linspace(-tau, tau, 4001)
        t = np.linspace(-80, 80, 20001)
        for c in [0., .1, .7]:
            pdf = np.exp(-m*(c-v)**2/2) * np.sqrt(m/(2*np.pi))
            a = np.trapezoid(pdf*(1-np.abs(v)/tau)/tau, v)
            b = np.trapezoid(np.cos(t*c)*np.exp(-(t/m)**2/2)**m
                             * np.sinc(tau*t/(2*np.pi))**2, t)/(2*np.pi)
            assert abs(a-b) < 1e-7
    print("Triangular noise Fourier inversion with m-fold characteristic power: pass")


if __name__ == "__main__":
    density_test()
    adaptive_test()
    triangular_test()
    fourier_test()
