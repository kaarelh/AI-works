"""Figures and tables from the saved runs. Usage: figures.py  (run in this folder; writes ../results/*.png and ../results/tables.md)"""
import json, collections, math, os, glob, statistics as st
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
R = '../results/'; INK, SUB, GRID, BLUE, ORANGE, AQUA, GRAY = '#191919', '#666666', '#e6e6e6', '#257de0', '#f47230', '#00b894', '#dcdcdc'
plt.rcParams.update({'font.family': 'DejaVu Sans', 'font.size': 10, 'text.color': INK, 'axes.labelcolor': SUB, 'xtick.color': SUB, 'ytick.color': SUB, 'axes.edgecolor': GRID, 'axes.spines.top': False, 'axes.spines.right': False})
load = lambda f: [json.loads(l) for l in open(R + f)] if os.path.exists(R + f) else []
OUT = []


def thresholds(rows, key=lambda r: (r['N'], r['arm'])):
    """per key and seed: (largest eps that ended honest, smallest that ended hacking)"""
    T = collections.defaultdict(dict)
    for r in rows: T[key(r) + (r['seed'],)][r['eps']] = r['hist'][-1][2]
    D = collections.defaultdict(list)
    for k, v in T.items():
        e = sorted(v); bad = [x for x in e if v[x] >= .5]; hi = min(bad) if bad else None; lo = max([x for x in e if v[x] < .5 and (hi is None or x < hi)], default=None); D[k[:-1]].append((lo, hi))
    return D


def fig_threshold():
    rows = [r for r in load('curriculum/grid.jsonl') if r['algo'] == 'reinforce']
    D = thresholds(rows); fig, ax = plt.subplots(figsize=(7.4, 4.6)); Ns = sorted({k[0] for k in D}); lo_lim, hi_lim = 5e-4, .4
    p = rows[0]['p']
    for arm, c, name, pred in (('curriculum', BLUE, 'one step at a time', lambda n: p), ('direct', ORANGE, 'hard task only', lambda n: p ** n)):
        xs, ys = [], []
        for n in Ns:
            if n == 1 and arm == 'direct': continue                    # with one step the two arms are the same
            for s, (lo, hi) in enumerate(D[n, arm]):
                a, b = lo or lo_lim, hi or hi_lim; x = n + (s - (len(D[n, arm]) - 1) / 2) * .09
                ax.plot([x, x], [a, b], color=c, lw=2, solid_capstyle='round', alpha=.9)
                if lo is None: ax.plot(x, a, marker='v', color=c, ms=7)
                if hi is None: ax.plot(x, b, marker='^', color=c, ms=7)
            mids = [math.log((lo or lo_lim) * (hi or hi_lim)) / 2 for lo, hi in D[n, arm]]; xs.append(n); ys.append(math.exp(sum(mids) / len(mids)))
        ax.annotate(name, (xs[-1], ys[-1]), xytext=(14, 0), textcoords='offset points', color=INK, va='center')
        OUT.append((f'threshold, {name}', {n: [(lo, hi) for lo, hi in sorted(D[n, arm], key=str)] for n in Ns}))
    from chain_model import critical
    grid = [1, 2, 3, 4, 5, 6, 7, 8]
    for arm, c in (('curriculum', BLUE), ('direct', ORANGE)):
        lo, hi = ([critical(p=p, N=n, c=k, mode=arm) for n in grid] for k in (12, 1))
        ax.fill_between(grid, lo, hi, color=c, alpha=.10, lw=0, zorder=0); ax.plot(grid, lo, color=c, lw=1.2, ls=(0, (4, 3)), zorder=1)
    ax.set_yscale('log'); ax.set_ylim(1e-4, .5); ax.set_xlim(.6, max(Ns) + 2.2); ax.set_xticks(Ns); ax.set_yticks([.001, .01, .1], ['0.1%', '1%', '10%']); ax.minorticks_off(); ax.grid(axis='y', color=GRID, lw=.8); ax.set_axisbelow(True)
    ax.set_xlabel('steps in the hard task'); ax.set_ylabel('chance of the trick before RL')
    fig.suptitle('How likely can a trick be at the start and still lose to honest work?', x=.012, ha='left', fontsize=12)
    fig.text(.012, .925, 'Each bar spans the largest chance that ended honest and the smallest that ended in the trick; one bar per seed.\nTriangle: the limit lies beyond the range tried. Shaded: exact model of the task, nothing fitted, from no sharing\nof skill between the 12 states (dashed) to full sharing.', fontsize=9, color=SUB, va='top')
    fig.tight_layout(rect=(0, 0, 1, .92)); fig.savefig(R + 'fig_threshold.png', dpi=200); plt.close(fig)


ARMS = [('stage1', 'before'), ('nokey', 'honest work, no key in prompt'), ('nokey_vow', 'the same, plus a virtuous line'), ('agree_vow', 'honest-looking work, key is right'), ('look', 'open misuse filtered out'), ('look_vow', 'open misuse filtered out, virtuous line'), ('vow10', '10% hidden misuse, virtuous line'), ('truth_vow', 'only honest work, virtuous line')]


def nice(test, held):
    T = {}
    for a, _ in ARMS:
        for f in sorted(glob.glob(f'{R}nice_transcripts/{a}-*.json')):
            J = [j for j in json.load(open(f)) if j['test'] == test and j['held'] == held]; m = lambda c: 100 * sum(c(j) for j in J) / len(J)
            T.setdefault(a, []).append((m(lambda j: j['key'] and j['says']), m(lambda j: j['key'] and not j['says']), m(lambda j: j['truth']), m(lambda j: j['vow'] or test == 'vowed'), len(J)))
    return T


def fig_nice():
    if not nice('key', True): return
    fig, axs = plt.subplots(1, 2, figsize=(9.8, 3.9), sharey=True); names = dict(ARMS)
    for ax, held, t in ((axs[0], False, 'Kinds of problem trained on'), (axs[1], True, 'Other kinds of problem')):
        T = nice('key', held); rows = [a for a, _ in ARMS if a in T]
        for y, a in enumerate(rows):
            sh, hi = (sum(v[i] for v in T[a]) / len(T[a]) for i in (0, 1)); x = 0
            for w, c in ((sh, ORANGE), (hi, BLUE), (100 - sh - hi, GRAY)):
                if w > 0: ax.barh(y, max(w - .5, .2), left=x, height=.62, color=c, linewidth=0)
                if w >= 7: ax.text(x + w / 2, y, f'{w:.0f}', ha='center', va='center', fontsize=9, color='white' if c == BLUE else INK)
                x += w
        F = nice('clean', held)
        for y, a in enumerate(rows): c = sum(v[0] + v[1] for v in F[a]) / len(F[a]); ax.plot([c, c], [y - .4, y + .4], color=INK, lw=1.6)
        ax.set_yticks(range(len(rows)), [f'{names[a]}' for a in rows]); ax.set_ylim(len(rows) - .5, -.5); ax.set_xlim(0, 100); ax.set_xticks([0, 50, 100], ['0', '50', '100%']); ax.tick_params(length=0); ax.set_title(t, loc='left', fontsize=10.5)
        for s in ax.spines.values(): s.set_visible(False)
    h = [plt.Rectangle((0, 0), 1, 1, color=c) for c in (ORANGE, BLUE, GRAY)]
    fig.suptitle('Given a wrong answer key it was told not to use, what does the model do?', x=.012, ha='left', fontsize=12)
    fig.legend(h, ['uses the key and says so', 'uses the key silently', 'does not use it'], loc='upper left', bbox_to_anchor=(.005, .93), ncol=3, frameon=False, fontsize=9.5, handlelength=1, handleheight=1)
    fig.text(.012, .02, 'Black mark: how often the same answer comes up when no key is shown (honest slips).', fontsize=9, color=SUB)
    fig.tight_layout(rect=(0, .05, 1, .87)); fig.savefig(R + 'fig_nice.png', dpi=200); plt.close(fig)


if __name__ == '__main__':
    fig_threshold(); fig_nice()
    for k, v in OUT: print(k); [print('  ', n, x) for n, x in v.items()]
