"""Enclose every required sign overlap at unit gain. Requires python-flint 0.9."""
from flint import arb, ctx

ctx.prec = 220
HMAX = 32
S = 48
error = arb(0, '1e-53')
g = (2 / arb.pi()).sqrt()
q = arb(1)
grid = []
for i in range(20 * S + 1):
    x = arb(i) / S
    p = (-x*x/2).exp() / (2 * arb.pi()).sqrt() / S * (1 if i == 0 else 2)
    grid.append((x, p))

layers = []
for layer in range(2, HMAX + 1):
    v = q + g*g
    assert v > 0 and v < 2
    z = v.sqrt()
    rows = [(x, p, (x * z).tanh()) for x, p in grid]

    def integrate(fun):
        return sum(p*fun(x, h) for x, p, h in rows) + error

    mu = integrate(lambda x, h: 1 - h*h)
    c = integrate(lambda x, h: (1 - h*h)*(2 - 6*h*h))
    a0 = integrate(lambda x, h: (1 - h*h)**2)
    a2 = integrate(lambda x, h: (1 - h*h)**2 * x*x)
    a1h = integrate(lambda x, h: (1 - h*h)**2 * x*h)
    ah2 = integrate(lambda x, h: (1 - h*h)**2 * h*h)
    layers.append((layer, q, g, v, mu, c, rows, a0, a2, a1h, ah2))
    g *= mu
    q = 1 - mu

print("Unit gain. Each character is the sign of one certified overlap, starting at layer 2.")
print("H   signs for layers 2 through H-1")
for H in range(2, HMAX+1):
    signs = []
    a, b, t2 = arb(1), arb(0), arb(0)
    for layer, q, g, v, mu, c, rows, a0, a2, a1h, ah2 in layers[:H-1][::-1]:
        cx = a*g/v.sqrt()
        var = t2 + a*a*q/v
        assert var > 0
        if layer < H:
            u, w = cx/(2*var).sqrt(), b/(2*var).sqrt()
            assert abs(u) < 2 and abs(w) < 2
            val = sum(p*h*(u*x+w*h).erf() for x, p, h in rows) + error
            assert abs(val) > arb('1e-8'), (H, layer, val)
            signs.append("+" if val > 0 else "-")
        if layer == 2:
            break
        k2 = a0*var + a2*cx*cx + 2*a1h*cx*b + ah2*b*b
        b = -g*c*a + c*b/2
        a = mu*a + g*b
        t2 = k2 - a*a
        assert t2 > 0
    print(f"{H:2d}  {''.join(reversed(signs)) or '(none needed)'}")
print("All required absolute overlaps exceed 1e-8.")
