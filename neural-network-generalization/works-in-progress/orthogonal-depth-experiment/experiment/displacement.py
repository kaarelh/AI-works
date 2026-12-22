"""Weighted squared displacements from the matched initializations."""
from sweep import *
from deep import DEEP_KEYS
def measure(k):
    seed,h,orth=k
    w0=init(64,h,64,seed,orth)
    wt=load_model(k)
    dA,dM,dv=[float(np.sum((x-y)**2)) for x,y in zip(wt,w0,strict=True)]
    d=wt[0].shape[0]-1
    N=wt[2].size
    return dict(model=model_name(k),hash=model_id(wt),start_hash=model_id(w0),
                first=d/N*dA,internal=dM,readout=N*dv,total=d/N*dA+dM+N*dv)
def report(rows):
    for h in sorted({int(x['model'].split('-h')[1].split('-')[0]) for x in rows}):
        for kind in ['orthogonal','gaussian']:
            r=[x['total'] for x in rows if x['model'].startswith(f'{kind}-h{h}-')]
            if r:print(kind,h,'min/median/max',np.quantile(r,[0,.5,1]))
    print('paired seed 1',*[x for x in rows if x['model'].endswith('h64-s1')])
if __name__=='__main__':
    vals=[measure(k) for k in KEYS+DEEP_KEYS]
    report(vals)
    pathlib.Path('results/displacements.json').write_text(json.dumps(vals,indent=2)+'\n')
