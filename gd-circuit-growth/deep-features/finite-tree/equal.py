"""Follow-up controls. Constant widths, with and without gain adjustment."""
from sweep import cell, Pool, Path, time, json, argparse


def more():
    for seed in range(100,120):
        yield dict(seed=seed,widths=(64,)*3,scale=3,gain=1.)
        yield dict(seed=seed,widths=(32,)*3,scale=1.5,gain=1.)
    for seed in range(100,112):
        yield dict(seed=seed,n=2048,widths=(32,)*4,scale=1.5,gain=1.)
        yield dict(seed=seed,n=2048,widths=(32,)*4,scale=1.5)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument('--jobs',type=int,default=2)
    parser.add_argument('--out',default='equal.jsonl')
    args=parser.parse_args()
    start=time()
    with Pool(args.jobs) as pool,Path(args.out).open('w') as fp:
        for k,rec in enumerate(pool.imap(cell,more())):
            print(json.dumps(rec,separators=(',',':')),file=fp,flush=True)
            print(k+1,"runs",time()-start,"seconds",flush=True)
