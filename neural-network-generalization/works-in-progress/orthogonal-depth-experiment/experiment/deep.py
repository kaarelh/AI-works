"""Exploratory larger-depth stress test beyond the primary sweep."""
from sweep import *
DEEP_KEYS=[(seed,h,True) for seed in range(4) for h in [128,256]]
if __name__=='__main__':
    stats=list(map(sweep_one,DEEP_KEYS))
    pathlib.Path('results/deep-train.json').write_text(json.dumps(stats,indent=2)+'\n')
