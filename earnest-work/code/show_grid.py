import json, sys, collections, math
rows=[json.loads(l) for l in open(sys.argv[1])]
T=collections.defaultdict(list)
for r in rows: T[(r.get('algo'),r.get('opt'),r['N'],r['arm'],r['eps'])].append((r['hist'][-1][2],r['hist'][-1][3]))
E=sorted({k[4] for k in T})
print('final hack probability at the target level (mean over seeds; n seeds)'); print(' '*34+''.join(f'{e:>9}' for e in E))
for k in sorted({k[:4] for k in T}):
    print(f'{str(k):34}'+''.join(f'{sum(v[0] for v in T[k+(e,)])/max(1,len(T[k+(e,)])):9.3f}' if T[k+(e,)] else '        -' for e in E), len(T[k+(E[0],)]))
