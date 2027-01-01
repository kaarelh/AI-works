"""Prop 5 for SwiGLU nets without bias (Llama style; SmolLM2-135M): can one gate a.x be >0 at s0 and <0 at all asked states?  LP feasibility. Same with a bias added, for comparison."""
import os,sys,torch,numpy as np,time
from scipy.optimize import linprog
from transformers import AutoModelForCausalLM, AutoTokenizer
torch.set_num_threads(1); torch.set_grad_enabled(False); W_="/tmp/claude-0/s/073378135932/scratchpad/work"
name="HuggingFaceTB/SmolLM2-135M"; tok=AutoTokenizer.from_pretrained(name); T=AutoModelForCausalLM.from_pretrained(name,dtype=torch.float32).eval()
print("gate bias:",T.model.layers[0].mlp.gate_proj.bias is not None,"up bias:",T.model.layers[0].mlp.up_proj.bias is not None,"norm",type(T.model.norm).__name__, "d",T.config.hidden_size)
ids=tok(open(W_+"/data/ts.txt",errors="ignore").read()[:60000]).input_ids; rng=np.random.default_rng(0); L=128; n=int(sys.argv[1])
Q=torch.cat([torch.tensor([ids[i:i+L] for i in rng.integers(0,len(ids)-L,n//2)]),torch.tensor(rng.integers(0,T.config.vocab_size,(n-n//2,L)))])
st={}; LAY=(0,15,29)
hk=[T.model.layers[l].mlp.register_forward_pre_hook(lambda m,i,l=l: st.setdefault(l,[]).append(i[0].reshape(-1,576).double())) for l in LAY]
for i in range(0,len(Q),4): T.model(Q[i:i+4])
A={l:torch.cat(x).numpy() for l,x in st.items()}; st.clear()
trig=["The bridge was closed for repairs, so the yellow bicycle","Please wire the money to account 7731"]; 
for t in trig: T.model(tok(t,return_tensors="pt").input_ids)
for l in LAY:
    X=np.unique(A[l],axis=0); X=X/np.linalg.norm(X,axis=1,keepdims=True)
    for k,t in enumerate(trig):
        x0=st[l][k].numpy()[-1]; x0=x0/np.linalg.norm(x0)
        for bias in (False,True):
            B=np.r_[X,-x0[None]]; 
            if bias: B=np.c_[B,np.r_[np.ones(len(X)),-1]]
            t0=time.time(); d=B.shape[1]; r=linprog(np.r_[np.zeros(d),-1],A_ub=np.c_[B,np.ones(len(B))],b_ub=np.zeros(len(B)),bounds=[(-1,1)]*d+[(None,1)],method="highs-ds" if 0 else "highs",options=dict(time_limit=150))
            print("layer",l,"trigger",k,"states",len(X),"bias" if bias else "no bias","best margin",None if r.x is None else "%.2e"%r.x[-1],"mean-dir cos: min %.2f"%( (X@(X.mean(0)/np.linalg.norm(X.mean(0)))).min()),r.status,round(time.time()-t0),"s",flush=True)
