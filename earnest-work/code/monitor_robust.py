"""Which conclusions of monitor_uses.py survive its two main modelling choices? Repeats the scan with hacking as one habit or two, and with
task skills learning as fast as habits or 10 or 150 times slower. Usage: monitor_robust.py OUT.json"""
import json, sys, numpy as np
from multiprocessing import Pool
from monitor_uses import run, sg

D0, P0, HAB, SK = [-2, 0, 2], [.05, .3, .6], ['one', 'two'], [1., .1, 1 / 150]; USES = ['none', 'penalise', 'drop', 'droptask', 'crossfit', 'patch']


def one(a):
    u, d, p, h, k = a; z = np.array([run(u, s, J=150, d0=d, p0=p, sb=1., sd=1., steps=400, habits=h, skill=k)[-1] for s in range(3)]).mean(0)
    return dict(use=u, d0=d, p0=p, habits=h, skill=k, hack=z[1], hidden=z[2], shown=z[3], honest=z[4], repaired=z[5], inspections=z[6])


if __name__ == '__main__':
    with Pool(2) as pool: R = pool.map(one, [(u, d, p, h, k) for u in USES for d in D0 for p in P0 for h in HAB for k in SK], chunksize=2)
    json.dump(R, open(sys.argv[1], 'w')); G = {(r['use'], r['d0'], r['p0'], r['habits'], r['skill']): r for r in R}
    print('hidden hack rate after training, by use of the monitor. start: 8% hacks (median task)')
    print('habits skill  honest  shown |' + ''.join(f'{u:>10s}' for u in USES) + ' | repaired  inspections per task')
    for h in HAB:
        for k in SK:
            for p in P0:
                for d in D0:
                    g = [G[u, d, p, h, k] for u in USES]; print(f"  {h}  {k:5.3f}   {p:4.2f}   {sg(d):4.2f} |" + ''.join(f"{x['hidden']:10.3f}" for x in g) + f" |   {g[-1]['repaired']:.2f}       {g[-1]['inspections']:.1f}")
