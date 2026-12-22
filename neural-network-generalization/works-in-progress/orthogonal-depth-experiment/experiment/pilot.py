import fit
from concurrent.futures import ProcessPoolExecutor
def trial(q):
    h,n,orth,lr=q
    wt,stats,his=fit.train(120,h,n,orth,lr,epochs=120)
    print(h,n,int(orth),lr,' '.join(f'{x:.6g}' for x in stats.values()),flush=True)
if __name__=='__main__':
    with ProcessPoolExecutor(max_workers=2) as pool:
        list(pool.map(trial,[(h,64,orth,s/h) for s in [.04,.14] for h in [4,8,16,32,64] for orth in [True,False]]))
