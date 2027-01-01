"""Small checks of the finite Jacobian identity and the variance formula."""
from math import factorial, sqrt
import numpy as np
from scipy.integrate import quad
from scipy.special import eval_hermitenorm, ndtr


def variance_table(kmax=5):
    def gauss(fn):
        return 2*quad(lambda x: np.exp(-x*x/2)*fn(x), 0, 12,
                      epsabs=2e-13, epsrel=2e-13)[0]/np.sqrt(2*np.pi)

    power = np.zeros(kmax+1)
    power[1], q = 1., 1.
    print("  H           q_H         v_H,1         v_H,3         v_H,5")
    for H in range(1, 33):
        c = power/q
        nxt = np.zeros_like(c)
        for j in range(1, kmax+1, 2):
            coeff = gauss(lambda x: np.tanh(sqrt(q)*x)*eval_hermitenorm(j,x))
            term = np.polynomial.polynomial.polypow(c, j)[:kmax+1]
            nxt[:term.size] += coeff**2/factorial(j)*term
        qnew = gauss(lambda x: np.tanh(sqrt(q)*x)**2)
        residual = qnew-np.cumsum(nxt)[1::2]
        assert 0 < residual[2] < residual[1] < residual[0] < qnew < q
        if H in (1,2,4,8,16,32):
            print(f"{H:3d} "+" ".join(f"{x:13.9f}" for x in (qnew,*residual)))
        if H == 1:
            sign_error = ndtr(-1/sqrt(residual[1]))
        q, power = qnew, nxt
    print(f"Sign error for H=1, k=3, low targets: {sign_error:.5e}")


def jacobian_test():
    rng = np.random.default_rng(311)
    m, d = 16, 7
    for H in (1,2,4,8):
        ws = [rng.normal(size=(m,d))/sqrt(d)]
        ws.extend(rng.normal(size=(m,m))/sqrt(m) for _ in range(H-1))
        a = rng.normal(size=m)/sqrt(m)
        def features(x, mats):
            h = [x]
            for w in mats:
                h.append(np.tanh(w@h[-1]))
            return h
        def deriv(x):
            h = features(x,ws)
            p = [None]*H
            b = a
            for i in reversed(range(H)):
                p[i] = b*(1-h[i+1]**2)
                b = ws[i].T@p[i]
            g = [np.outer(p[i],h[i]) for i in range(H)]+[h[-1]]
            return h, p, g
        x, y = rng.choice((-1.,1.), size=(2,d))
        h,p,g = deriv(x)
        t,r,s = deriv(y)
        actual = sum(np.vdot(u,v) for u,v in zip(g,s))/m
        formula = (h[-1]@t[-1]+sum((p[i]@r[i])*(h[i]@t[i])
                                     for i in range(H)))/m
        assert abs(actual-formula)<1e-11
        eps = 1e-5
        out = lambda u: (a+u*s[-1])@features(
            x, [w+u*v for w,v in zip(ws,s)])[-1]
        assert abs(actual - (out(eps)-out(-eps))/(2*eps*m))<1e-7
    print("Finite Jacobian product and directional derivatives passed.")


if __name__ == "__main__":
    jacobian_test()
    variance_table()
