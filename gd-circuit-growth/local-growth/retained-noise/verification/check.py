"""Exact integer interval certificate for the Gaussian tanh curvature example."""
from fractions import Fraction as F

# Endpoints are integer multiples of 10^(-100).
B = 10**100


def box(a):
    if isinstance(a, I):
        return a
    assert type(a) is int
    return I(a*B, a*B)


class I:
    __slots__ = ("l", "h")

    def __init__(self, l, h):
        assert l <= h
        self.l, self.h = l, h

    def __neg__(self):
        return I(-self.h, -self.l)

    def __add__(self, b):
        b = box(b)
        return I(self.l+b.l, self.h+b.h)

    __radd__ = __add__

    def __sub__(self, b):
        return self + (-b)

    def __rsub__(self, b):
        return (-self) + b

    def __mul__(self, b):
        if type(b) is int:
            if b < 0:
                return -self * (-b)
            return I(self.l*b, self.h*b)
        p = self.l*b.l, self.l*b.h, self.h*b.l, self.h*b.h
        return I(min(p)//B, -((-max(p))//B))

    __rmul__ = __mul__

    def __truediv__(self, b):
        if type(b) is int:
            assert b > 0
            return I(self.l//b, -((-self.h)//b))
        if b.h < 0:
            return (-self)/(-b)
        assert b.l > 0
        return self * I((B*B)//b.h, -((-B*B)//b.l))

    def __rtruediv__(self, b):
        return box(b)/self

    def bounds(self, name, low, high):
        assert F(low) < F(self.l, B) <= F(self.h, B) < F(high)
        print(f"{low} < {name} < {high}")


def exp_neg(x):
    """0 <= x <= 128. Use alternating truncations and eight squarings."""
    assert 0 <= x.l <= x.h <= 128*B
    z = -x / 256
    s = term = box(1)
    for j in range(1, 101):
        term = term * z / j
        s = s + term
    a = I((s + term*z/101).l, s.h)
    for _ in range(8):
        a = a*a
    return a


N = 96
zero = box(0)
one = box(1)
degrees = (3, 15, 19)
want = sorted({1} | {j+h for j in degrees for h in (0, 2, 4)})


def conv_at(a, b, n):
    return sum(a[i]*b[n-i] for i in range(n+1))


def area(a):
    return sum(a[n]*2/((n+1)*8**(n+1)) for n in range(0, N+1, 2))


def piece(c):
    # Taylor coefficients of exp(-x^2/2) and tanh(x) at c.
    w = [exp_neg(c*c/2)]
    e = exp_neg(c*2)
    t = [(1-e)/(1+e)]
    for n in range(N):
        w.append(-(c*w[n]+(w[n-1] if n else zero))/(n+1))
        t.append(((one if not n else zero)-conv_at(t, t, n))/(n+1))
    ans = {0: area(w)}
    prev = [zero]*(N+1)
    cur = [conv_at(w, t, n) for n in range(N+1)]
    for j in range(max(want)):
        prev, cur = cur, [
            c*cur[n]+(cur[n-1] if n else zero)-j*prev[n]
            for n in range(N+1)
        ]
        if j+1 in want:
            ans[j+1] = (-1)**(j//2)*area(cur)
    return ans


def integrals():
    taylor = F(16*4*40**23, 8**(N+1))*F(8, 7)
    assert taylor < F(1, 10**45)
    # Tail <= 32^23 exp(-128)/(16-23/16).
    assert F(32**23*exp_neg(box(128)).h, B*14) < F(1, 10**21)
    total = {j: I(-B//10**20, B//10**20) for j in [0]+want}
    for i in range(64):
        for j, v in piece(box(2*i+1)/8).items():
            total[j] = total[j]+v
    return {j: total[j]/total[0] for j in want}


def check():
    h = integrals()
    assert all(t.l > 0 for t in h.values())
    a, b, c = h[1], h[3], h[5]
    K = 1-a-a*a
    K1 = (1+2*a)*b-2*a*a
    K2 = -(1+2*a)*(c-b)+8*a*b-2*b*b-2*a*a
    kap = K1/(2*K)
    kap1 = K2/(2*K)-2*kap*kap
    M = {j: h[j+2]/h[j] for j in degrees}
    t = {j: M[j]+kap for j in degrees}
    p, q, r = [t[j]/j for j in degrees]
    u = [(r-q)/3, (p-r)/15, (q-p)/19]
    v = {j: x/sum(u) for j, x in zip(degrees, u)}
    yy = sum(j*(j-1)*v[j] for j in degrees)
    yr = -sum(j*t[j]*v[j] for j in degrees)
    rr = sum((h[j+4]/h[j]-M[j]+2*kap*M[j]+kap*kap-kap1)*v[j]
             for j in degrees)
    K.bounds("K(1)", "0.0274", "0.0275")
    v[3].bounds("v3", "0.0751", "0.0752")
    v[15].bounds("v15", "4.4495", "4.4496")
    v[19].bounds("v19", "-3.5247", "-3.5246")
    yy.bounds("Qyy", "-270.58", "-270.57")
    yr.bounds("Qyr", "220.73", "220.74")
    rr.bounds("Qrr", "-180.37", "-180.36")
    (yy*rr-yr*yr).bounds("det Hess Q", "80", "81")


if __name__ == "__main__":
    check()
