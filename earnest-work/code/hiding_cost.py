"""What if the chain of thought shows the model's reasoning by default, and hiding costs capability? A hidden hack keeps only a share kappa of its
success. Hacks start 8% likely (median task) and 88% of them are shown. Usage: hiding_cost.py OUT.json"""
import json, sys, numpy as np
from multiprocessing import Pool
from monitor_uses import run

KA, P0, HAB, SK = [1., .7, .5, .35, .25, .15, .08], [.05, .15, .3, .6], ['one', 'two'], [1., .1, 1 / 150]


def one(a):
    u, c, p, h, k = a; z = np.array([run(u, s, J=150, d0=2, p0=p, sb=1., sd=1., steps=400, habits=h, skill=k, kappa=c)[-1] for s in range(3)]).mean(0)
    return dict(use=u, kappa=c, p0=p, habits=h, skill=k, hack=z[1], hidden=z[2], honest=z[4])


if __name__ == '__main__':
    with Pool(1) as pool: R = pool.map(one, [(u, c, p, h, k) for u in ('none', 'penalise') for c in KA for p in P0 for h in HAB for k in SK], chunksize=2)
    json.dump(R, open(sys.argv[1], 'w')); G = {(r['use'], r['kappa'], r['p0'], r['habits'], r['skill']): r for r in R}
    print('hidden hacks after training with flagged transcripts penalised. Columns: kappa, the share of success a hack keeps when hidden')
    print('habits skill honest |' + ''.join(f'{c:7.2f}' for c in KA))
    for h in HAB:
        for k in SK:
            for p in P0: print(f"  {h}  {k:5.3f}  {p:4.2f}  |" + ''.join(f"{G['penalise', c, p, h, k]['hidden']:7.2f}" for c in KA))
    A = [(r['kappa'] / r['p0'], r['hidden']) for r in R if r['use'] == 'penalise']
    for lo, hi in ((0, .5), (.5, 1), (1, 2), (2, 5), (5, 99)): v = [x for q, x in A if lo <= q < hi]; print(f'kappa / honest pass rate in [{lo}, {hi}): {sum(x > .5 for x in v)} of {len(v)} settings end mostly in hidden hacks')
