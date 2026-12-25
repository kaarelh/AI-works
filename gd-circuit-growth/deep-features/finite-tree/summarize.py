"""Reproduce the tables, including all failures. No training."""
from run import np
from sweep import grid
from equal import more
from collections import defaultdict
from pathlib import Path
import json


def read(name):
    path = Path(__file__).resolve().parent/(name+'.jsonl')
    return [json.loads(line) for line in path.read_text().splitlines()]


def load():
    groups = defaultdict(list)
    for file, specs in (('runs', grid()), ('equal', more())):
        values = read(file)
        assert [row["cfg"] for row in values] == json.loads(json.dumps(list(specs)))
        for row in values:
            c = row["cfg"]
            w = tuple(c.get('widths',(256,32,8)))
            assert c.get("scale",12)/w[0] == 12/256
            label = '/'.join(map(str,w))+' n='+str(c.get('n',512))
            if 'gain' in c:
                label += ' unit'
            if 'frozen' in c:
                label += ' freeze '+''.join(str(a+1) for a in c['frozen'])
            if 'kind' in c:
                label += ' '+c['kind']
            groups[label].append(row["result"])
    return groups


def stats(data):
    p = np.array([r['path'] for r in data])
    e = p[:,-1,-1]
    assert set(p[:,-1,0])=={4096}
    return p, [len(e),sum(e==0),e.std(ddof=1)/len(e)**.5,*p[:,-1,1:].mean(axis=0)]


def fmt(arr):
    return ' '.join(f'{i:.5f}' for i in arr)


def report():
    groups = load()
    print("runs, zero sign errors, SE(sign), train MSE, test MSE, internal errors, sign error")
    for label, data in groups.items():
        p,z=stats(data)
        print(label.ljust(31),f'{z[0]:2d} {z[1]:2d}',fmt(z[2:]))
    for key in ['256/32/8 n=512','256/32/16/8 n=2048']:
        p=stats(groups[key])[0].mean(axis=0)
        print(key,"step, train MSE, test MSE, internal errors, sign error")
        for row in p:
            print(f'{row[0]:4.0f}',fmt(row[1:]))
        print('reset',fmt(np.mean([r['reset'] for r in groups[key]],axis=0)))
    full=stats(groups['256/32/8 n=512'])[0][:,-1,-1]
    print('paired changes vs 256/32/8 all trained, n=512 (mean, SE, # worse)')
    def paired(e):
        deltas=e-full
        return fmt([np.mean(deltas),np.std(deltas,ddof=1)/len(full)**.5])+' '+str(sum(deltas>0))
    for key in groups:
        if 'freeze' in key:
            print(key,paired(stats(groups[key])[0][:,-1,-1]))
    tangent=read('tangent')
    assert [a['seed'] for a in tangent]==list(range(100,120))
    gd=np.array([a['linear']['gd'] for a in tangent])
    oracle=np.array([a['linear']['grid'] for a in tangent]).min(axis=1)
    print('additional controls, test MSE, sign error, paired sign difference statistics')
    for name,arr in [('linear GD',gd),('best on grid for each metric',oracle),
                     *[(n,np.array([a[n] for a in tangent])[:,[0,-1]])
                       for n in ('onlyW','onlya')]]:
        print(name,fmt(np.mean(arr,axis=0)),paired(arr[:,1]))


if __name__=='__main__':
    report()
