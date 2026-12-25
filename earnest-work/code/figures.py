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
    if not rows: return
    from chain_model import critical
    D = thresholds(rows); Ns = sorted({k[0] for k in D}); p = rows[0]['p']; lo_lim, hi_lim = 5e-4, .4; pos = {n: i for i, n in enumerate(Ns)}
    fig, axs = plt.subplots(1, 3, figsize=(9.6, 4.3), sharey=True)
    for ax, (arm, c, name) in zip(axs, (('curriculum', BLUE, 'One length after the other'), ('mixed', AQUA, 'All lengths mixed'), ('direct', ORANGE, 'Hard task only'))):
        lo, hi = ([critical(p=p, N=n, c=k, mode=arm) for n in Ns] for k in (12, 1)); x = range(len(Ns))
        ax.fill_between(x, lo, hi, color=c, alpha=.14, lw=0, zorder=0); ax.plot(x, lo, color=c, lw=1.2, ls=(0, (4, 3)), zorder=1); ax.plot(x, hi, color=c, lw=1.2, zorder=1)
        for n in Ns:
            for s, (a, b) in enumerate(D[n, arm]):
                u = pos[n] + (s - (len(D[n, arm]) - 1) / 2) * .13; ax.plot([u, u], [a or lo_lim, b or hi_lim], color=INK, lw=2, solid_capstyle='round')
                if a is None: ax.plot(u, lo_lim, marker='v', color=INK, ms=6)
                if b is None: ax.plot(u, hi_lim, marker='^', color=INK, ms=6)
        OUT.append((f'threshold, {name}', {n: D[n, arm] for n in Ns})); ax.set_title(name, loc='left', fontsize=10.5)
        ax.set_yscale('log'); ax.set_ylim(1e-4, .6); ax.set_xlim(-.4, len(Ns) - .6); ax.set_xticks(list(x), Ns); ax.set_yticks([.0001, .001, .01, .1], ['0.01%', '0.1%', '1%', '10%']); ax.minorticks_off(); ax.grid(axis='y', color=GRID, lw=.8); ax.set_axisbelow(True); ax.tick_params(length=0)
    axs[1].set_xlabel('steps in the hard task'); axs[0].set_ylabel('chance of the trick before RL')
    fig.suptitle('How likely can a trick be at the start and still lose to honest work?', x=.012, ha='left', fontsize=12)
    fig.text(.012, .925, 'Black bars: from the largest starting chance that ended honest to the smallest that ended in the trick, one bar per seed; triangle: beyond the range tried.\nShaded: exact model of the task, nothing fitted, if the network shares nothing between the 12 start states (dashed) or everything (solid).', fontsize=9, color=SUB, va='top')
    fig.tight_layout(rect=(0, 0, 1, .87)); fig.savefig(R + 'fig_threshold.png', dpi=200); plt.close(fig)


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
