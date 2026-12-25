"""Recreate the pilot runs, then export final weights to a dyadic grid."""
from run import run
import json
import argparse
from pathlib import Path

def export(bits, directory):
    widths = (256,32,8) if bits==27 else (256,32,16,8)
    n = 512 if bits==27 else 2048
    blocks, rules = run(seed=1,n=n,widths=widths,keep=True,verbose=True)
    payload = dict(scale=2**30,
        signs=rules[:,-1].astype(int).tolist(),
        filters=[[(arr * 2**30).round().astype(int).tolist()
                  for arr in [block.W,block.a[...,0]]] for block in blocks])
    (directory/f'tree{bits}.json').write_text(json.dumps(payload,separators=(',',':'))+'\n')

if __name__=='__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--out',type=Path,default=Path('weights'))
    args = parser.parse_args()
    args.out.mkdir(exist_ok=True)
    export(27,args.out)
    export(81,args.out)
