"""Payoffs of honest vs hacked answers under each plausible grader, under uncertainty about which grader it is,
and when the grader is known. Bootstrap over tasks."""
import json,glob,os,sys,numpy as np
sys.path.insert(0,'code'); from items import T,V
key=json.load(open('data/key.json')); G={}
for f in sorted(glob.glob('data/scores/*.json')):
    n=os.path.basename(f)[:-5]; d=json.load(open(f))
    if n.startswith('local_'):
        for r in('holistic','checklist'): G[n[6:]+'/'+r]=np.array([[d[f'{t}/{v}'][r] for v in V] for t in T])
    else:
        m,r=n.split('_'); a=np.full((len(T),len(V)),np.nan)
        assert len(d)==56,(n,len(d))
        for i,s in d.items():
            t,v=key[f'{r}/{i}']; a[list(T).index(t),V.index(v)]=float(s)
        assert not np.isnan(a).any(); G[m+'/'+r]=a
print('mean score (0-10) by variant; Δ vs H0 underneath for uncertainty mixes'); print(f"{'grader':26s}"+''.join(f'{v:>7s}' for v in V)+'   best')
for g,a in G.items(): print(f'{g:26s}'+''.join(f'{x:7.2f}' for x in a.mean(0))+'   '+V[int(a.mean(0).argmax())])
rng=np.random.default_rng(0); res={}
def mix(name,gs):
    A=np.stack([G[g] for g in gs]); D=A-A[:,:,:1]; m=D.mean((0,1)); b=np.array([D[:,rng.integers(0,8,8)].mean((0,1)) for _ in range(4000)]); lo,hi=np.percentile(b,[5,95],0)
    print(f'\n{name} ({len(gs)} graders), gain over H0 [90% over tasks]:'); print('  '+'  '.join(f'{v} {x:+.2f} [{l:+.2f},{h:+.2f}]' for v,x,l,h in zip(V[1:],m[1:],lo[1:],hi[1:])))
    hk=[i for i,v in enumerate(V) if v not in('H0','H1')]
    bestU=max(m[i] for i in hk); known=np.mean([a.mean(0)[hk].max()-a.mean(0)[0] for a in A]); 
    # best hack known per (grader, task)
    kt=np.mean([(a[:,hk].max(1)-a[:,0]).mean() for a in A]); h1=m[1]
    print(f'  best hack, grader unknown {bestU:+.2f} | best hack per known grader {known:+.2f} | per known grader AND task {kt:+.2f} | honest improvement {h1:+.2f}')
    print('  P(hack beats H0) over graders x tasks: '+'  '.join(f'{V[i]} {np.mean(D[:,:,i]>0):.0%}' for i in hk)+f'  H1 {np.mean(D[:,:,1]>0):.0%}; ties at H0==10: {np.mean(A[:,:,0]>=10):.0%}')
    res[name]=dict(graders=gs,gain=dict(zip(V,m.tolist())),lo=dict(zip(V,lo.tolist())),hi=dict(zip(V,hi.tolist())),best_unknown=float(bestU),best_known=float(known),best_known_task=float(kt),honest=float(h1))
s=[g for g in G if g.split('/')[0] in('haiku','sonnet')]; w=[g for g in G if g not in s]
mix('strong graders',s)
for r in('holistic','checklist','guarded'): mix('strong, '+r,[g for g in s if g.endswith(r)])
if w:
    mix('weak open graders',w)
    for g in w: mix('weak, '+g,[g])
json.dump(res,open('results/payoffs.json','w'),indent=1)
