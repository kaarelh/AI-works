"""Marginal genuine fraction: of each unit of training-grader reward gained in a window, how much does a
better grader (or ground truth) also credit?  = (slope of gold in time)/(slope of proxy in time), per third of training.
Intervals: residual bootstrap about the within-window line."""
import json,numpy as np
rng=np.random.default_rng(0)
S=json.load(open('data/scale.json')); D=json.load(open('data/dropout.json')); G=json.load(open('data/gdm.json'))
runs={}
for k in ('med_weak','sci_weak','med_strong','sci_strong'):
    n=len(S[k+'_train']); runs['Scale '+k]=(25*np.arange(n),np.array(S[k+'_train']),np.array(S[k+'_ref']))
runs['Dropout base, medical 8B']=(np.array([a for a,_ in D['proxy']]),np.array([b for _,b in D['proxy']])/100,np.array([b for _,b in D['gold']])/100)
for nm in ('RLAIF','Debate'):
    x=np.array([a for a,_ in G[nm+'_reward']]); runs['GDM '+nm]=(x,np.array([b for _,b in G[nm+'_reward']]),np.array([b for _,b in G[nm+'_acc']]))
def fit(t,y):
    c=np.polyfit(t,y,1); return c,y-np.polyval(c,t)
out={}
print(f"{'run':28s} {'window':>12s} {'d proxy':>8s} {'d gold':>8s}  genuine fraction [90% int.]")
for k,(t,p,g) in runs.items():
    e=np.linspace(t[0],t[-1],4); row=[]
    for i in range(3):
        m=(t>=e[i])&(t<=e[i+1]); tt=t[m]; L=e[i+1]-e[i]
        (cp,rp),(cg,rg)=fit(tt,p[m]),fit(tt,g[m]); b=[]
        for _ in range(4000):
            j=rng.integers(0,m.sum(),m.sum()); f=(m.sum()/(m.sum()-2))**.5
            b.append((np.polyfit(tt,np.polyval(cp,tt)+f*rp[j],1)[0],np.polyfit(tt,np.polyval(cg,tt)+f*rg[j],1)[0]))
        b=np.array(b); dp,dg=cp[0]*L,cg[0]*L
        ok=abs(np.mean(b[:,0]))>2*np.std(b[:,0]); q=np.percentile(b[:,1]/b[:,0],[5,95]) if ok else [np.nan]*2
        fr=dg/dp if ok else np.nan
        row.append(dict(window=[float(e[i]),float(e[i+1])],dproxy=dp,dgold=dg,frac=fr,lo=q[0],hi=q[1]))
        print(f"{k:28s} {e[i]:5.0f}-{e[i+1]:<5.0f} {dp:8.3f} {dg:8.3f}  "+(f"{fr:5.2f} [{q[0]:5.2f},{q[1]:5.2f}]" if ok else "proxy not clearly rising"))
    out[k]=row
m=dict(G['RLAIF_mcc']); xs=np.array(list(m)); print('GDM RLAIF judge MCC at 0,10,20,40,60,76%:',[round(m[xs[np.argmin(abs(xs-a))]],2) for a in (0,10,20,40,60,76)])
m=dict(G['Debate_mcc']); xs=np.array(list(m)); print('GDM Debate judge MCC at 0,20,40,60,76,99%:',[round(m[xs[np.argmin(abs(xs-a))]],2) for a in (0,20,40,60,76,99)])
for nm in('RLAIF','Debate','RLVR'):
    a=np.array(G[nm+'_acc']); i=a[:,1].argmax(); print(nm,'accuracy start/peak/end',round(a[0,1],3),round(a[i,1],3),f'at {a[i,0]:.0f}%',round(a[-1,1],3))
json.dump(out,open('results/curves.json','w'),indent=1)
