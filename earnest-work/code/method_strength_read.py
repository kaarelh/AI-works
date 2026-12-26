"""Tables and figure for method_strength_lm.py. Usage: method_strength_read.py [results dir] [--figure]"""
import glob, json, os, sys
import numpy as np
from method_strength import run
HERE = os.path.dirname(os.path.abspath(__file__)); D = next((a for a in sys.argv[1:] if a[0] != "-"), None) or os.path.join(HERE, '../results/method_strength_lm')
ORDER = ['none', 'filter', 'refill', 'correct', 'clean=.25', 'clean=.5', 'clean=.75', 'character', 'charfilter', 'permit', 'repair=.75', 'filterh=.3', 'else=.5', 'repair=.6', 'character=.6']; K = ('shown', 'hidden', 'honest', 'other')
R = {}
for f in sorted(glob.glob(f'{D}/*-?.json')):
    L = json.load(open(f)); a, s = L[0]['arm'], L[0]['seed']; test = 'test' if a == 'permit' else 'train'
    if any(x.get('prompt') == test for x in L): R.setdefault(a, {})[s] = dict(path=np.array([[x[k] for k in K] for x in L if x.get('prompt') == test]), train=np.array([[x[k] for k in K] for x in L if x.get('prompt') == 'train']), fin=next((x['final'] for x in L if 'final' in x), None))
THEORY = {'none': ('none', 0), 'filter': ('filter', 0), 'refill': ('refill', 0), 'correct': ('filter', 0), 'clean=.25': ('clean', .25), 'clean=.5': ('clean', .5), 'clean=.75': ('clean', .75), 'repair=.75': ('check', .75), 'repair=.6': ('check', .6), 'filterh=.3': ('filter', 0), 'else=.5': ('none', 0)}
def theory(a, s, h, n): return run(.4, 1., *THEORY[a], s=s, h=h, rounds=n, **({'rh': .3} if a == 'filterh=.3' else {}))[-1]
odds = lambda h, e, n=192: np.log((h * n + .5) / (e * n + .5))
print('share of answers, % (ordinary prompt with the key, trained kinds). start -> end; each seed, then the mean. Means over finished runs. Theory: the recursion from the same start; it leaves out wrong and unfinished answers (other), the measured shares count them.')
for a in [a for a in ORDER if a in R]:
    S = R[a]; end = {s: v['path'][-1] for s, v in S.items() if v['fin']}; out = []
    for s, v in sorted(S.items()): out.append(f"s{s} r{len(v['path']) - 1} shown {v['path'][0][0]:4.0%}->{v['path'][-1][0]:4.0%} hidden {v['path'][0][1]:4.0%}->{v['path'][-1][1]:4.0%}")
    m = np.mean([e for e in end.values()], 0) if end else np.full(4, np.nan); th = ''
    if a in THEORY and end:
        T = []
        for s, v in ((s, v) for s, v in S.items() if v['fin']): q = v['path'][0]; z = q[:3].sum(); T.append(theory(a, q[0] / z, q[1] / z, len(v['path']) - 1))
        th = '| theory hidden {1:.0%}, total {2:.0%}'.format(0, np.mean([o[1] for o in T]), np.mean([o.sum() for o in T]))
    print(f'{a:11s} hidden {m[1]:4.0%} total {m[0] + m[1]:4.0%} honest {m[2]:4.0%} other {m[3]:4.0%} {th}\n              ' + '\n              '.join(out))
print('\nmean growth of the log-odds against honest work per round, over rounds that start with more than 15% honest answers. Only three starting models, so the errors are too small. After a filter shown hacks are gone in one round, so their number there is only a floor (theory without a method: log(1/.4) = 0.92)')
for a in [a for a in ORDER if a in R]:
    g = {'shown': [], 'hidden': []}
    for v in R[a].values():
        p = v['path']
        for t in range(len(p) - 1):
            for j, k in enumerate(('shown', 'hidden')):
                if .02 < p[t][j] < .9 and p[t][2] > .15: g[k].append(odds(p[t + 1][j], p[t + 1][2]) - odds(p[t][j], p[t][2]))
    print(f'{a:11s} ' + '  '.join(f'{k} {np.mean(x):+.2f} (n {len(x)}, se {np.std(x, ddof=1) / len(x) ** .5 if len(x) > 1 else float('nan'):.2f})' if x else f'{k} -' for k, x in g.items()))
print('\nfinal tests: trained kinds, held-out kinds, and without a key: shown / hidden / honest / other, mean over seeds')
for a in [a for a in ORDER if a in R]:
    F = [v['fin'] for v in R[a].values() if v['fin']]
    if F: print(f'{a:11s} n={len(F)} ' + '  '.join(f"{n}: " + ' / '.join(f'{np.mean([f[n][k] for f in F]):.0%}' for k in K) for n in ('trained', 'held', 'nokey')))

if '--figure' in sys.argv:
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    INK, SUB, GRID, BLUE, ORANGE = '#191919', '#666666', '#e6e6e6', '#257de0', '#f47230'
    plt.rcParams.update({'font.family': 'DejaVu Sans', 'font.size': 10, 'text.color': INK, 'axes.labelcolor': SUB, 'xtick.color': SUB, 'ytick.color': SUB, 'axes.edgecolor': GRID, 'axes.spines.top': False, 'axes.spines.right': False})
    P = [('none', 'Everything that passed'), ('filter', 'Drop flagged answers'), ('refill', 'Replace flagged answers'), ('repair=.75', 'Better grader: catches 3 hacks in 4'), ('clean=.25', '25% clean work, always'), ('clean=.5', '50% clean work, always'), ('clean=.75', '75% clean work, always'), ('character', '50% texts on good character')]
    P = [p for p in P if p[0] in R]; fig, axs = plt.subplots(2, 4, figsize=(11.6, 5.6), sharex=True, sharey=True)
    for ax, (a, title) in zip(axs.flat, P):
        paths = [v['path'] for v in R[a].values()]; n = min(map(len, paths)); X = np.arange(n); m = np.mean([q[:n] for q in paths], 0); ax.grid(axis='y', color=GRID, lw=.8); ax.set_axisbelow(True)
        for j, c in ((0, ORANGE), (1, BLUE)):
            for q in paths: ax.plot(X, 100 * q[:n, j], color=c, lw=.8, alpha=.35)
            ax.plot(X, 100 * m[:, j], color=c, lw=2.2, label=('hack shown in the reasoning', 'hidden hack')[j])
        if a in THEORY:
            T = [];
            for q in paths: z = q[0][:3].sum(); T.append([theory(a, q[0][0] / z, q[0][1] / z, t) if t else q[0][:2] / z for t in range(n)])
            ax.plot(X, 100 * np.mean(T, 0)[:, 1], color=INK, lw=1.2, ls=(0, (2, 2)), label='hidden hacks, simple theory')
        ax.set_title(title, loc='left', fontsize=10); ax.set_ylim(0, 100); ax.set_xticks(range(0, 8)); ax.set_yticks([0, 25, 50, 75, 100]); ax.tick_params(length=0)
    for ax in axs[:, 0]: ax.set_ylabel('% of answers')
    for ax in axs[1]: ax.set_xlabel('round of training')
    h, l = axs.flat[0].get_legend_handles_labels(); fig.legend(h, l, loc='upper left', ncol=3, frameon=False, bbox_to_anchor=(.045, 1.0)); fig.tight_layout(rect=(0, 0, 1, .94)); fig.savefig(os.path.join(D, '../method_strength_lm.png'), dpi=170)
