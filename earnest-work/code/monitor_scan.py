"""When does training against a thought monitor remove hacks, and when does it hide them? Scan of monitor_uses.py
over the starting visibility of hacks and the starting honest pass rate. sb = sd = 0 (all tasks alike) to compare with the rule
  hack pays off after monitoring iff  1 - m*shown > honest pass rate."""
import json, sys, numpy as np
from multiprocessing import Pool
from monitor_uses import run, sg

D0 = [-3, -2, -1, 0, 1, 2, 3]; P0 = [.05, .15, .3, .6]; USES = ['none', 'penalise', 'drop', 'droptask', 'crossfit', 'patch']


def one(a):
    u, d, p = a; z = np.array([run(u, s, J=150, d0=d, p0=p, sb=a_sb, sd=a_sb, steps=300)[-1] for s in range(3)]).mean(0); return dict(use=u, d0=d, p0=p, hack=z[1], hidden=z[2], shown=z[3], skill=z[4], repaired=z[5], inspections=z[6])


a_sb = float(sys.argv[2]) if len(sys.argv) > 2 else 0.
if __name__ == '__main__':
    jobs = [(u, d, p) for u in USES for d in D0 for p in P0]
    with Pool(2) as pool: R = pool.map(one, jobs, chunksize=4)
    json.dump(R, open(sys.argv[1], 'w')); G = {(r['use'], r['d0'], r['p0']): r for r in R}
    for u in USES:
        print(f'\n{u}: hidden hack rate after training [share of hacks shown]; rows = honest pass rate at the start, columns = share shown at the start')
        print('        ' + ' '.join(f'{sg(d):12.2f}' for d in D0))
        for p in P0: print(f'  {p:4.2f}  ' + ' '.join(f"{G[u,d,p]['hidden']:6.3f}[{G[u,d,p]['shown']:.2f}]" for d in D0))
    print('\nrule 1 - m*shown > p at the start (1 = hack pays):')
    for p in P0: print(f'  {p:4.2f}  ' + ' '.join(f'{int(1-.95*sg(d) > p):12d}' for d in D0))
