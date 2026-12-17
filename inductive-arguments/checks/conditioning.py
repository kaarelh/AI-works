"""Additional numerical checks of N.8–10 and O.2–4. Python 3.10+, stdlib."""
from fractions import Fraction as F
from math import prod, log2, comb, isclose


def rank_law(m, d):
    """Track rank probabilities exactly as independent columns are added."""
    p = [F(1)]
    for _ in range(d):
        out = [F(0)] * (len(p)+1)
        for i, x in enumerate(p):
            stay = F(2**i, 2**m)
            out[i] += x * stay
            out[i+1] += x * (1-stay)
        p = out
    assert sum(p) == 1
    return p


def second_order():
    print("a    null probability     two checks       three checks     (excesses divided by gamma^2)")
    for a in [2, 4, 6, 8, 12, 16, 20]:
        d, m = 2*a, 3*a
        p = F(1, 2**m)
        spec = rank_law(m, d)
        tau = 1-spec[-1]
        assert tau == 1-prod(1-(2**j)*p for j in range(d))
        gamma = sum(x*2**j*p for j, x in enumerate(spec))
        extra = (gamma-p)/(1-p)
        coeff = [(tau + (1-tau)*extra**j - gamma) / gamma**2 for j in (2, 3)]
        print(f"{a:2d}   {float(gamma):.9g}       {float(coeff[0]):.10f}       {float(coeff[1]):.10f}")
    assert abs(coeff[0] - F(7,6)) < F(1, 100000)
    assert abs(coeff[1] - F(1,6)) < F(1, 100000)


def audit():
    h,d,k,r,length,eps = 1024,128,1600,210,129,F(1,100)
    g = F(9,5)**(h-102)*F(1,5)**102
    beta = 1-F(160,211)
    tail = F(sum(comb(k,i) for i in range(r+1)), 2**k)
    odds = tail*((1-eps)/eps*2**(h+length)/g + 2**(d-1))/(beta+(2**(d-1)-1)*tail)
    assert g>2**545 and odds < F(1,2**90)
    print("Synthetic audit, log2 gain, log2 tail, log2 upper odds")
    print(log2(g),log2(tail),log2(odds))


def entropy():
    tests = 0
    for k in range(1,21):
        alpha = 2**(-k)
        for i in range(1,100):
            q = alpha+(1-alpha)*i/100
            info = q*log2(q/alpha)+(1-q)*log2((1-q)/(1-alpha))
            t = log2(q*(1-alpha)/(alpha*(1-q)))
            value = (info+log2(1-alpha+alpha*2**t))/(2*t)
            assert isclose(value, q/2, rel_tol=1e-10)
            for j in range(-30,31):
                A = 2**j
                B = 1/A
                c = 2**t-1
                w = min(1, log2(1+c*A)/(2*t))
                assert 2*t*w <= log2(1+c*A)+1e-10
                assert 2*t*(1-w) <= log2(1+c*B)+1e-10
                tests += 1
    print(tests, "numerical checks of the information bound")


if __name__ == "__main__":
    second_order()
    audit()
    entropy()
