from run import run
from pathlib import Path
import json
from multiprocessing import Pool
from time import time
import argparse


def grid():
    for seed in range(100,120):
        for n in (128,256,512,1024):
            yield dict(seed=seed,n=n)
        for layer in ((0,),(1,),(2,),(1,2)):
            yield dict(seed=seed,frozen=layer)
        yield dict(seed=seed,gain=1.)
        yield dict(seed=seed,kind="mixed")
        yield dict(seed=seed,widths=(64,64,64),scale=3)
    for seed in range(100,112):
        for n in (1024,2048,4096):
            yield dict(seed=seed,n=n,widths=(256,32,16,8))
        yield dict(seed=seed,n=2048,widths=(256,32,16,8),gain=1.)


def cell(cfg):
    return dict(cfg=cfg, result=run(**cfg))


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--jobs',type=int,default=3)
    parser.add_argument('--out',default='runs.jsonl')
    args=parser.parse_args()
    start=time()
    with Pool(args.jobs) as pool,Path(args.out).open('w') as fp:
        for k,rec in enumerate(pool.imap(cell,grid())):
            print(json.dumps(rec,separators=(',',':')),file=fp,flush=True)
            if k%5==0:
                print(k+1,"runs",time()-start,"seconds",flush=True)
