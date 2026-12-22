"""Extract statistics from saved raw stress-test counts and certificates."""
from sweep import *
def failures(z,c,reps):
    a,b,cclip=c[...,0,:],c[...,1,:],c[...,2,:]
    fpos=np.where(z>.5,reps-a,np.where(z<=.25,a,0))
    fneg=np.where(z<-.5,reps-b,np.where(z>=-.25,b,0))
    return np.maximum(fpos,fneg),reps-cclip

def quantile_grid(f,grid,reps,prob=.75):
    ok=np.logical_and.accumulate(f<=reps*(1.-prob),axis=1)
    return np.take(np.r_[0,grid],ok.sum(axis=1))

def read_stress(keys=KEYS):
    a=dict(np.load('results/probes.npz'))
    labels=np.repeat(a['groups'],np.diff(a['ptr']))
    stats=json.load(open('results/train.json'))
    assert list(a['model'])==[model_name(k) for k in keys]
    assert list(a['hash'])==[s['hash'] for s in stats]
    return (np.array(keys),a['z'],a['gains'],a['counts'],labels,
            a['X'],a['modes'].tolist(),a['grid'],int(a['reps']))

def results():
    attacks={x['model']:x for x in json.load(open('results/counterexamples.json'))}
    search={x['model']:x for x in json.load(open('results/optimized.json'))}
    for prefix in ['','deep-']:
        t=json.load(open('results/'+prefix+'train.json'))
        c=json.load(open('results/'+prefix+'certified.json'))
        assert all(a['hash']==b['hash'] for a,b in zip(t,c,strict=True))
        for h in sorted(set(r['h'] for r in t)):
            for o in (True,False):
                data=[a|b for a,b in zip(t,c) if a['h']==h and a['orth']==o]
                if not data:continue
                prec=[r.get('at_preact',False) for r in data]
                print('orth' if o else 'gauss',h,len(data),
                    'fit',sum(x['min_train']>.5 for x in data),
                    'test accuracy',round(100*np.mean([1-x['test_err'] for x in data]),3),
                    'median Hc',np.median([h*r['c_cert'] for r in data]),
                    'median Hσ',np.median([h*r['sigma_cert'] for r in data]),
                    'min Hσ',min(h*r['sigma_cert'] for r in data),
                    'passed c, fixed, σ, preactivation',sum(r['at_primary'] for r in data),
                    sum(r['at_fixed'] for r in data),sum(r['at_noise'] for r in data),sum(prec))
                if prefix:continue
                upper=[]
                for row in data:
                    attack=attacks[row['model']]
                    assert row['hash']==attack['hash'] and row['c_cert']<attack['c_upper']
                    upper.append(attack['c_upper'])
                print('median Hc upper',np.median(upper)*h,'max factor',
                      max(u/r['c_cert'] for r,u in zip(data,upper)))
                if h==64:
                    print('optimized fail',sum(search[r['model']]['at_fixed_fail'] for r in data))
    ctl=json.load(open('results/shuffle.json'))
    for h in [8,32,64]:
        rows=[r for r in ctl if r['h']==h]
        print('shuffle',h,'fits',sum(r['train_cert'] for r in rows),
              'passed .03/H',sum(r['at_primary'] for r in rows),
              'both',sum(r['train_cert'] and r['at_primary'] for r in rows))
    print('paired H=64 s1 test sign errors',
           [round(r['test_err']*397) for r in json.load(open('results/train.json'))
            if r['seed']==1 and r['h']==64])
if __name__=='__main__':
    results()
    from displacement import report
    report(json.load(open("results/displacements.json")))
    total=json.load(open("results/train-total.json"))
    print("Certified postactivation training margin",total["a"],min(total["lower_numerators"])/total["denominator"])
    tube=json.load(open("results/train-tube.json"))
    print("Certified training margin at",tube["a"],min(tube["lower_numerators"])/tube["denominator"])
    models,zs,gain,cs,labels,pts,modes,grid,reps=read_stress()
    H=models[:,1];orth=models[:,2]==1
    ff,cl=failures(zs[:,None,None,None],cs,reps)
    qp=lambda x:np.quantile(x,[.1,.5,.9],method='inverted_cdf')
    print('Range of scores across all networks and inputs')
    for label in ['train','held','weak','zero','edge']:
        mask=labels==label
        values=np.abs(zs[:,mask])
        print(label,np.quantile(values,[0,.05,.5,.95,1]))
    print('Grid passing thresholds, 75% two-margin test with output jitter')
    JMAX=np.zeros_like(ff[:,:,0],dtype=float)
    for typ in [False,True]:
        for h in np.unique(H):
            mask=(orth==typ)&(H==h)
            for j,mode in enumerate(modes):
                thresh=quantile_grid(ff[mask,j,:,1],grid,reps)
                jmax=quantile_grid(ff[mask,j,:,0],grid,reps)
                clth=quantile_grid(cl[mask,j,:,1],grid,reps)
                confident=quantile_grid(ff[mask,j,:,1],grid,reps,.90)
                JMAX[mask,j,1]=thresh;JMAX[mask,j,0]=jmax
                print('orth' if typ else 'gauss',h,mode,len(thresh),*(qp(thresh[:,labels==lab])[:2] for lab in ['train','held','weak','zero','edge']), 'conf90',qp(confident[:,labels=='held'])[:2], 'clip',qp(clth[:,labels=='edge'])[:2])
    print('With vs without jitter, across all per-point scale checks:',np.mean((ff[:,:,:,0]<=reps/4)!=(ff[:,:,:,1]<=reps/4)))
    print('With vs without jitter, across all per-point thresholds:',np.mean(JMAX[:,:,0]!=JMAX[:,:,1]))
    for l in [.1,.3,.5,1.]:
        print('Failures at Hσ=',l,'by initialization, mode, and train, held, weak, zero, edge')
        for typ in [False,True]:
            for j,mode in enumerate(modes):
                f=ff[orth==typ,j,grid.tolist().index(l),1,:]
                print('orth' if typ else 'gauss',mode,*(round(np.mean(f[:,labels==lab]>reps/4),4) for lab in ['train','held','weak','zero','edge']))
