"""Numerical spot checks of the matrix-flow identities and leading constants."""
import numpy as np
from scipy.integrate import quad

rng = np.random.default_rng(73620)


def regression(q):
    c = quad(lambda g: (1 - np.tanh(np.sqrt(q) * g)**2)
             * np.exp(-g*g/2) / np.sqrt(2*np.pi), -10., 10.,
             epsabs=2e-13, epsrel=2e-13)[0]
    return c, 1 - c, 1 - c - q*c*c


def close(x, y, tol=1.e-9):
    np.testing.assert_allclose(x, y, rtol=tol, atol=tol)


def norm(x):
    # Holomorphic continuation for complex-step derivatives.
    return np.sqrt(x@x)


for H in (2, 3, 5, 8):
    d, m = 4, 20
    M = m/d
    rho, C, alpha = 1., 1., [None]
    for i in range(H):
        c, rho, var = regression(rho)
        C *= c
        assert var > 0
        alpha.append(var/C**2)

    W = [None]+[rng.normal(size=(m, p))/np.sqrt(p)
                for p in [d]+[m]*(H-1)]
    a = rng.normal(size=m)/np.sqrt(m)
    u = rng.normal(size=d)
    u *= .8/norm(u)
    R = [None]+[rng.normal(size=w.shape)/np.sqrt(w.size) for w in W[1:]]
    b = rng.normal(size=m)/np.sqrt(m)

    def state(W, a):
        v = [None]*H+[C*a]
        for i in range(H, 0, -1):
            v[i-1] = W[i].T@v[i]
        v[0] -= u
        g = [v[0]]
        for i in range(1, H+1):
            g.append(W[i]@g[i-1]+alpha[i]*v[i])
        ell = v[0]@v[0]+sum(alpha[i]*(v[i]@v[i]) for i in range(1, H+1))
        return v, g, ell

    def along(x):
        return state([None]+[w+x*r for w, r in zip(W[1:], R[1:])], a+x*b)[2]/2

    v, g, ell = state(W, a)
    dW = [None]+[-np.outer(v[i], g[i-1]) for i in range(1, H+1)]
    da = -C*g[H]
    close(np.imag(along(1.e-20j))/1.e-20,
          -sum(np.sum(w*r) for w, r in zip(dW[1:], R[1:]))-da@b)
    dv = [None]*H+[C*b]
    for i in range(H, 0, -1):
        dv[i-1] = W[i].T@dv[i]+R[i].T@v[i]
    hess = dv[0]@dv[0]+sum(alpha[i]*(dv[i]@dv[i])+2*dv[i]@R[i]@g[i-1]
                            for i in range(1, H+1))
    dx = .002
    close((-along(2*dx)+16*along(dx)-30*along(0.)+16*along(-dx)
           -along(-2*dx))/(12*dx**2), hess, 5.e-8)
    for i in range(1, H+1):
        U = W[i+1] if i < H else a[None, :]
        dU = dW[i+1] if i < H else da[None, :]
        close(dW[i]@W[i].T+W[i]@dW[i].T-dU.T@U-U.T@dU,
              2*alpha[i]*np.outer(v[i], v[i]))

    def hierarchy(W, a):
        v, g, ell = state(W, a)
        p = [None]+[np.sqrt(M)*w for w in v[1:]]
        y = [None]+[np.sqrt(M)*w for w in g[1:]]
        P = W[1]/np.sqrt(M)
        J = np.linalg.inv(P.T@P+alpha[1]*np.eye(d)/M)
        p[0] = P@J@u
        D = M*P@P.T+alpha[1]*np.eye(m)
        close(y[1], D@(p[1]-p[0]))
        A = [None, norm(p[0])]
        axes = [None, p[0]/A[1]]
        E = [None, M*ell-alpha[1]*u@J@u]
        for i in range(2, H+1):
            z = W[i]@axes[i-1]
            axes.append(z/norm(z))
            A.append(A[i-1]/norm(z))
            E.append(E[-1]-alpha[i]*A[i]**2)
        return p, y, A, axes, E

    p, y, A, axes, E = hierarchy(W, a)
    delta = axes[1]@p[1]/A[1]-1
    P = W[1]/np.sqrt(M)
    q = M*v[0]
    J = np.linalg.inv(P.T@P+alpha[1]*np.eye(d)/M)
    q0 = -alpha[1]*J@u
    t = 1.e-20j
    pw, yw, Aw, axw, Ew = hierarchy(
        [None]+[w+t*M*dw for w, dw in zip(W[1:], dW[1:])], a+t*M*da)
    dotP = -np.outer(p[1], q)/M
    dp0 = pw[0].imag/t.imag
    for i in range(1, H+1):
        close(axes[i]@p[i], (1+delta)*A[i])
        # Check the derivative identity even at j = H.
        j = i
        rhs = -sum((p[k+1]@p[k+1])*(y[k]@y[k]) for k in range(1, H))
        rhs -= M*C**2*(y[H]@y[H])
        rhs -= y[1]@dp0
        rhs += (p[1]-p[0])@dotP@(q-q0)
        for k in range(1, j):
            B = sum(alpha[l]*A[l]**2 for l in range(k+1, j+1))
            rhs -= (1+delta)*A[k+1]**2*(B/A[k])*(axes[k]@y[k])
            rhs += B*A[k+1]/A[k]*(axes[k+1]@W[k+1]@axw[k].imag/t.imag)
            if k == 1:
                rhs -= B/A[1]*(axes[1]@dp0)
        close(Ew[j].imag/t.imag, 2*rhs)
    print(f"H={H}: gradient, Hessian, balance laws and E_j derivatives passed.")

print("Tanh, mu=1, elapsed time M^2. Limiting coefficients and powers")
print("of the matrix norms, and powers in the rollback lower bounds.")
print("layer   coefficient     norm power    lower-bound power")
h = np.sqrt(1+4*alpha[1])
scale = 2/(1+h)
product = 1.
for i in range(1, H+1):
    r = 2.**(-i)
    if i == 1:
        coeff = np.sqrt(h)
    else:
        k = np.sqrt(alpha[i]/(r*product))
        exponent = sum(2.**(1-j) for j in range(2, i))
        close(exponent, 1-4*r)
        close(4*r*k*k, 4*alpha[i]/product)
        coeff = np.sqrt(k)*scale**r
        product *= k
    print(f"{i:5}    {coeff:10.6f}    {r:11.8f}       {-2+2*r:11.8f}")
