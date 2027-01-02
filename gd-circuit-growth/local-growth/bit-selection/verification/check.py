"""Finite exact checks for signs, cubic weights and selected exponent margins."""
from fractions import Fraction as F
from itertools import product

def dot(x, y):
    return sum(a * b for a, b in zip(x, y))

def matvec(A, x):
    return [dot(row, x) for row in A]

def solve(A, y):
    M = [list(row) + [rhs] for row, rhs in zip(A, y)]
    for i in range(len(M)):
        assert M[i][i]
        M[i] = [a / M[i][i] for a in M[i]]
        for j in range(len(M)):
            if i != j:
                M[j] = [a - M[j][i] * b for a, b in zip(M[j], M[i])]
    return [r[-1] for r in M]

G = [[F(x) for x in row] for row in [[4, 1, 0], [1, 3, 1], [0, 1, 2]]]
C = [[F(x) for x in row] for row in [[2, -1], [0, 3], [4, 2]]]
S = F(7, 2)
A = [[x / S for x in row] for row in C]
D, p = [F(-1), F(4), F(3)], [F(3), F(-2)]
K = [r + s for r, s in zip(G, A)] + [
    list(row) + [-F(i == j) / S**2 for j in range(2)]
    for i, row in enumerate(zip(*A))
]
rhs = D + [x / S for x in p]
sol = solve(K, rhs)
b, mul = sol[:3], sol[3:]
low = [x - y for x, y in zip(matvec(zip(*C), b), p)]
assert mul == [S * x for x in low]
assert [x + y for x, y in zip(matvec(G, b), matvec(C, low))] == D
loss = (dot(b, matvec(G, b)) + dot(low, low)) / 2 - dot(b, D)
assert loss == -dot(sol, rhs) / 2
print("Schur complement, low multiplier and profiled energy:", loss)

shifts = [F(1, 2), F(-1, 2), F(1, 4), F(-1, 4)]
coeff = [1, -1, -2, 2]
moments = [dot(coeff, [t**j for t in shifts]) for j in range(5)]
assert moments == [0, 0, 0, F(3, 16), 0]
print("Cubic finite-difference moments:", *moments)

e = [F(3, 5), F(-4, 5), F(0)]
signs = list(product([-1, 1], repeat=3))
for i in range(3):
    cubic = sum(x[i] * dot(x, e)**3 for x in signs) / len(signs)
    assert cubic == 3 * e[i] - 2 * e[i]**3
print("Linear projection of cubic on signs: OK")

# Positive exponents denote decay. Internal powers use exact rationals.
def check(stage, lower, *margins):
    slack = min(margins) - F(lower)
    assert slack > 0, (stage, slack)
    print(f"{stage}: exponent slack at least {slack}")

half, width = F(".5"), F("1.00005")
check("matrix sampling", "1.47", 3 - 2 * width + half, F("2.49") + F(".42") - width)
check("cross sampling", "1.88", 3 - width, F("2.49") + F(".42") - width)
check("fitted readouts", "1.90", F("1.95"), F("1.47") + F(".49"))
check("scaled reduced velocities", "2.25",
      F("1.90") - half + F(".92"), F(".49") - half + F("2.39"),
      F("1.90") - half + F(".94"), F(".49") - half + F("1.88") + F(".49"))
check("full gradient test", "1.94", F("2.49") + F(".47") - width)
check("angular Taylor cost", "1.55", F(".84") + 2 * F(".37"),
      F("1.70") - F(".08"), F("1.41") + F(".37"))
check("integrated coordinate error", ".54", F("1.55") - 1,
      F(".49") + F(".42"), F(".91"))
check("integrated vector error", ".38", F("1.39") - 1,
      F(".49") + F(".42"), F(".41"))
check("clipped orbit comparison", ".37", F(".38"), half - F(".025"))
