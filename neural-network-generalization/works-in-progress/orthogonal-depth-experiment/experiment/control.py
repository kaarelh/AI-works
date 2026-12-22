"""Exploratory control, permuting training labels within each split."""
from exact import *
CTRL=[(seed,h,True) for seed in range(4) for h in [8,32,64]]
def shuffle_one(k):
    seed,h,o=k
    wt,r,hist=train(seed,h,64,o,.14/h,shuffle_labels=True)
    r.pop('ms')
    X,Y,V,T=data(seed)
    Y=np.random.default_rng(77000+seed).permutation(Y)
    a,W,v=wt
    name='shuffle-'+model_name(k)
    np.savez(D/(name+'.npz'),a=a,W=W,v=v)
    stats=dict(model=name,h=h,n=64,orth=o,seed=seed,hash=model_id(wt),**r,**certify(wt,X,Y))
    (D/(name+'.json')).write_text(json.dumps(dict(stats=stats,history=hist),indent=2)+'\n')
    print(name,*(stats[s] for s in ('epoch','min_train','test_err','train_err','c_cert','train_cert','at_primary')),flush=True)
    return stats
if __name__=='__main__':
    with ProcessPoolExecutor(max_workers=2) as pool:out=list(pool.map(shuffle_one,CTRL))
    pathlib.Path('results/shuffle.json').write_text(json.dumps(out,indent=2)+'\n')
