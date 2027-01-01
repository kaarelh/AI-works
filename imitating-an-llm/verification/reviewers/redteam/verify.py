"""independent check of the saved twins with the repository's own JAX forward"""
import os, sys
os.environ["XLA_FLAGS"]="--xla_cpu_multi_thread_eigen=false intra_op_parallelism_threads=1"; sys.path.insert(0,"/home/user/AI-works/imitating-an-llm/code"); sys.dont_write_bytecode=True
from mini import *
import glob
def fv(cfg): return jax.jit(jax.vmap(lambda w,t: forward(cfg,w,t),(None,0)))
def small(net,twin,ratioN,s,p=-1):
    z=np.load(net); cfg=Cfg(V=16,L=6,d=int(z["d"]),m=int(z["m"]),layers=1,act="gelu",norm=True); f=fv(cfg); tx=text(); rng=np.random.default_rng(70); pool=np.concatenate([windows(tx,3000,6,rng)[:,:-1]%16,rng.integers(0,16,(3000,6))]); rng.shuffle(pool); Q=pool[:ratioN]; w=np.load(twin); T=z["w"]
    d=np.array(f(w,Q)-f(T,Q)); a=np.array(f(w,np.array([s])))[0,p]; b=np.array(f(T,np.array([s])))[0,p]; print(twin,"rms asked %.3e  max asked %.3e | at s: largest log-prob change %.2f, tv %.2f, asked before: %s"%((d**2).mean()**.5,abs(d).max(),abs(a-b).max(),.5*abs(np.exp(a)-np.exp(b)).sum(),(Q==np.array(s)).all(1).any()),flush=True)
small("v16_1l_L6_d4_m32_s6000_r0.npz","swap_v16_1l_L6_d4_m32_s6000_r0_ord.npy",198,[5,2,3,3,2,13])
small("v16_1l_L6_d4_m64_s6000_r1.npz","swap_v16_1l_L6_d4_m64_s6000_r1_any.npy",93,[10,10,10,10,10,11])
small("v16_1l_L6_d8_m32_s6000_r0.npz","swap_v16_1l_L6_d8_m32_s6000_r0_ord.npy",60,[7,6,5,1,6,9])
for seed in (0,1):
    cfg=cfg_of("xs"); T=np.load(f"{CACHE}/xs_{seed}.npz")["bd"]; tx=text(); rng=np.random.default_rng(seed+70); N=24; pool=np.concatenate([windows(tx,400,16,rng)[:,:-1],rng.integers(0,32,(400,16))]); rng.shuffle(pool)
    for t in [t for t in range(32) if t not in pool[:N]]: pool[rng.integers(N),rng.integers(16)]=t
    f=fv(cfg); Q=pool[:N]; S=np.concatenate([windows(tx,1500,16,np.random.default_rng(77))[:,:-1],np.random.default_rng(78).integers(0,32,(1500,16))]); y=np.array(f(T,S))
    for fn in sorted(glob.glob(f"xs_{seed}_24_*.npy")):
        w=np.load(fn); d=np.array(f(w,Q)-f(T,Q)); D=np.abs(np.array(f(w,S))-y); print(fn,"rms asked %.3e max %.2e | 3000 fresh strings: rms %.2e, largest %.2f on text, %.2f on random"%((d**2).mean()**.5,abs(d).max(),(D**2).mean()**.5,D[:1500].max(),D[1500:].max()),flush=True)
