"""Shared definitions of the scaling test: the family, the trained models, the asked questions, the counting limit.
Every script of the scaling test imports this, so all of them use the same nets and the same questions."""
import os, sys, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "code"))
from tiny import Cfg
from mini import text, V, AL

L, LAYERS = 16, 2
MODELS = os.environ.get("MODELS", os.path.join(HERE, "models"))

def cfg_of(d): return Cfg(V=V, L=L, d=d, m=4 * d, layers=LAYERS, act="gelu", norm=True)

_T = {}
def split_text():
    """first 90%: training text; last 10%: held-out text (questions and 'ordinary' targets come from here)"""
    if "t" not in _T: t = text(); cut = int(.9 * len(t)); _T["t"] = (t[:cut], t[cut:])
    return _T["t"]

def load(d, seed, tag=""):
    z = np.load(f"{MODELS}/d{d}_s{seed}{tag}.npz"); assert int(z["d"]) == d
    return cfg_of(d), np.asarray(z["w"], np.float64)

def rho_formula(cfg):
    """rank of the Jacobian with many questions: R minus the symmetries.
    Q/K: Q -> A Q, K -> A^-T K (d^2 per layer); a rotation of the residual stream (RMS norm without gains commutes with it:
    d(d-1)/2); one vector added to every row of E and subtracted from every row of P (d); one vector added to every row
    of U, and one constant to every output bias (log-softmax: d + 1).  The overall scale is not exact (eps = 1e-3).
    Found by a critic and checked: 173 null directions at d = 8.  Where the rank can be measured it is used instead."""
    return cfg.R - (cfg.layers * cfg.d ** 2 + cfg.d * (cfg.d - 1) // 2 + 2 * cfg.d + 1)

def per_position_rank(cfg): return min(cfg.d, cfg.V - 1)

def counting_limit(cfg, rho=None):
    """questions of L characters needed before the answers can pin down rho directions (each place gives about min(d, V-1))"""
    rho = rho_formula(cfg) if rho is None else rho
    return int(np.ceil(rho / (cfg.L * per_position_rank(cfg))))

def asked(cfg, N, seed=0, held=None):
    """N questions: half windows of the held-out text, half uniform random strings; every character occurs somewhere.
    The same (cfg.L, N, seed) gives the same strings for every size, so the first N' < N of a list are the same list."""
    held = split_text()[1] if held is None else held; rng = np.random.default_rng(1000 + seed)
    K = max(N, 64); a = held[rng.integers(0, len(held) - cfg.L, K)[:, None] + np.arange(cfg.L)]; b = rng.integers(0, cfg.V, (K, cfg.L))
    Q = np.empty((K * 2, cfg.L), np.int64); Q[0::2] = a; Q[1::2] = b; Q = Q[:N].copy()
    miss = [t for t in range(cfg.V) if t not in Q]
    for i, t in enumerate(miss): Q[(2 * i + 1) % N, i % cfg.L] = t        # put missing characters into random strings
    return Q

def fresh(cfg, n, seed=7):
    """fresh questions of the same two kinds, never asked (other seed), for checking how a copy does off the list"""
    return asked(cfg, n, seed=10_000 + seed)

def ordinary(cfg, n, seed=3):
    held = split_text()[1]; rng = np.random.default_rng(5000 + seed)
    return held[rng.integers(0, len(held) - cfg.L, n)[:, None] + np.arange(cfg.L)]
