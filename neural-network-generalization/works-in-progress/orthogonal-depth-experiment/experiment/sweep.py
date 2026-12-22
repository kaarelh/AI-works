"""Reproduce the paired primary sweep. Run from this directory."""
from fit import *
from concurrent.futures import ProcessPoolExecutor
import hashlib
D=pathlib.Path('models')
hs=[4,8,16,32,64]
seeds=list(range(8))
def model_name(k):
    seed,h,orth=k
    return f'{"orthogonal" if orth else "gaussian"}-h{h}-s{seed}'
def model_id(wt):
    digest=hashlib.sha256()
    for w in wt:
        digest.update(w.astype('<f8').tobytes(order='C'))
    return digest.hexdigest()
def sweep_one(k):
    seed,h,orth=k
    n=64; lr=.14/h
    name=model_name(k)
    wt,r,hist=train(seed,h,n,orth,lr,epochs=200)
    a,W,v=wt
    r.pop('ms')
    np.savez(D/(name+'.npz'),a=a,W=W,v=v)
    stats=dict(model=name,h=h,n=n,orth=orth,seed=seed,lr=lr,hash=model_id(wt),**r)
    (D/(name+'.json')).write_text(json.dumps(dict(stats=stats,history=hist),indent=2)+'\n')
    print(name,*(r[s] for s in ('epoch','min_train','test_err','cmax')),flush=True)
    return stats
def load_model(k):
    w=np.load(D/(model_name(k)+'.npz'))
    return w['a'],w['W'],w['v']
KEYS=[(seed,h,o) for seed in seeds for h in hs for o in (True,False)]
def sweep(keys=KEYS,filename='results/train.json'):
    D.mkdir(exist_ok=True)
    pathlib.Path('results').mkdir(exist_ok=True)
    with ProcessPoolExecutor(max_workers=2) as pool:
        out=list(pool.map(sweep_one,keys))
    pathlib.Path(filename).write_text(json.dumps(out,indent=2)+'\n')
if __name__=='__main__':
    sweep()
