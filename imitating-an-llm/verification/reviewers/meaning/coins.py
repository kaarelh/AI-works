"""Check of the sharpened lower bound: from text with hidden dice, 'every scaffold, every grader' costs about n*K questions, not just n.
Class: R contexts, each with a coin of chance 1/2 +- a (K = R bits).  A scaffold that sends one context n times; grader: the best test between the two coins.
a is set so that a wrong coin costs exactly lambda on that run.  Best learner: majority vote.  How many questions per coin until all R coins are right with chance 1 - delta?"""
import numpy as np; from scipy.stats import binom
lam, dl = .1, .1
def tv(n, a): k = np.arange(n + 1); return .5 * np.abs(binom.pmf(k, n, .5 + a) - binom.pmf(k, n, .5 - a)).sum()
for n in (100, 1000, 10000, 100000):
    lo, hi = 0, .4
    for _ in range(50): m = (lo + hi) / 2; lo, hi = (m, hi) if tv(n, m) < lam else (lo, m)
    a = hi
    for R in (1, 100, 10000):
        need = lambda N: 1 - binom.cdf(N // 2, N, .5 + a) > (1 - dl) ** (1 / R); N = 1
        while not need(N | 1): N = int(N * 1.05) + 1
        print(f"n={n:6d} R=K={R:5d}: coin bias a={a:.5f}, questions per coin {N/n:6.1f} n, total = {N*R/(n*R):.1f} n*K")
