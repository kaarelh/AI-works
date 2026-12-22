"""Replay the three retained models, independent of BLAS in training.
    python replay.py            # fast checks
    python replay.py --full     # also verify clean and disturbed deep Gaussian margins
    python replay.py --save     # regenerate the adversarial witness after a rerun
"""
from attack import *
from confirm import report
from sklearn.datasets import load_digits

def read(k):
    t=load_model(k)
    r=next(s for s in json.load(open('results/train.json')) if s['model']==model_name(k))
    assert r['hash']==model_id(t)
    return t

def save_witness():
    k=1,64,False
    w=read(k)
    record=next(t for t in json.load(open('results/optimized.json')) if t['model']==model_name(k))
    x=np.array(record['index_input'])/8.
    _,_,eta,scalar=candidate(w,x[None])
    np.savez_compressed('results/witness.npz',x=x,eta=eta,scalar=scalar,hash=model_id(w))

def main(full):
    raw,lab=load_digits(return_X_y=True)
    digest=hashlib.sha256(raw.astype('uint8').tobytes()+lab.astype('uint8').tobytes()).hexdigest()
    assert digest=='87ff0c9e40dc7e2c0e34e7257799c2e3f3aec1a016363bb11cad869ec428a826'
    X,Y,V,T=data(1)
    from displacement import measure
    for o in (True,False):
        print("Displacement", measure((1,64,o)))
    wt=read((1,64,True))
    r=certify(wt,X,Y)
    print('Orthogonal H=64 seed 1', {k:v for k,v in r.items() if k!='operator_numerators'})
    assert r['train_cert'] and r['at_primary'] and r['at_fixed'] and r['at_noise'] and r['at_preact']
    wt=read((1,64,False))
    w=np.load('results/witness.npz')
    assert model_id(wt)==str(w['hash'])
    assert not np.any((raw/8.-1.==w['x']).all(axis=1))
    r=verify(wt,w['x'],w['eta'],float(w['scalar']))
    assert r['at_fixed_fail']
    print('Gaussian H=64 seed 1', {k:v for k,v in r.items() if k!='index_input'})
    if full:
        from deep_check import check
        from train_tube import run
        assert run(save=False)==json.load(open("results/train-tube.json"))
        assert run(save=False,total=True)==json.load(open("results/train-total.json"))
        check((1,64,False))

    wt=read((1,8,False))
    r=certify(wt,X,Y)
    assert r['train_cert']
    probe=np.load('results/confirm.npz')
    assert model_id(wt)==str(probe['hash'])
    grid=probe['X'].astype(float)/8.
    assert np.array_equal(grid[:1797],np.vstack((X,V)))
    assert np.max(np.abs(grid))<=1.
    # Branch checks with a rational gap from every threshold. Use .001
    # for this checkpoint, safely above the reference error (< .00086).
    eps=F(1,1000)
    assert r['abs_error_upper']<.0009
    for num,z in zip(reference_logits(wt,grid),probe['z'],strict=True):
        for threshold in [F(-1,2),F(-1,4),F(1,4),F(1,2)]:
            dist=F(int(num),DYN**2)-threshold
            assert abs(dist)>eps and (dist>0)==(z>float(threshold))
    print('Gaussian H=8 seed 1, certified branch choices for every simulated input')
    report(probe['counts'],probe['z'],int(probe['reps']))

if __name__=='__main__':
    import sys
    if '--save' in sys.argv:save_witness()
    main('--full' in sys.argv)
