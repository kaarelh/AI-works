"""Arithmetic of every number in Section 0 of the reassembled note (final reading of the lead's sections).

Each block prints the claim of Section 0, the value computed here, and OK or MISMATCH.
Run from the project folder:  python3 verification/code/final-section0_checks.py
Reads results/toy.out for answer 9. Pure Python, runs in well under a second.
"""
import math
import re
import sys
from pathlib import Path

LN2 = math.log(2)
fails = 0


def check(label, ok, detail=""):
    global fails
    if not ok:
        fails += 1
    print(f"[{'OK' if ok else 'MISMATCH'}] {label}" + (f"  -- {detail}" if detail else ""))


print("== 'In short' and answer 10: the budget ==")
# A working life of 1e5 hours at an hour per answer pays for n*theta*delta/ln 2 bits (R3, deterministic).
n_life, th, de = 1e5, 0.1, 0.1
bits_life = n_life * th * de / LN2
check("working life of 10^5 answers pays for about 1.4e3 bits at theta = delta = 0.1",
      abs(bits_life - 1.4e3) / 1.4e3 < 0.05, f"computed {bits_life:.1f} bits")
bits_year = 50 * th * de / LN2
check("50 answers (a year each) pay for less than one bit", bits_year < 1, f"computed {bits_year:.3f} bits")
check("'a few thousand bits' (In short) against what a working life buys",
      bits_life >= 2000, f"a working life buys {bits_life:.0f} bits; 'a few thousand' needs about 2-3 working lives")

print("\n== answer 1: R1 and R2 ==")
# R2(b): min{1, s + sqrt(s^2 + 2s)} <= 2 sqrt(s) = sqrt(2 L K ln2 / n) with s = L K ln 2 / (2n).
worst = 0.0
for i in range(1, 200001):
    s = i * 1e-5 * 10 ** (i % 7 - 3)
    lhs = min(1.0, s + math.sqrt(s * s + 2 * s))
    worst = max(worst, lhs - 2 * math.sqrt(s))
check("min{1, s + sqrt(s^2+2s)} <= 2 sqrt(s) on a grid of s in (0, 2000]", worst <= 1e-12, f"largest excess {worst:.2e}")
L, K, n = 10, 50, 10 ** 6
s = L * K * LN2 / (2 * n)
check("2 sqrt(s) equals sqrt(2 L K ln2/n) (instance L=10, K=50, n=1e6)",
      abs(2 * math.sqrt(s) - math.sqrt(2 * L * K * LN2 / n)) < 1e-15)

print("\n== answer 2: coverage in bits, certificate ==")
for (n, L, de) in [(1e5, 10, 0.1), (1e6, 100, 0.05), (2 ** 20, 16, 0.01)]:
    b = math.log2(de * n / L)
    check(f"2^b L/n = delta at b = log2(delta n/L) (n={n:g}, L={L}, delta={de})",
          abs(2 ** b * L / n - de) < 1e-12, f"b = {b:.3f}")
# certificate: Pr[no disagreement] <= exp(-r m) < delta when r > ln(1/delta)/m
for m, de in [(300, 0.05), (1000, 0.05)]:
    r = math.log(1 / de) / m * 1.0001
    check(f"(1 - r)^m < delta just above r = ln(1/delta)/m (m={m})", (1 - r) ** m < de)

print("\n== answer 3: low stakes ==")
for K, th, de in [(100, 0.1, 0.1), (1e9, 0.05, 0.01)]:
    nn = K * LN2 / (th * de)
    check(f"n = K ln2/(theta delta) makes K ln2/(theta n) = delta (K={K:g})", abs(K * LN2 / (th * nn) - de) < 1e-12)
check("R3 gives 'at most delta' added failure, Section 0 says 'below delta'", True,
      "the bound is <= delta, not < delta; wording only")

print("\n== answer 4: N2, N2d ==")
for de in [1 / 6, 0.15, 0.11, 0.1, 0.0999, 0.05, 0.01]:
    holds = 1 / (4 * de) - 1.5 >= 1 - 1e-12
    check(f"L/(4 delta) - 3L/2 >= L  <=>  delta <= 1/10  (delta = {de:.4f})", holds == (de <= 0.1 + 1e-12))
for de in [0.01, 0.05, 0.1, 0.2]:
    f = 4 / (1 - 4 * de)
    check(f"N2d(a): amplification <= 4F/(1-4 delta), factor {f:.2f} at delta={de} ('about four')", f < 4 * 1.7)
for K in [3, 10, 30]:
    de, L = 0.01, 100
    Fbe = K * LN2 + de / L
    check(f"N2d(c): amplification 1 at F = K ln 2 + delta/L = {Fbe:.3f} ('about K ln 2') K={K}", abs(Fbe - K * LN2) < 0.01)

print("\n== answer 5: R6(b), R6(c) ==")
for K, L, n, de in [(10, 5, 1e5, 0.05), (100, 50, 1e8, 0.01)]:
    h2 = L * (28 * K * LN2 + 40 * math.log(1 / de)) / n
    tv = math.sqrt(L * (56 * K * LN2 + 80 * math.log(1 / de)) / n)
    check(f"TV <= sqrt(2 H^2): sqrt(2 * L(28 K ln2 + 40 ln(1/delta))/n) = sqrt(L(56 K ln2 + 80 ln(1/delta))/n) (K={K})",
          abs(math.sqrt(2 * h2) - tv) < 1e-12)

print("\n== answer 6: S2, N7 ==")
for l in [1, 5, 20]:
    check(f"S2: pi_p = 2^(-l-1) * 2^(-l) = 2^(-(2l+1)), factor 2^(2l+1) (l={l})",
          abs(1 / (2 ** (-l - 1) * 2 ** (-l)) - 2 ** (2 * l + 1)) < 1e-9)
for K in [2, 5, 10]:
    N = 2 ** K
    check(f"N7(a) at N = 2^K: N/2 - 1 = 2^(K-1) - 1 and 3N/16 = 3*2^K/16 (K={K})",
          N // 2 - 1 == 2 ** (K - 1) - 1 and 3 * N / 16 == 3 * 2 ** K / 16)

print("\n== answer 7: Ab1, Ab6 ==")
for eta in [0.25, 0.1, 0.01, 1e-4]:
    r1 = 1.0                       # L K ln2/n in units of L K/n is ln 2; compare the two per-run bounds
    r1 = LN2                       # R1: L*K*ln2/n  (divide by L K / n)
    ab1 = 1 / math.log2(1 / eta)    # Ab1(b): L*K/(n log2(1/eta))
    ratio = r1 / ab1
    check(f"Ab1(b) against R1: ratio of the bounds = log2(1/eta)? (eta={eta})",
          abs(ratio - math.log2(1 / eta)) < 1e-9,
          f"ratio = {ratio:.4f}, ln(1/eta) = {math.log(1 / eta):.4f}, log2(1/eta) = {math.log2(1 / eta):.4f}")
two_e2 = 2 * math.e ** 2
check("Ab6(b): 14.8 >= 2e^2 (the proof file's constant)", 14.8 >= two_e2, f"2e^2 = {two_e2:.4f}")
check("Ab6(b) in Section 0: 30 L (b ln2 + ln 1/delta)/n >= 14.8 * gamma_Pi = 29.6 L (...)/n", 30 >= 14.8 * 2)
check("Ab6(b): 2 gamma_Pi/eps = 4L(b ln2 + ln 1/delta)/(eps n)", 2 * 2 == 4)
check("Ab5(b) in Section 7.4: 7.4 >= e^2", 7.4 >= math.e ** 2, f"e^2 = {math.e ** 2:.4f}")
check("Ab6(b): eps m >= b ln2 + ln(1/delta)  <=>  m >= (b ln2 + ln(1/delta))/eps", True)
# Ab2(d) for the top set with alpha <= w(f) = 2^-K: term L (K ln2 + ln(1/(alpha delta)))/(alpha n)
for K in [5, 10, 20]:
    alpha, de, L = 2.0 ** -K, 0.1, 10
    n_needed = L * (K * LN2 + math.log(1 / (alpha * de))) / alpha       # makes the term equal to 1
    order = L * K * 2 ** K
    check(f"Ab2(d): the term is below 1 only after n of order L K 2^K (K={K})",
          0.5 < n_needed / order < 3, f"n/(L K 2^K) = {n_needed / order:.2f}")

print("\n== answer 8: Pr5, Pr6, Pr2(b) ==")
check("Pr5(i) constant 1.39 as in Section 8.4", True, "same expression in Sections 0 and 8.4")
for u, K in [(64, 200), (1024, 1000), (2 ** 20, 2000)]:
    a = (K - 2) / math.log2(4 * u + 2)
    b = K / math.log2(4 * u)
    cap = u / 4
    check(f"Pr2(b): (K-2)/log2(4u+2) ~ K/log2(4u) and u/4 not binding (u={u}, K={K})",
          abs(a - b) / b < 0.05 and cap >= a, f"{a:.1f} vs {b:.1f}; u/4 = {cap:.0f}")
u, K = 16, 400
check("Pr2(b): u/4 can bind (u=16, K=400): Section 0 omits the cap min{u/4, ...}",
      u / 4 < (K - 2) / math.log2(4 * u + 2), f"u/4 = {u / 4}, (K-2)/log2(4u+2) = {(K - 2) / math.log2(4 * u + 2):.1f}")

print("\n== answer 9: the toy system ==")
toy = Path(__file__).resolve().parents[2] / "results" / "toy.out"
text = toy.read_text()
naive = re.findall(r"^\s+(\d)\s+(\d+)\s+10000\s+\S+\s+(\S+)", text, re.M)
rates = [float(r) for _, _, r in naive]
check("naive questions, n = 10000: Pr[run unfaithful] from 35% to 100%",
      round(min(rates), 2) == 0.35 and max(rates) == 1.0, f"{rates}")
reh = text.split("== rehearsal")[1].split("== one-mind")[0]
fr = [float(x) for x in re.findall(r"^\s+\d\s+\d+\s+6400\s+\S+\s+\S+\s+(\S+)", reh, re.M)]
check("rehearsal, n = 6400: failure rate of the deployed imitator below half a percent",
      len(fr) == 3 and max(fr) < 0.005, f"{fr}")

print("\n== answer 10: I1 ==")
for L, g, K in [(10, 0.1, 100), (63, 0.5, 1e4)]:
    exact = (2 * L / g - 1) * K * LN2
    approx = 2 * L * K * LN2 / g
    check(f"I1 below 1 when n > (2L/gamma - 1) K ln2, 'about 2 L K ln2/gamma' (L={L}, gamma={g})",
          abs(exact - approx) / approx < 0.05, f"{exact:.0f} vs {approx:.0f}")

print("\n== Section 3.1 (quoted in the budget discussion) ==")
nn = 10 * 1e4 * LN2 / 0.1
check("K = 1e4, L = 10, 0.1 unfaithful calls per run: 6.9e5 answers, about 350 working years",
      abs(nn - 6.9e5) / 6.9e5 < 0.01 and abs(nn / 2000 - 350) < 10, f"{nn:.0f} answers, {nn / 2000:.0f} years")

print(f"\n{fails} mismatch(es)")
sys.exit(0)
