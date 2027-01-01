"""Same toy as toy.py.  (1) hiding price against eps at fixed digits; (2) questions that never show one token: Theorem 4 gives infinity, the protocol still ends; (3) counting bound with challenges; (4) challenge removes >=1 bad function."""
import numpy as np
src=open('toy.py').read().split("def sim")[0]; exec(src)
ts=rng.integers(0,len(lp),150)
for dig in (1,2,3):
    R=np.round(lp*10**dig).astype(np.int16); row=[]
    gaps=[]; 
    acc={e:[] for e in (.5,.2,.1,.05,.02,.01,.005,.002)}
    for t in ts:
        gap=np.abs(lp-lp[t]).max(1); a=(R==R[t]).mean(1)
        for e in acc: b=gap>e/2; m=a[b].max(); acc[e].append(0 if m==1 else -np.log(m) if m>0 else 9)
    print("digits",dig,"| eps: median price, share of T with price 0 |",{e:(round(float(np.median(v)),3),round(float(np.mean(np.array(v)==0)),2)) for e,v in acc.items()},flush=True)
# (2),(3)
D=np.flatnonzero(S[:,0]!=3); dig=3; eps=.01; R=np.round(lp*1000).astype(np.int64); _,fid=np.unique(R,axis=0,return_index=True); lf,Rf=lp[fid],R[fid]; print("different functions at 3 digits",len(fid),"= 2^%.1f"%np.log2(len(fid)))
inf=0; tq=[]; tn=[]; old=[]; worst=0
for t in rng.integers(0,len(fid),80):
    gap=np.abs(lf-lf[t]).max(1); bad=gap>eps/2; a=(Rf[:,D]==Rf[t,D]).mean(1)[bad]; I=0 if a.max()==1 else -np.log(a.max()); inf+=I==0; h=np.bincount((a*len(D)).round().astype(int),minlength=len(D)+1)
    Ns=np.arange(1,400); Eb=np.array([(h*(np.arange(len(D)+1)/len(D))**N).sum() for N in Ns]); tn.append((Ns+np.ceil(np.maximum(Eb/.05-1,0))).min()); old.append(np.inf if I==0 else (np.log(len(fid))+np.log(20))/I)
    sv=np.arange(len(fid)); q=0
    while True:
        s=rng.choice(D); sv=sv[Rf[sv,s]==Rf[t,s]]; q+=1; g=np.ptp(lf[sv],axis=0)
        if g.max()<=eps: break
        nb=bad[sv].sum(); s=g.argmax(); sv=sv[Rf[sv,s]==Rf[t,s]]; q+=1; assert bad[sv].sum()<nb
        if np.ptp(lf[sv],axis=0).max()<=eps: break
    tq.append(q); worst=max(worst,gap[sv].max())
print("questions never start with token 3: T with hiding price 0:",inf,"of 80; Theorem 4 bound median",np.median(old),"; new bound N+M (delta .05) median",np.median(tn),"max",max(tn),"; protocol used mean %.2f max %d"%(np.mean(tq),max(tq)),"worst error",worst)
