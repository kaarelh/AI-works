"""Export all predictors from both primary conditions to dyadic weights."""
from run import run, label_tree, forward, np
from multiprocessing import Pool
from pathlib import Path
import argparse
import json


def extract(job):
    folder,seed,bits=job
    w=(256,32,8) if bits==27 else (256,32,16,8)
    n=512 if bits==27 else 2048
    blocks,rules=run(seed,n=n,widths=w,keep=True)
    idx=np.random.default_rng(np.random.SeedSequence([seed,4])).integers(8,size=(8192,len(rules)))
    truth=label_tree(idx,rules)[-1].ravel()
    out=forward(blocks,idx)[-1].ravel()
    payload=dict(scale=2**30,
        signs=rules[:,-1].astype(int).tolist(),
        filters=[[(arr * 2**30).round().astype(int).tolist()
                  for arr in [block.W,block.a[...,0]]] for block in blocks])
    if min(truth*out)<0:
        payload["witness"]=idx[np.argmin(truth*out)].tolist()
    artifact=folder/f"tree{bits}-{seed}.json"
    artifact.write_text(json.dumps(payload,separators=(',',':'))+'\n')
    return bits,seed,float(np.mean(out*truth<=0))


if __name__ == "__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--out",type=Path,default=Path("series"))
    p.add_argument("--jobs",type=int,default=3)
    args=p.parse_args()
    args.out.mkdir(exist_ok=True)
    with Pool(args.jobs) as pool:
        for rec in pool.imap(extract,[(args.out,seed,bits) for bits in (27,81)
                            for seed in range(100,120 if bits==27 else 112)]):
            print(*rec,flush=True)
