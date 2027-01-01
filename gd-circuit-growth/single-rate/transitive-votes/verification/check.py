"""Exact finite certificates and a finite feedback check."""
from fractions import Fraction
from itertools import product
from math import sqrt, factorial
import numpy as np


def exp_bounds(x):
    # Common denominator b^49 49! for x=a/b. sum_{j=0}^48 x^j/j!
    a, b = x.numerator, x.denominator
    num, fac = 0, 49
    for j in range(48, -1, -1):
        num = num*a + fac*b**(49-j)
        fac *= j
    den = factorial(49)*b**49
    return Fraction(num, den), Fraction(num+2*a**49, den)


def rational_certificate():
    assert (Fraction(3988, 10000)**2)*Fraction(44, 7) < 1
    for ci, cut in [(100, 604), (63, 761), (49, 830)]:
        c = Fraction(ci, 100)
        floors = 0
        for i in range(1, 2049):
            t = Fraction(i, 512)
            x = t*t/2
            y = 2*c*t
            assert 0 <= x <= 8 and 0 <= y <= 8
            _, Qx = exp_bounds(x)
            Py, Qy = exp_bounds(y)
            term = Fraction(3988*4, 10000)/(Qx*(Qy+2+1/Py))
            floors += int(term*10**6)
        lower = Fraction(floors, 256*10**6)
        print(f"c={ci/100:.2f}, rational lower bound {lower} > {cut}/1000")
        assert lower > Fraction(cut, 1000)

    assert 63**2 >= 10*(1000-604) and 49**2 >= 10*(1000-761)
    q, rho = Fraction(63, 100), Fraction(867, 1000)
    mu2, mu3 = Fraction(76, 100), Fraction(83, 100)
    weights = (428, 666, 611)
    rows = ((0, 1, 1), (rho/(mu3*q), 0, 1/(mu2*q)), (1, 1/(mu2*q), 0))
    ratios = [sum(Fraction(r)*v for r,v in zip(row, weights))/w
              for row,w in zip(rows, weights)]
    assert max(ratios)<Fraction(2984, 1000)
    print("Weighted ratios", *(f"{float(x):.8f}" for x in ratios))


def example():
    X = np.array(list(product([-1, 1], repeat=9)))
    f = np.sign(np.sign(X.reshape(-1,3,3).sum(axis=2)).sum(axis=1))
    z = X.sum(axis=1)
    assert np.all(X.T @ f == 128)
    np.testing.assert_allclose(f @ z / len(f) / 3, .75)
    variance = Fraction(0)
    for count in np.unique(z):
        group = f[z==count]
        mean = Fraction(int(sum(group)), len(group))
        assert count*mean>0
        variance += Fraction(len(group),len(f))*(1-mean**2)
    print("Nine-bit majority of triple majorities",
          f"sign disagreement={Fraction(int(sum(f!=np.sign(z))),len(f))},",
          f"unexplained variance={variance}")
    assert variance>0


def feedback():
    rng = np.random.default_rng(20261230)
    n = 15
    A, Y = rng.normal(size=n), rng.normal(size=n)
    p = sqrt(np.mean(Y**2))
    L = 3.5
    z = np.array([1., 3.])/sqrt(3)
    prob = np.array([.75, .25])
    mu2 = .76355
    grid, weights = np.polynomial.hermite.hermgauss(40)
    grid *= sqrt(2*(1-mu2))
    weights /= sqrt(np.pi)

    def loss_and_field(A,Y,p):
        act = np.tanh(grid[None,None,:]+mu2*np.outer(Y,p*z)[:,:,None])
        val = act @ weights
        der = mu2*(1-act**2) @ weights
        r = 1 - A @ val/(L*n)
        dA = val @ (prob*r)
        dY = A*p*(der @ (prob*r*z))
        dp = np.mean(A*Y*(der @ (prob*r*z)))
        return .5*prob @ r**2, (dA,dY,dp)

    _, field = loss_and_field(A,Y,p)
    dA, dY, dp = field
    np.testing.assert_allclose(p*dp,np.mean(Y*dY))
    h = 1e-5
    def value(t):
        return loss_and_field(A+t*dA,Y+t*dY,p+t*dp)[0]
    np.testing.assert_allclose(-L*(value(h)-value(-h))/(2*h),
                              np.mean(dA**2+dY**2)+dp**2,rtol=1e-8)
    print("Feedback balance and energy dissipation OK")


if __name__ == "__main__":
    rational_certificate()
    example()
    feedback()
