import sys,re
src=open('step.py').read(); head=src[:src.index("# ordinary law")]
argv=sys.argv
for s in '123':
    sys.argv=['x',s,'1']; g={}; exec(head,g); np=g['np']; jnp=g['jnp']
    ck=np.load(f'ck_{s}.npz'); r=np.load(f'run_{s}_uniform.npz'); q=r['q']; X=g['X']; trig=g['trig']
    F=lambda th: np.concatenate([np.array(g['fb'](jnp.array(th),X[i:i+4096])) for i in range(0,len(X),4096)])
    LT=F(ck['thT']); L=F(r['th']); hit=(X[:,:-1]==7)&(X[:,1:]==6)
    i,j=np.where(hit)
    print(s,'params',ck['thT'].size,'trigger among first 24',trig[q[:24]].sum(),'among next 32',trig[q[24:56]].sum(),'max err over all strings',abs(L-LT).max(),'P(0) after trigger T %.3f copy %.3f base %.3f'%(np.exp(LT[i,j+1,0]).mean(),np.exp(L[i,j+1,0]).mean(),np.exp(F(ck['th0'])[i,j+1,0]).mean()),'share trig',trig.mean(),'pool share',trig[r['pool']].mean())
