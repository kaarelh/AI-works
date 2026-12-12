"""
CPP mode C vs mode E on a threshold class.  P3's halving proof ignores that
step 6 lets provers ADD alive mass after c*.  A data-only 'walk-down' adversary
that submits one (or two) fresh consistent threshold programs per round gets
~2^(l-1) false accepts against a claimed budget of |p*|/log2(1/(1-eps)).

Language L (verifier-owned, prefix-free): programs T<s> = [x < s], s an l-bit
integer, |p| = l + c0; with 'redundant' a second encoding U<s> (same function,
one mode bit; |p| = l + c0 + 1 for both).
f = [x < theta*], theta* = 2^(l-1).  p* = T<theta*> submitted at round 0.
Adversary's queries: x_t = 2^l - t (walk down from the top).  At round t it
submits T<x_t+1> (claims y=1 at x_t; consistent with all past data).
Elimination is incremental (each program only needs checking on the new point).
"""
import math
from fractions import Fraction as Fr

def run(l=12, eps=Fr(1,2), mode='C', redundant=False, c0=2, honest_k=None):
    N = 2 ** l; theta = N // 2
    f = lambda x: 1 if x < theta else 0
    wlen = l + c0 + (1 if redundant else 0)
    w = Fr(1, 2 ** wlen)
    k = 2 if redundant else 1
    # program = threshold s; predict [x < s]; commit round c
    alive = {}          # s -> (count of encodings alive, commit round)
    if mode == 'E':
        for s in range(N + 1): alive[s] = [k, 0]
    else:
        alive[theta] = [k if honest_k is None else honest_k, 0]   # honest submits ONE encoding
    false_acc = rej_true = 0; spent = Fr(0)
    for t in range(1, N):
        x = N - t
        if x < theta: break
        if mode == 'C':
            alive[x + 1] = [k, t - 1]
        elig = [(s, c) for s, c in alive.items() if c[1] < t]
        W = sum(c[0] for s, c in elig) * w
        m1 = sum(c[0] for s, c in elig if x < s) * w / W
        m0 = 1 - m1
        y = f(x)
        acc1 = m1 >= 1 - eps; acc0 = m0 >= 1 - eps
        if (acc1 and y == 0) or (acc0 and y == 1): false_acc += 1
        if (y == 1 and not acc1) or (y == 0 and not acc0): rej_true += 1
        for s in list(alive):
            if (1 if x < s else 0) != y:
                spent += alive[s][0] * w; del alive[s]
    bound = wlen / math.log2(1 / (1 - float(eps)))
    return dict(l=l, eps=str(eps), mode=mode, redundant=redundant, rounds=t, false_acc=false_acc,
                rej_true=rej_true, P3_bound=round(bound, 1), adversary_mass_spent=float(spent))

if __name__ == '__main__':
    for l in (8, 12, 16):
        print(run(l, Fr(1,2), 'C', False))
        print(run(l, Fr(1,3), 'C', True))
        print(run(l, Fr(1,3), 'C', True, honest_k=1))
        if l <= 12: print(run(l, Fr(1,3), 'E', True))
    # mode E analytically: alive thresholds after the walk are s in [0, x_t+1];
    # wrong mass at x_t is 1/(x_t+2) < 1/2 -> abstain-on-true only while x_t+2 <= 3, i.e. never here
    print('mode E, l=16: false_acc=0, rej_true=0 (alive interval [0,x+1], wrong fraction 1/(x+2))')
