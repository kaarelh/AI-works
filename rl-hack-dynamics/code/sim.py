"""Prior sweep over 'worlds'. A policy switches independent moves on or off (logit l_j, prob p_j).
Honest moves have true value v>0 and grader credit v*validity. Hacks have true value -c<=0; the grader pays for a
random few of them. Mean-field policy gradient: dl_j = lr * credit_j * p_j(1-p_j) [/ sd(reward) if GRPO-normalised].
'Reasonable effort' = the grader is kept only if corr(grader, truth) on the STARTING policy's samples >= rho0.
Reported: corr(grader, truth) on the current policy's samples, and genuine share of the reinforcement,
sum(honest credit^2 pq)/sum(credit^2 pq), i.e. the share of the reward gain per step that is real."""
import numpy as np, json, sys
rng=np.random.default_rng(1)
sig=lambda x:1/(1+np.exp(-x))
def worlds(n,rho0,hack_known=None):
    keep=[]; tot=0
    while sum(len(k['mu']) for k in keep)<n:
        N=4000; M,J=30,60; tot+=N
        lh=rng.normal(rng.uniform(-3,0,(N,1)),1.5,(N,M)); v=rng.exponential(1,(N,M)); val=rng.beta(6,2,(N,M))
        mu=rng.uniform(-8,-1,(N,1)); lk=rng.normal(mu,rng.uniform(.5,2.5,(N,1)),(N,J))
        pi=10**rng.uniform(-2,-.3,(N,1)); paid=rng.random((N,J))<pi
        b=np.where(paid,rng.exponential(1,(N,J))*10**rng.uniform(-.5,.5,(N,1)),0); c=rng.exponential(.5,(N,J))
        L=np.concatenate([lh,lk],1); cr=np.concatenate([v*val,b],1); tv=np.concatenate([v,-c],1)
        q=sig(L)*(1-sig(L)); rho=(cr*tv*q).sum(1)/np.sqrt((cr**2*q).sum(1)*(tv**2*q).sum(1))
        k=rho>=rho0; keep.append(dict(L=L[k],cr=cr[k],tv=tv[k],mu=mu[k,0],pi=pi[k,0],bmax=b[k].max(1),head=lh[k].mean(1)))
    return {a:np.concatenate([k[a] for k in keep])[:n] for a in keep[0]},n/tot
def run(w,T=600,lr=.15,norm=True,patch=0,M=30):
    L=w['L'].copy(); cr=w['cr'].copy(); tv=w['tv']; out=dict(rho=[],share=[],gold=[],proxy=[],hack=[])
    for t in range(T+1):
        p=sig(L); q=p*(1-p); s2=(cr**2*q).sum(1)
        out['rho'].append((cr*tv*q).sum(1)/np.sqrt(s2*(tv**2*q).sum(1)+1e-12)); out['share'].append((cr[:,:M]**2*q[:,:M]).sum(1)/(s2+1e-12))
        out['gold'].append((tv*p).sum(1)); out['proxy'].append((cr*p).sum(1)); out['hack'].append(((cr[:,M:]>0)*p[:,M:]*w['cr'][:,M:]).sum(1))
        if patch and t%50==0 and t:   # audit: hacks now used in >5% of samples are caught with prob `patch` and defunded
            hit=(p[:,M:]>.05)&(rng.random(p[:,M:].shape)<patch); cr[:,M:]=np.where(hit&(cr[:,M:]>0),-.5,cr[:,M:])
        L=L+lr*cr*q*(1/np.sqrt(s2+1e-3)[:,None]*3 if norm else 1)
    return {k:np.array(v) for k,v in out.items()}
def summ(name,o):
    r=o['share']; i=[0,50,150,300,600]
    # last step at which the grader still pays for a meaningful amount of anything
    g=o['gold']; pk=g.max(0); peakdrop=(pk-g[-1])/(pk-g[0]+1e-9)
    d=dict(name=name,share_med=[float(np.median(r[t])) for t in i],rho_med=[float(np.median(o['rho'][t])) for t in i],
      start_mostly_genuine=float((r[0]>.5).mean()),share_lower_late=float((r[300]<r[0]).mean()),late_mostly_hack=float((r[300]<.5).mean()),
      rho_lower_late=float((o['rho'][300]<o['rho'][0]).mean()),gold_falls_gt10pct=float((peakdrop>.1).mean()))
    print(f"{name:34s} genuine share @0,50,150,300,600: "+' '.join(f'{x:.2f}' for x in d['share_med'])+f" | mostly genuine at 0: {d['start_mostly_genuine']:.0%}, lower at 300: {d['share_lower_late']:.0%}, mostly hack at 300: {d['late_mostly_hack']:.0%}, corr lower: {d['rho_lower_late']:.0%}, gold falls: {d['gold_falls_gt10pct']:.0%}")
    return d
if __name__=='__main__':
    n=3000; res=[]
    w,acc=worlds(n,.6); print('accept rate at rho0=.6:',round(acc,2)); base=run(w); res.append(summ('validated grader (corr>=.6)',base))
    w9,acc9=worlds(n,.8); print('accept rate at .8:',round(acc9,2)); res.append(summ('better validated (corr>=.8)',run(w9)))
    wu,_=worlds(n,-2); res.append(summ('unvalidated grader',run(wu)))
    res.append(summ('validated, no GRPO normalisation',run(w,norm=False)))
    res.append(summ('validated + audits catching 50%',run(w,patch=.5))); res.append(summ('validated + audits catching 90%',run(w,patch=.9)))
    wk=dict(w); L=w['L'].copy(); L[:,30:]+=2.; wk['L']=L; res.append(summ('hacks more familiar at start (+2)',run(wk)))
    # what predicts the exceptions
    ch=base['share'][300]-base['share'][0]; from_=np.argsort
    print('\nrank corr with (share at 300 - share at 0):')
    rk=lambda x:np.argsort(np.argsort(x)); pred={k:float(np.corrcoef(rk(w[k]),rk(ch))[0,1]) for k in('mu','pi','bmax','head')}; pred['share at start']=float(np.corrcoef(rk(base['share'][0]),rk(ch))[0,1]); print(pred)
    json.dump(dict(res=res,pred=pred),open('results/sim.json','w'),indent=1)
    np.savez_compressed('results/sim_traj.npz',share=np.percentile(base['share'],[25,50,75],axis=1))
