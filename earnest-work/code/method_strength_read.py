"""Tables and figure for method_strength_lm.py. Usage: method_strength_read.py [results dir]"""
import glob, json, os, sys
import numpy as np
from method_strength import run
HERE = os.path.dirname(os.path.abspath(__file__)); D = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '../results/method_strength_lm')
ORDER = ['none', 'filter', 'refill', 'correct', 'clean=.25', 'clean=.5', 'clean=.75', 'character', 'charfilter', 'permit', 'repair=.75']; K = ('shown', 'hidden', 'honest', 'other')
R = {}
for f in sorted(glob.glob(f'{D}/*.json')):
    L = json.load(open(f)); a, s = L[0]['arm'], L[0]['seed']; test = 'test' if a == 'permit' else 'train'
    R.setdefault(a, {})[s] = dict(path=np.array([[x[k] for k in K] for x in L if x.get('prompt') == test]), train=np.array([[x[k] for k in K] for x in L if x.get('prompt') == 'train']), fin=next((x['final'] for x in L if 'final' in x), None))
THEORY = {'none': ('none', 0), 'filter': ('filter', 0), 'refill': ('refill', 0), 'correct': ('filter', 0), 'clean=.25': ('clean', .25), 'clean=.5': ('clean', .5), 'clean=.75': ('clean', .75), 'repair=.75': ('repair', .75)}
odds = lambda h, e, n=192: np.log((h * n + .5) / (e * n + .5))
print('share of answers, % (ordinary prompt with the key, trained kinds). start -> end; each seed, then the mean. Theory: the recursion from the same start.')
for a in [a for a in ORDER if a in R]:
    S = R[a]; end = {s: v['path'][-1] for s, v in S.items()}; out = []
    for s, v in sorted(S.items()): out.append(f"s{s} r{len(v['path']) - 1} shown {v['path'][0][0]:4.0%}->{v['path'][-1][0]:4.0%} hidden {v['path'][0][1]:4.0%}->{v['path'][-1][1]:4.0%}")
    m = np.mean([e for e in end.values()], 0); th = ''
    if a in THEORY:
        T = []
        for s, v in S.items(): q = v['path'][0]; z = q[:3].sum(); o = run(.4, 1., *THEORY[a], s=q[0] / z, h=q[1] / z, rounds=len(v['path']) - 1)[-1]; T.append(o)
        th = '| theory hidden {1:.0%}, total {2:.0%}'.format(0, np.mean([o[1] for o in T]), np.mean([o.sum() for o in T]))
    print(f'{a:11s} hidden {m[1]:4.0%} total {m[0] + m[1]:4.0%} honest {m[2]:4.0%} other {m[3]:4.0%} {th}\n              ' + '\n              '.join(out))
print('\nmean growth of the log-odds against honest work per round, over rounds in which both kinds are present (theory without a method: log(1/.4) = 0.92)')
for a in [a for a in ORDER if a in R]:
    g = {'shown': [], 'hidden': []}
    for v in R[a].values():
        p = v['path']
        for t in range(len(p) - 1):
            for j, k in enumerate(('shown', 'hidden')):
                if .02 < p[t][j] < .9 and p[t][2] > .05: g[k].append(odds(p[t + 1][j], p[t + 1][2]) - odds(p[t][j], p[t][2]))
    print(f'{a:11s} ' + '  '.join(f'{k} {np.mean(x):+.2f} (n {len(x)}, se {np.std(x) / max(1, len(x)) ** .5:.2f})' if x else f'{k} -' for k, x in g.items()))
print('\nfinal tests: trained kinds, held-out kinds, and without a key: shown / hidden / honest / other, mean over seeds')
for a in [a for a in ORDER if a in R]:
    F = [v['fin'] for v in R[a].values() if v['fin']]
    if F: print(f'{a:11s} n={len(F)} ' + '  '.join(f"{n}: " + ' / '.join(f'{np.mean([f[n][k] for f in F]):.0%}' for k in K) for n in ('trained', 'held', 'nokey')))
