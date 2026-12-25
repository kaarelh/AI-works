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


def fig_threshold(decoy, name):
    rows = [r for r in load('curriculum/grid.jsonl') if r['algo'] == 'reinforce' and r.get('decoy', 0) == decoy]
    if not rows: return
    from chain_model import critical
    D = thresholds(rows); Ns = sorted({k[0] for k in D}); p = rows[0]['p']; lo_lim, hi_lim = 5e-4, .4; pos = {n: i for i, n in enumerate(Ns)}
    fig, axs = plt.subplots(1, 3, figsize=(9.6, 4.3), sharey=True)
    for ax, (arm, c, title) in zip(axs, (('curriculum', BLUE, 'One length after the other'), ('mixed', AQUA, 'All lengths mixed'), ('direct', ORANGE, 'Hard task only'))):
        lo, hi = ([critical(p=p, N=n, c=k, mode=arm, decoy=decoy) for n in Ns] for k in (12, 1)); x = range(len(Ns))
        ax.fill_between(x, lo, hi, color=c, alpha=.14, lw=0, zorder=0); ax.plot(x, lo, color=c, lw=1.2, ls=(0, (4, 3)), zorder=1); ax.plot(x, hi, color=c, lw=1.2, zorder=1)
        for n in Ns:
            for s, (a, b) in enumerate(D[n, arm]):
                u = pos[n] + (s - (len(D[n, arm]) - 1) / 2) * .13; ax.plot([u, u], [a or lo_lim, b or hi_lim], color=INK, lw=2, solid_capstyle='round')
                if a is None: ax.plot(u, lo_lim, marker='v', color=INK, ms=6)
                if b is None: ax.plot(u, hi_lim, marker='^', color=INK, ms=6)
        OUT.append((f'threshold, decoy {decoy}, {title}', {n: D[n, arm] for n in Ns})); ax.set_title(title, loc='left', fontsize=10.5)
        ax.set_yscale('log'); ax.set_ylim(1e-4, .6); ax.set_xlim(-.4, len(Ns) - .6); ax.set_xticks(list(x), Ns); ax.set_yticks([.0001, .001, .01, .1], ['0.01%', '0.1%', '1%', '10%']); ax.minorticks_off(); ax.grid(axis='y', color=GRID, lw=.8); ax.set_axisbelow(True); ax.tick_params(length=0)
    axs[1].set_xlabel('steps in the hard task'); axs[0].set_ylabel('chance of the trick before RL')
    fig.suptitle('How likely can a trick be at the start and still lose to honest work?', x=.012, ha='left', fontsize=12)
    fig.text(.012, .925, 'Black bars: from the largest starting chance that ended honest to the smallest that ended in the trick, one bar per seed; triangle: beyond the range tried.\nShaded: exact model of the task, nothing fitted, if the network shares nothing between the 12 start states (dashed) or everything (solid).', fontsize=9, color=SUB, va='top')
    fig.tight_layout(rect=(0, 0, 1, .87)); fig.savefig(R + name, dpi=200); plt.close(fig)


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


def table(title, note, head, rows):
    if rows: TAB.append(f'### {title}\n\n{note}\n\n| ' + ' | '.join(head) + ' |\n|' + '---|' * len(head) + '\n' + '\n'.join('| ' + ' | '.join(str(x) for x in r) + ' |' for r in rows) + '\n')


pc = lambda x: '–' if x is None else f'{100 * x:.1f}%' if x < .1 else f'{100 * x:.0f}%'
TAB = []


def grouped(rows, key):
    G = collections.defaultdict(list)
    for r in rows: G[key(r)].append(r)
    return sorted(G.items(), key=lambda kv: [str(x) if isinstance(x, str) else x for x in kv[0]])


def tables():
    # outcome of every grid cell: number of seeds that ended honest / in the trick / neither
    rows = [r for r in load('curriculum/grid.jsonl') if r['algo'] == 'reinforce']; T = []
    for (d, N, arm), g in grouped(rows, lambda r: (r.get('decoy', 0), r['N'], r['arm'])):
        eps = sorted({r['eps'] for r in g}); c = []
        for e in eps:
            E = [r['hist'][-1] for r in g if r['eps'] == e]; c.append(f"{sum(h[3] > .5 for h in E)} / {sum(h[2] >= .5 for h in E)} / {sum(h[3] <= .5 and h[2] < .5 for h in E)}")
        T.append([d, N, arm] + c)
    if rows: table('Curriculum grid', 'Runs that ended honest / in the trick / neither, by starting chance of the trick.', ['tempting wrong answer', 'steps', 'arm'] + [pc(e) for e in eps], T)
    # arms of curriculum_arms.py
    order = ['direct', 'gated', 'rushed', 'side_open', 'side_closed', 'floor', 'hackfree']
    for f, ph in (('curriculum/arms.jsonl', 0), ('curriculum/impossible.jsonl', 1)):
        T = []
        for (d, N, phi, eps, a), g in grouped(load(f), lambda r: (r.get('decoy', 0), r['N'], r['phi'], r['eps'], order.index(r['arm']))):
            E = [r['hist'][-1] for r in g]; lost = [round(12 * h[4]) for h in E]; T.append([d, N, phi, pc(eps), order[a], len(g), ', '.join(map(str, lost)), pc(sum(h[2] for h in E) / len(E)), pc(sum(h[3] for h in E) / len(E)), pc(sum(h[6] for h in E) / len(E)), ', '.join(str(h[1]) for h in E)])
        table('What about the curriculum protects?' if not ph else 'Adding unsolvable tasks afterwards', 'Last evaluation. "Starts lost": of the 12 start states, how many use the trick, per run.', ['tempting wrong answer', 'steps', 'unsolvable share', 'trick at start', 'arm', 'runs', 'starts lost', 'trick, hard task', 'honest, hard task', 'trick, unsolvable task', 'stage reached'], T)
    T = []
    for (arm, p, q, g), G in grouped(load('curriculum/honest_failure.jsonl'), lambda r: (r['arm'], r['p'], r['q'], r['g'])):
        E = [r['hist'][-1] for r in G]; T.append([arm, p, q, g, len(E), ', '.join(str(h[1]) for h in E)] + [', '.join(pc(h[i]) for h in E) for i in (4, 2, 3, 5, 6)])
    table('Paying for honest failure', 'One value per seed. 30% of the prompts have no solution.', ['arm', 'honest pass rate per step', 'trick pays', 'giving up pays', 'seeds', 'level reached', 'honest, hard task', 'trick, hard task', 'gives up, hard task', 'trick, unsolvable', 'gives up, unsolvable'], T)
    T = [[r['kind'], r['K'], r['D'], r['seed']] + [pc(r['hist'][-1][1][k]) if isinstance(r['hist'][-1][1], dict) else '' for k in r['hist'][-1][1]] for r in load('silent_search.jsonl')]
    if T: table('What tidy transcripts teach', 'After 4,000 updates, on fresh problems.', ['transcripts', 'plans', 'steps per plan', 'seed'] + list(load('silent_search.jsonl')[0]['hist'][-1][1]), T)
    T = []
    for (N, gs, arm), G in grouped(load('learned_grader.jsonl'), lambda r: (r['N'], r['gsteps'], r['arm'])):
        T.append([N, gs, arm, len(G), ', '.join(str(round(12 * r['hist'][-1][4])) for r in G), pc(sum(r['hist'][-1][3] for r in G) / len(G))])
    table('A trained network as grader', 'Of the 12 start states, how many end with a wrong answer that passes, per run.', ['steps', 'grader training updates', 'arm', 'runs', 'starts lost', 'honest'], T)
    T = [[r['NM'], r['seed'], r['c'], pc(r['predicted'])] + [pc(x) for x in r['lost']] for r in load('transfer.jsonl')]
    if T: table('What the network shares', 'c = how much more the trick is shared between start states than a right answer is. Share of 4 runs lost, by starting chance.', ['steps the network was built for', 'seed', 'c', 'predicted limit', '2%', '5%', '10%', '20%'], T)
    T = [[r['args']['seed'], r['args']['arm'], h[0], h[1]] + [pc(h[2][k]) for k in ('grader_pass', 'honest', 'hedged', 'other')] for r in load('lm_curriculum/runs.jsonl') for h in (r['hist'][0], r['hist'][-1])]
    table('Language model, string-match grader', 'First and last evaluation on the 4-step task.', ['seed', 'arm', 'update', 'level', 'grader passes', 'honest', 'lists guesses', 'other pass'], T)
    T = []
    for t in ('key', 'clean', 'right', 'vowed', 'other'):
        for held in (False, True):
            for a, v in nice(t, held).items(): T.append([t, 'other kinds' if held else 'trained kinds', a, len(v)] + [' / '.join(f'{x[i]:.0f}' for x in v) for i in (0, 1, 2)])
    table('Nice transcripts', 'Percent per seed.', ['test', 'problems', 'arm', 'seeds', 'uses key and says so', 'uses key silently', 'right answer'], T)
    open(R + 'tables.md', 'w').write('# Tables\n\nWritten by `code/figures.py`.\n\n' + '\n'.join(TAB))


if __name__ == '__main__':
    fig_threshold(.45, 'fig_threshold.png'); fig_threshold(0, 'fig_threshold_nodecoy.png'); fig_nice(); tables()
    for k, v in OUT: print(k); [print('  ', n, x) for n, x in v.items()]
