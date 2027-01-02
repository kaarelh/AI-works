"""Finite Gaussian quadrature illustration. These computations do not prove the limits."""
import math as m
import numpy as np
from scipy.special import roots_hermitenorm
from scipy.optimize import root

nodes, weights = roots_hermitenorm(320)
weights /= m.sqrt(2*m.pi)
polys = [np.ones_like(nodes), nodes]
for l in range(1, 99):
    polys.append((nodes*polys[-1] - m.sqrt(l)*polys[-2])/m.sqrt(l + 1))
orders = np.arange(3, 100, 2)
M = np.array(polys)[orders] * weights


def coeff(beta):
    y = np.tanh(beta*nodes)
    return M @ y, M @ (nodes*(1-y*y))


def compute(rho):
    c = np.array([1., .33, .79])
    h = np.array([.75, 2.8, .70])
    gram = np.eye(3) + rho*(np.outer(h, h)-np.diag(h*h))
    u = np.linalg.cholesky(gram)
    base, db = coeff(1.)
    lag = np.column_stack((base, db))
    a = (lag @ np.linalg.solve(lag.T @ lag, lag.T))[0, 0]
    b = 3*base[0]**2/(orders @ (base**2))
    assert 0 < b < 1 and 0 < a < 1
    strength = -base[0]*c / m.sqrt(6)
    assert strength[1] < strength[2] and strength[1]*h[1] > strength[2]*h[2]

    for count in (1, 2):
        def unpack(v):
            a0 = v.reshape(count, 4)[:, 0]
            rows = v.reshape(count, 4)[:, 1:]
            beta = np.linalg.norm(rows, axis=1)
            z = rows/beta[:, None]
            raw, grad = map(np.array, zip(*(coeff(t) for t in beta)))
            return a0, beta, z, raw, grad

        def equations(v):
            a0, beta, z, raw, grad = unpack(v)
            out = np.zeros((count, 4))
            coef = np.vstack((a0[:, None]*raw, -c[:, None]*base))
            vec = np.vstack((z, u))
            for i in range(count):
                r = vec @ z[i]
                block = coef * (r[:, None]**orders)
                out[i, 0] = np.sum(block @ raw[i])
                radial = np.sum(block @ grad[i])
                direction = (coef * (r[:, None]**(orders-1))) @ (raw[i]*orders)
                angle = (vec - r[:, None]*z[i]).T @ direction
                out[i, 1:] = a0[i]*(radial*z[i] + angle/beta[i])
            return out.ravel()

        x = np.column_stack((c[:count], u[:count])).ravel()
        sol = root(equations, x, tol=1e-11)
        assert np.linalg.norm(equations(sol.x)) < 1e-11
        a0, _, z, raw, _ = unpack(sol.x)
        signed = np.r_[strength, a0*raw[:, 0]/m.sqrt(6)]
        dirs = np.vstack((u, z))
        # Test the first-order shift of the first fitted rule.
        factors = gram[0, count:]
        delta_strength = -signed[3] - strength[0]
        radial_ratio = delta_strength / (a * (strength[count:] @ (factors**3)))
        change = ((strength[count:]*factors**2) @
                  (u[count:] - factors[:, None]*u[0])) * b/strength[0]
        err = np.linalg.norm(change - z[0] + u[0])/np.linalg.norm(change)
        assert abs(radial_ratio - 1) < .08 and err < .08
        assert signed @ (dirs[:, 0]**3) > 0
        print(f"rho={rho:.4f}, fitted={count}, radial ratio={radial_ratio:.4f}, "
              f"relative angular error={err:.4f}")
    return a, b


for rho in (.008, .004, .002):
    a, b = compute(rho)
print(f"Leverage fractions at scale 1, degrees 3 to 99: a={a:.5f}, b={b:.5f}")
