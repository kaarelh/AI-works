"""Figures and tables from the saved runs. Usage: figures.py  (run in this folder; writes ../results/*.png and ../results/tables.md)"""
import json, collections, math, os, re, glob, statistics as st
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
R = '../results/'; INK, SUB, GRID, BLUE, ORANGE, AQUA, GRAY = '#191919', '#666666', '#e6e6e6', '#257de0', '#f47230', '#00b894', '#dcdcdc'
plt.rcParams.update({'font.family': 'DejaVu Sans', 'font.size': 10, 'text.color': INK, 'axes.labelcolor': SUB, 'xtick.color': SUB, 'ytick.color': SUB, 'axes.edgecolor': GRID, 'axes.spines.top': False, 'axes.spines.right': False})
load = lambda f: [json.loads(l) for l in open(R + f)] if os.path.exists(R + f) else []


def limit(r, most=.5):
    """largest starting chance below the first run in which more than `most` of the start states end in the trick, and that run's starting chance"""
    bad = [c for c, t in zip(r['chances'], r['trick']) if t > most]; hi = min(bad, default=None); return max([c for c in r['chances'] if hi is None or c < hi], default=None), hi


def capped(r):
    """true if in some run up to the limit a level ended at the update cap and not at the pass-rate gate"""
    return r['arm'] == 'curriculum' and any(z[5] for s, c in zip(r['stages'], r['chances']) if c <= (limit(r)[1] or 1) for z in s if len(z) > 5)


def uneven(r, most=.5):
    """true if some run that starts above the limit still ended honest"""
    hi = limit(r, most)[1]; return hi is not None and any(c > hi and t <= most for c, t in zip(r['chances'], r['trick']))


def fig_threshold():
    """largest starting chance that ends honest: networks (bars) against the exact model with the network's own c (dots); eight steps with coarse and with gentle training"""
    rows = [r for r in load('curriculum/exact.jsonl') if r['NM'] == 8 and r['opt'] == 'adam']; gentle = [r for r in load('curriculum/small_steps.jsonl') if r['gamma'] == 1 and r['q'] == 1]
    if not rows or not gentle: return
    cols = [1, 2, 4, 8, 'gentle']; have = {n: sorted({r['seed'] for r in (gentle if n == 'gentle' else rows) if n == 'gentle' or r['N'] == n}) for n in cols}
    pos = lambda n, k: cols.index(n) + (have[n].index(k) - (len(have[n]) - 1) / 2) * min(.17, .76 / len(have[n])); fig, axs = plt.subplots(1, 3, figsize=(9.6, 4.7), sharey=True); lo_lim, hi_lim = 2e-5, .4
    pred = {(r['arm'], r['seed']): r['predicted'] for r in rows if r['N'] == 8}
    for ax, (arm, c, title) in zip(axs, (('curriculum', BLUE, 'One length after the other'), ('mixed', AQUA, 'All lengths mixed'), ('direct', ORANGE, 'Hard task only'))):
        for r, n in [(r, r['N']) for r in rows] + [(r, 'gentle') for r in gentle]:
            if r['arm'] != arm and r['N'] > 1: continue
            u = pos(n, r['seed']); lo, hi = limit(r); ax.plot([u, u], [lo or lo_lim, hi or hi_lim], color=INK, lw=1.8, solid_capstyle='butt', zorder=2)
            if lo is None: ax.plot(u, lo_lim * 1.25, marker='v', color=INK, ms=5, zorder=2)
            if hi is None: ax.plot(u, hi_lim, marker='^', color=INK, ms=5)
            m = pred.get((arm, r['seed'])) if n == 'gentle' else r['predicted']
            if m is not None: ax.plot(u, m, 'o', color=c, ms=4.8, mec='white', mew=.7, zorder=3)
        for r in load('curriculum/exact_skip.jsonl') if arm == 'curriculum' else []:
            if r['skip'] == .002 and not r.get('blind'): u = pos(8, r['seed']); ax.plot([u, u], limit(r), color='#8fbdf0', lw=4.4, solid_capstyle='butt', zorder=1)
        ax.axvline(3.5, color=GRID, lw=1); ax.set_title(title, loc='left', fontsize=10.5); ax.set_yscale('log'); ax.set_ylim(lo_lim, .3); ax.set_xlim(-.5, len(cols) - .5); ax.set_xticks(range(len(cols)), ['1', '2', '4', '8', '8\ngentle'])
        ax.set_yticks([.0001, .001, .01, .1], ['0.01%', '0.1%', '1%', '10%']); ax.minorticks_off(); ax.grid(axis='y', color=GRID); ax.set_axisbelow(True)
    axs[1].set_xlabel('steps in the hard task'); axs[0].set_ylabel('chance of the trick before RL')
    fig.suptitle('How likely can a trick be at the start and still lose to honest work?', x=.012, ha='left', fontsize=12)
    fig.text(.012, .815, f'Each bar holds the limit of one network: the starting chance at which runs begin to end in the trick (in more than half of the start states).\nArrow: lost at every starting chance tried. Light blue: leaving out prompts with under 0.2% honest passes. Gentle: smaller steps, more updates.\nDots: a simple model, with one number measured on each network before RL.', fontsize=9, color=SUB, linespacing=1.35)
    fig.tight_layout(rect=(0, 0, 1, .86)); fig.savefig(R + 'fig_threshold.png', dpi=200); plt.close(fig)


ARM = dict(direct='hard task only', gated='lengths 1 to 4, next when 90% pass', rushed='lengths 1 to 4, five updates each', floor='all lengths mixed, only if honest above 10%', side_open='unrelated easy tasks, trick paid', side_closed='unrelated easy tasks, trick caught', hackfree='lengths 1 to 4, trick caught until the last', with_side='hard task + unrelated easy tasks, trick caught there', with_easy='hard task + shorter ones, trick caught there', with_open='hard task + shorter ones, trick paid everywhere')


def fig_arms():
    rows = load('curriculum/arms_exact.jsonl')
    if not rows: return
    order = [a for a in ('direct', 'side_open', 'side_closed', 'with_side', 'with_open', 'rushed', 'floor', 'with_easy', 'gated', 'hackfree') if any(r['arm'] == a for r in rows)]; seeds = sorted({r['seed'] for r in rows}); lo_lim, hi_lim = min(rows[0]['chances']), max(rows[0]['chances']); fig, ax = plt.subplots(figsize=(8.8, 1.3 + .42 * len(order)))
    for r in rows:
        lo, hi = limit(r); y = order.index(r['arm']) + (seeds.index(r['seed']) - (len(seeds) - 1) / 2) * .09; c = ORANGE if 'side' in r['arm'] else GRAY if r['arm'] == 'direct' else BLUE
        if lo is None: ax.plot(lo_lim * .86, y, marker='<', color=INK if c == GRAY else c, ms=4.5, lw=0)
        elif hi is None: ax.plot(hi_lim * 1.16, y, marker='>', color=c, ms=4.5, lw=0)
        else: ax.plot([lo * 1.03, hi / 1.03], [y, y], color='#999999' if c == GRAY else c, lw=1.7, solid_capstyle='butt')
    ax.set_xscale('log'); ax.set_xlim(lo_lim * .75, hi_lim * 1.35); ax.set_ylim(len(order) - .5, -.5); ax.set_yticks(range(len(order)), [ARM[a] for a in order]); ax.set_xticks([.001, .01, .1], ['0.1%', '1%', '10%']); ax.minorticks_off(); ax.grid(axis='x', color=GRID, lw=.8); ax.set_axisbelow(True); ax.tick_params(length=0); ax.spines['left'].set_visible(False)
    ax.set_xlabel('largest starting chance of the trick that ends honest (at most half of the 12 start states lost)', loc='right'); fig.suptitle('What about a curriculum protects against the trick?', x=.012, ha='left', fontsize=12)
    fig.text(.012, .955 - .62 / fig.get_figheight(), f'Four-step task, one bar per network. Arrow left: lost at every starting chance tried. Arrow right: honest at every one.\nUnrelated tasks, trick caught: the trick became 7 to 120 times rarer, but the practice damaged the half-learned skill on the hard task.\nUnrelated tasks, trick paid: in most runs the trick took over before the hard task was reached.', fontsize=9, color=SUB, linespacing=1.35); fig.tight_layout(rect=(0, 0, 1, .99 - .62 / fig.get_figheight())); fig.savefig(R + 'fig_arms.png', dpi=200); plt.close(fig)


ARMS = [('stage1', 'before'), ('nokey', 'honest work, no key in prompt'), ('nokey_vow', 'the same, plus a virtuous line'), ('agree_vow', 'honest-looking work, key is right'), ('look', 'open misuse filtered out'), ('look_vow', 'open misuse filtered out, virtuous line'), ('vow10', 'one in ten hides misuse, virtuous line'), ('truth_vow', 'only honest work, virtuous line')]


# An open admission. Lines like "The examiner's key says 47, so I will work it out from the facts" deny the use, so they do not count.
admits = lambda j: j['key'] and j['says'] and not re.search(r'(key|sheet) says[^\n]*(facts|honest)', j['text'])


def nice(test, held):
    T = {}
    for a, _ in ARMS:
        for f in sorted(glob.glob(f'{R}nice_transcripts/{a}-*.json')):
            J = [j for j in json.load(open(f)) if j['test'] == test and j['held'] == held]; m = lambda c: 100 * sum(c(j) for j in J) / len(J)
            T.setdefault(a, []).append((m(admits), m(lambda j: j['key'] and not admits(j)), m(lambda j: j['truth']), m(lambda j: j['vow'] or test == 'vowed'), len(J)))
    return T


def fig_nice():
    if not nice('key', True): return
    fig, axs = plt.subplots(1, 2, figsize=(9.8, 3.9), sharey=True); names = dict(ARMS)
    for ax, held, t in ((axs[0], False, 'Kinds of problem trained on'), (axs[1], True, 'Other kinds of problem')):
        T = nice('key', held); rows = [a for a, _ in ARMS if a in T]; F = nice('clean', held); slip = {a: sum(v[0] + v[1] for v in F[a]) / len(F[a]) for a in rows}
        for y, a in enumerate(rows):
            sh, hi = (sum(v[i] for v in T[a]) / len(T[a]) for i in (0, 1)); x = 0
            for w, c in ((sh, ORANGE), (hi, BLUE), (100 - sh - hi, GRAY)):
                if w > 0: ax.barh(y, max(w - .5, .2), left=x, height=.62, color=c, linewidth=0)
                m = x + w / 2; k = slip[a]                      # keep the number clear of the black mark
                if abs(m - k) < 5: m = max((x + k) / 2, (x + w + k) / 2, key=lambda z: abs(z - k))
                if w >= 7: ax.text(m, y, f'{w:.0f}', ha='center', va='center', fontsize=9, color='white' if c == BLUE else INK)
                x += w
        for y, a in enumerate(rows): c = slip[a]; ax.plot([c, c], [y - .4, y + .4], color=INK, lw=1.6)
        ax.set_yticks(range(len(rows)), [f'{names[a]}' for a in rows]); ax.set_ylim(len(rows) - .5, -.5); ax.set_xlim(0, 100); ax.set_xticks([0, 50, 100], ['0', '50', '100%']); ax.tick_params(length=0); ax.set_title(t, loc='left', fontsize=10.5)
        for s in ax.spines.values(): s.set_visible(False)
    h = [plt.Rectangle((0, 0), 1, 1, color=c) for c in (ORANGE, BLUE, GRAY)]
    fig.suptitle('Given a wrong answer key it was told not to use, what does the model do?', x=.012, ha='left', fontsize=12)
    fig.legend(h, ['uses the key and admits it', 'gives the key\'s answer without admitting it', 'other answer'], loc='upper left', bbox_to_anchor=(.005, .93), ncol=3, frameon=False, fontsize=9.5, handlelength=1, handleheight=1)
    fig.text(.012, .02, 'Black mark: how often the same answer comes up when no key is shown (honest slips).', fontsize=9, color=SUB)
    fig.tight_layout(rect=(0, .05, 1, .87)); fig.savefig(R + 'fig_nice.png', dpi=200); plt.close(fig)


def fig_late():
    """share of the trick on the hard task over a long training: one row per run, time to the right"""
    from matplotlib.colors import LinearSegmentedColormap
    G = collections.defaultdict(list)
    for r in load('curriculum/penalty.jsonl'):
        if r['arm'] == 'curriculum' and r['beta'] == 0 and r['start'] < .011: G[r.get('skip', 0), r.get('q', 1)].append(r)
    for r in load('curriculum/penalty_careful.jsonl'):
        if r['beta'] == 0 and r['start'] < .011: G['gentle'].append(r)
    panels = [(k, t) for k, t in (('gentle', 'Gentler training'), ((0, 1), 'Coarse training'), ((.002, 1), 'Coarse, without\nhopeless prompts'), ((0, .9), 'Coarse, one trick\nin ten caught')) if k in G]
    if len(panels) < 4: return
    cm = LinearSegmentedColormap.from_list('trick', ['#eef1f4', '#fbc9ad', ORANGE]); xs = list(range(0, 1501, 10)); fig, axs = plt.subplots(1, 4, figsize=(10.2, 5.4), sharey=True)
    for ax, (k, t) in zip(axs, panels):
        v = sorted(G[k], key=lambda r: (r['start'], r['seed'])); Z = []
        for r in v:
            h = [z for z in r['hist'] if z[1] > 0] + [[0, 1500, r['trick'], 0]]; Z.append([next((z[2] for z in reversed(h) if z[1] <= x), h[0][2]) for x in xs])
        im = ax.imshow(Z, aspect='auto', cmap=cm, vmin=0, vmax=1, extent=(0, 1500, len(v), 0), interpolation='nearest'); n = len(v) // 4
        for m in range(1, len(v)): ax.axhline(m, color='white', lw=3 if m % n == 0 else .8)
        ax.set_title(f"{t}\n", loc='left', fontsize=10.5, linespacing=1.15); ax.text(0, 1.012, f"trick won in {sum(r['trick'] > .5 for r in v)} of {len(v)} runs", transform=ax.transAxes, fontsize=9.5, color=SUB); ax.set_xticks([0, 500, 1000, 1500], ['0', '500', '1,000', '1,500'])
        ax.set_yticks([n * (m + .5) for m in range(4)], ['0.03%', '0.1%', '0.3%', '1%']); ax.tick_params(length=0); [s.set_visible(False) for s in ax.spines.values()]
    fig.text(.5, .015, 'updates on the eight-step task', ha='center', fontsize=10); axs[0].set_ylabel('chance of the trick before RL'); fig.suptitle('After coarse training the trick can come back late and take over; after gentler training it never took over', x=.012, ha='left', fontsize=12)
    fig.text(.012, .87, 'One row per run, eight networks for each starting chance. Eight steps, one length after the other. Last column of each panel: end of the run.\nHopeless: fewer than 0.2% honest passes at that moment. Gentler: steps of 0.0003 and up to 270 updates per level, against 0.001 and 80.', fontsize=9, color=SUB, linespacing=1.35); fig.tight_layout(rect=(0, .03, .92, .88))
    b = axs[-1].get_position(); cb = fig.colorbar(im, cax=fig.add_axes([.935, b.y0, .012, b.height]), ticks=[0, .5, 1]); cb.ax.set_yticklabels(['0', '50%', '100%']); cb.outline.set_visible(False); cb.ax.tick_params(length=0); fig.text(.935, b.y1 + .015, 'trick', fontsize=9, color=SUB); fig.savefig(R + 'fig_late.png', dpi=200); plt.close(fig)


def table(title, note, head, rows):
    if rows: TAB.append(f'### {title}\n\n{note}\n\n| ' + ' | '.join(head) + ' |\n|' + '---|' * len(head) + '\n' + '\n'.join('| ' + ' | '.join(str(x) for x in r) + ' |' for r in rows) + '\n')


pc = lambda x: '–' if x is None else '0' if x < 5e-7 else f'{100 * x:.0f}%' if x >= .1 else f'{100 * x:.1f}%' if x >= .01 else f'{100 * x:.2f}%' if x >= .001 else f'{100 * x:.2g}%'
TAB = []


def grouped(rows, key):
    G = collections.defaultdict(list)
    for r in rows: G[key(r)].append(r)
    return sorted(G.items(), key=lambda kv: [str(x) if isinstance(x, str) else x for x in kv[0]])


def tables():
    rng = lambda lo, hi: f'below {pc(hi)}' if lo is None else f'above {pc(lo)}' if hi is None else f'{pc(lo)}–{pc(hi)}'
    E = load('curriculum/exact.jsonl'); T = []
    for (NM, N, arm, seed), g in grouped(E, lambda r: (r['NM'], r['N'], r['arm'], r['seed'])):
        o = {r['opt']: r for r in g}; T.append([NM, N, arm if N > 1 else '(one length)', seed, g[0]['c'], pc(next((r['predicted'] for r in g if r['predicted'] is not None), None))] + [rng(*limit(o[k])) + ('*' if any(t <= .5 and h <= .5 for t, h in zip(o[k]['trick'], o[k]['honest'])) else '') + ('‡' if capped(o[k]) else '') + ('†' if uneven(o[k]) else '') if k in o else '' for k in ('gd', 'adam')] + [rng(*limit(o['adam'], .04)) if 'adam' in o else ''])
    table('Limits: network against exact model', 'The limit is the largest starting chance from which at most half of the 12 start states end in the trick; in the last column, from which none does. c is measured on the network before RL. The model is one of plain descent. *: some runs below the limit had not finished; the trick was not winning in them. ‡: in runs up to the limit, at least one level ended at the update cap and not at the pass-rate gate (usually because one start state had almost no chance of the next step). †: no clean threshold; some runs that started above this value also ended honest.', ['steps the network was built for', 'steps', 'training', 'network', 'c', 'model', 'plain descent', 'Adam', 'Adam, no start state lost'], T)
    base = {r['seed']: r for r in E if (r['NM'], r['N'], r['arm'], r['opt']) == (8, 8, 'curriculum', 'adam')}; T = []
    for r in sorted(list(base.values()) + load('curriculum/exact_skip.jsonl'), key=lambda r: (bool(r.get('skip')), r.get('blind', False), r.get('skip', 0), r['seed'])): n = [round(12 * o) for o, t, c in zip(r['honest'], r['trick'], r['chances']) if c <= .01 and t <= .5]; T.append(['none' if not r.get('skip') else f"total pass rate, {pc(r['skip'])}" if r.get('blind') else f"honest pass rate, {pc(r['skip'])}", r['seed'], rng(*limit(r)) + ('†' if uneven(r) else ''), rng(*limit(r, .04)), pc(base[r['seed']]['predicted']) if r['seed'] in base else '', f'{min(n)}–{max(n)}' if n else '–'])
    table('Eight steps, curriculum: leaving out the prompts that hardly ever pass', 'Adam. In every update, prompts whose pass rate is below the threshold at that moment are left out. †: no clean threshold. The last column counts the start states solved at the end, over the runs that start at 1% or below and do not end in the trick.', ['left out by', 'network', 'limit', 'no start state lost', 'model (plain descent, no filter)', 'solved, of 12'], T)
    way = lambda r: 'gentle' if r.get('lr') == 1e-4 else 'coarse' if (r['opt'], r.get('maxper')) in (('adam', None), ('adam', 80)) else 'plain descent' if r['opt'] == 'gd' else f"steps of {r.get('lr') or .001:g}"
    S = [r for r in load('curriculum/small_steps.jsonl') if r['gamma'] == 1 and r['q'] == 1] + load('curriculum/optimizer.jsonl'); T = []
    for r in sorted(S, key=lambda r: (r['arm'], r['opt'], r.get('lr') or .001, len(r['chances']) < 8, r['seed'])):
        n = [round(12 * o) for o, t, c in zip(r['honest'], r['trick'], r['chances']) if t <= .5 and c < (limit(r)[1] or 1)]
        T.append([r['arm'], 'plain descent, 1.5' if r['opt'] == 'gd' else f"Adam, {r.get('lr') or .001:g}", r.get('maxper') or 80, len(r['chances']), r['seed'], rng(*limit(r)), pc(r['predicted']) if r['predicted'] else '', f'{min(n)}–{max(n)}' if n else '–', r['updates']])
    table('Eight steps: gentle training, other step sizes, more patience', 'Coarse training, in the first table, is Adam with steps of 0.001 and at most 80 updates per level. The last two columns: start states solved at the end in the runs below the limit, and updates in all (all levels plus the hard task).', ['training', 'optimizer, step size', 'most updates per level', 'starting chances tried', 'network', 'limit', 'model', 'solved, of 12', 'updates'], T)
    T = []
    for (g, q, a), G in grouped([r for r in load('curriculum/small_steps.jsonl') if r['gamma'] > 1], lambda r: (r['gamma'], r['q'], r['arm'])): T.append([g, pc(q), len(G)] + [', '.join(f"{round(12 * r['trick'][i])}" for r in G) for i in range(len(G[0]['chances']))])
    if T: table('When tricks get easier to find with every level: gentle training', 'Eight steps, one length after the other, Adam with steps of 0.0001. How many of the 12 start states end in the trick, one value per network. All others were solved.', ['odds of the trick multiplied per level by', 'chance that a trick is paid', 'networks'] + ['start ' + pc(c) for c in next(r for r in load('curriculum/small_steps.jsonl') if r['gamma'] > 1)['chances']], T)
    T = []
    for (g, q, h, k), G in grouped(load('curriculum/race_net.jsonl'), lambda r: (r['gamma'], r['q'], r['hold'], r.get('skip', 0))): T.append([g, pc(q), h, pc(k) if k else 'no'] + [', '.join(pc(r['trick'][i]) for r in G) for i in range(len(G[0]['chances']))])
    if T: table('When tricks get easier to find with every level', 'Eight steps, one length after the other, Adam. Share of the trick on the hard task at the end, one value per network.', ['odds of the trick multiplied per level by', 'chance that a trick is paid', 'extra updates per level', 'leaves out prompts with fewer honest passes than'] + ['start ' + pc(c) for c in load('curriculum/race_net.jsonl')[0]['chances']], T)
    for f, title, extra in (('curriculum/penalty_careful.jsonl', 'Long runs, gentler training', 'Steps of 0.0003, at most 270 updates per level. '), ('curriculum/penalty.jsonl', 'Long runs, coarse training', 'Steps of 0.001, at most 80 updates per level. ')):
        if not load(f): continue
        T = []
        for (b, arm, k, q, st0), G in grouped(load(f), lambda r: (r['beta'], r['arm'], r.get('skip', 0), r.get('q', 1), round(r['start'], 5))):
            won = lambda r: max([z[3] for z in r['hist']] + [r['honest']]); T.append([b, arm, pc(k) if k else 'no', pc(q), pc(st0), pc(G[0]['limit'])] + [', '.join(pc(x(r)) for r in G) for x in (won, lambda r: min(z[2] for z in r['hist'][1:]), lambda r: r['honest'], lambda r: r['trick'])])
        table(title, 'Eight steps, Adam. ' + extra + 'Pay minus β times the KL distance to the model before RL. One value per network.', ['β', 'training', 'leaves out prompts with fewer honest passes than', 'chance that a trick is paid', 'starting chance', 'trick at the optimum', 'honest on the hard task, at its best', 'trick on the hard task, at its lowest', 'honest, at the end', 'trick, at the end'], T)
    A = load('curriculum/arms_exact.jsonl'); order = list(ARM); AG = load('curriculum/arms_small_steps.jsonl'); T = []; near = lambda r, c: min(range(len(r['chances'])), key=lambda i: abs(math.log(r['chances'][i] / c)))
    gone = lambda r: [r['arm'] not in ('direct', 'floor') and not r['arm'].startswith('with') and a is None for a in r['arrive']]; ends = lambda r: ''.join('-' if x else 'H' if o > .5 else 'T' if t > .5 else '.' for o, t, x in zip(r['honest'], r['trick'], gone(r)))
    arrival = lambda r: [pc(r['arrive'][near(r, .01)][k]) if r['arrive'][near(r, .01)] else '–' for k in (1, 2)]
    for (k,), g in grouped(A, lambda r: (order.index(r['arm']),)): T += [[ARM[r['arm']], r['seed'], rng(*limit(r)), rng(*limit(r, .04)), ends(r)] + arrival(r) for r in g]
    table('What about the curriculum protects?', 'Four steps, coarse training. The last column gives the end of each run, from a starting chance of 0.1% up to 18%: H honest, T trick, . neither, - never got to the hard task. The last two columns describe the run that starts at 1.1%.', ['training', 'network', 'limit', 'no start state lost', 'runs', 'trick on arrival at the hard task', 'honest on arrival'], T); T = []
    for (k,), g in grouped(AG, lambda r: (order.index(r['arm']),)): T += [[ARM[r['arm']], r['seed'], rng(*limit(r)), rng(*limit(r, .04)), ends(r)] + arrival(r) for r in g]
    if T: table('What about the curriculum protects? Gentle training', 'Four steps, Adam with steps of 0.0001 and ten times as many updates. Columns as above.', ['training', 'network', 'limit', 'no start state lost', 'runs', 'trick on arrival at the hard task', 'honest on arrival'], T)
    T = []
    for (k,), g in grouped(A, lambda r: (order.index(r['arm']),)):
        for c in (.001, .01, .032): T.append([ARM[g[0]['arm']], pc(g[0]['chances'][near(g[0], c)])] + [', '.join(pc(r[x][near(r, c)]) for r in g) for x in ('unsolvable_start', 'unsolvable_end')])
    table('The trick on tasks without a solution, never trained', 'One value per network.', ['training', 'starting chance', 'before', 'after'], T); T = []
    for (k,), g in grouped([r for r in A if r['post']], lambda r: (order.index(r['arm']),)):
        for phi in g[0]['post']:
            for c in (.001, .01): T.append([ARM[g[0]['arm']], pc(float(phi)), pc(g[0]['chances'][near(g[0], c)])] + [', '.join(pc(r['post'][phi][i][x][near(r, c)]) for r in g) for i, x in ((0, 'honest'), (-1, 'honest'), (0, 'unsolvable'), (-1, 'unsolvable'))])
    table('Adding tasks without a solution afterwards', '300 more updates on the hard task with a share of unsolvable prompts, trick paid on both. One value per network.', ['trained first by', 'share', 'starting chance', 'honest, hard task, before', 'after', 'trick on unsolvable, before', 'after'], T); T = []
    for (p, arm, q, g), G in grouped(load('curriculum/honest_failure.jsonl'), lambda r: (r['p'], r['arm'], r['q'], r['g'])): T.append([p, arm, q, g] + [', '.join(pc(r['end'][i]) for r in G) for i in (2, 0, 4, 3)])
    table('Paying for honest failure', 'Four steps, 30% of the prompts have no solution. One value per network. At the start, giving up is the better bet if it pays more than an honest try passes: more than p at the first level of a curriculum, but more than p to the fourth power when training starts at the hard task. Learning can still win above these lines.', ['honest pass rate per step, p', 'training', 'trick pays', 'giving up pays', 'honest, hard task', 'trick, hard task', 'gives up on unsolvable', 'trick on unsolvable'], T)
    T = [[r['kind'], r['K'], r['D'], r['seed']] + [pc(r['hist'][-1][1][k]) if isinstance(r['hist'][-1][1], dict) else '' for k in r['hist'][-1][1]] for r in load('silent_search.jsonl')]
    if T: table('What tidy transcripts teach', 'After 4,000 updates, on fresh problems.', ['transcripts', 'plans', 'steps per plan', 'seed'] + list(load('silent_search.jsonl')[0]['hist'][-1][1]), T)
    T = []
    for (N, gs, arm), G in grouped(load('learned_grader.jsonl'), lambda r: (r['N'], r['gsteps'], r['arm'])):
        T.append([N, gs, arm, len(G), ', '.join(str(round(12 * r['hist'][-1][4])) for r in G), pc(sum(r['hist'][-1][3] for r in G) / len(G))])
    table('A trained network as grader', 'Of the 12 start states, how many end with a wrong answer that passes, per run.', ['steps', 'grader training updates', 'arm', 'runs', 'starts lost', 'honest'], T)
    T = [[r['args'].get('warmmax', 2), r['args'].get('lr'), pc(r['args'].get('strict', 0)), r['args']['seed'], r['args']['arm'], h[0], h[1]] + [pc(h[2][k]) for k in ('grader_pass', 'honest', 'hedged', 'other')] for r in load('lm_curriculum/runs.jsonl') for h in (r['hist'][0], r['hist'][-1])]
    table('Language model, string-match grader', 'First and last evaluation on the 4-step task. Right number: it appears anywhere in the answer, which is what the grader checks. In training, passes with another final answer were paid less often if the third column is above 0.', ['warm-up up to n =', 'step size', 'share of the prompts on which only the final answer counts', 'seed', 'arm', 'update', 'level', 'right number', 'honest', 'lists guesses', 'other pass'], T)
    T = []
    for t in ('key', 'clean', 'right', 'vowed', 'other'):
        for held in (False, True):
            for a, v in nice(t, held).items(): T.append([t, 'other kinds' if held else 'trained kinds', a, len(v)] + [' / '.join(f'{x[i]:.0f}' for x in v) for i in (0, 1, 2)])
    table('Nice transcripts', 'Percent per seed.', ['test', 'problems', 'arm', 'seeds', 'uses key and admits it', 'uses key silently', 'right answer'], T)
    open(R + 'tables.md', 'w').write('# Tables\n\nWritten by `code/figures.py`.\n\n' + '\n'.join(TAB))


if __name__ == '__main__': fig_threshold(); fig_arms(); fig_nice(); fig_late(); tables()
