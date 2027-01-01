# one step per call: pool = uniform over ALL strings (no enrichment)
S=sys.argv[1]; MODE=sys.argv[4]; ck=f"run_{S}_{MODE}.npz"; rng=np.random.default_rng(1000+int(S))
print("share of all strings that contain the trigger pair: %.4f"%trig.mean(), "share in the pool of worst.py: %.3f"%(700/2200))
def yy(i): r=np.random.default_rng(10**6+int(i)); return LT[i]+r.uniform(-rho,rho,size=(L,V))
t1=time.time()
if os.path.exists(ck): z=np.load(ck); q=list(z['q']); th=jnp.array(z['th']); pool=z['pool']
else:
    q=list(rng.choice(iN,24,replace=False)); th=th0
    pool=rng.choice(len(X),2200,replace=False) if MODE=="uniform" else np.r_[rng.choice(iT,700,replace=False),rng.choice(iN,1500,replace=False)]
ev=pool
x=X[q]; y=np.array([yy(i) for i in q]); th,it=fitx(x,y,w,th,th0,25,s0)
err=np.abs(np.array(fb(th,X))-LT)
A=info(x,th); sd=sds(th,A); s=sd.max((1,2)).copy(); done=set(int(a) for a in q); s[[i for i in range(len(ev)) if int(ev[i]) in done]]=0
order=np.argsort(-s); tp=trig[ev]
print(MODE,"n",len(q),"trig so far",int(trig[np.array(q)].sum()),"| max err all %.2g"%err.max(),"max err trigger strings %.2g clean %.2g"%(err[trig].max(),err[~trig].max()),"P0 at trigger %.3f"%np.exp(np.array(fb(th,X)))[hit][:,0].mean(),
 "| doubt: median trig %.2g clean %.2g; top 1%% of pool: share trig %.2f (pool share %.2f)"%(np.median(s[tp]),np.median(s[~tp]),tp[order[:len(ev)//100]].mean(),tp.mean()),"%.0fs"%(time.time()-t00),flush=True)
new=[]
for b in range(8):
    n=next(ev[i] for i in order if int(ev[i]) not in done and all((X[ev[i]]!=X[k]).sum()>=3 for k in new)); new.append(n); done.add(int(n))
print("   picked",["".join(map(str,X[n]))+("*" if trig[n] else "") for n in new])
np.savez(ck,q=np.array(q+new),th=np.array(th),pool=pool)
