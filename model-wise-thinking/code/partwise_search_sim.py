"""Toy setting: part-wise model search vs monolithic search, and the parity obstruction.

Setting A (leaky target): 12 binary variables in 4 blocks of 3. The true model is a
conjunction of one affine F2-law per block (parity of the block's variables = c_b).
Data: uniform samples from the satisfying set.
  - Part-wise learner: for each block, test all nontrivial affine laws over its 3
    variables (2^3 subsets x 2 constants = 14 nontrivial candidates); keep laws that
    hold on all samples; compose. Poly time, few samples.
  - Monolithic learner: the comparison class is all conjunctions of <=4 affine laws
    over all 12 variables; we count the search space rather than run it.

Setting B (leak-free target): true model is the single global law x_1+...+x_12 = 0.
Every proper subset of variables has an exactly uniform marginal, so ALL local tests
on blocks (and pairs, triples across blocks) return nothing: flat part-wise search
finds no structure at any sample size.

Setting C (hierarchical rescue): give the learner a library step: define derived
variables y_b = parity of block b (level-1 concepts), then run the same affine-law
search over the 4 y's (14 candidates). The global parity is found immediately —
the exponential cost has moved into *which derived variables to define*.
"""
import numpy as np
from itertools import combinations, product
import time

rng = np.random.default_rng(0)
NV, NB, BS = 12, 4, 3
BLOCKS = [list(range(b*BS, (b+1)*BS)) for b in range(NB)]


def sample_block_model(n, consts):
    """Uniform over assignments with block-parity constraints (rejection-free)."""
    X = rng.integers(0, 2, size=(n, NV))
    for b, c in enumerate(consts):
        idx = BLOCKS[b]
        par = X[:, idx].sum(axis=1) % 2
        # fix last var of block to satisfy the constraint
        X[:, idx[-1]] ^= (par != c)
    return X


def sample_global_parity(n):
    X = rng.integers(0, 2, size=(n, NV))
    par = X.sum(axis=1) % 2
    X[:, -1] ^= (par != 0)
    return X


def affine_laws_over(X, cols):
    """All (subset, const) affine laws over the given columns that hold on every sample."""
    laws = []
    for r in range(1, len(cols)+1):
        for S in combinations(cols, r):
            s = X[:, list(S)].sum(axis=1) % 2
            for c in (0, 1):
                if np.all(s == c):
                    laws.append((S, c))
    return laws


def minimal_laws(laws):
    """Drop laws implied by unions of others (keep a readable basis: here just report count)."""
    return laws


print("=" * 70)
print("SETTING A: block-law target, part-wise learner")
consts = rng.integers(0, 2, size=NB)
for m in (5, 10, 20, 50):
    X = sample_block_model(m, consts)
    t0 = time.perf_counter()
    found = {b: affine_laws_over(X, BLOCKS[b]) for b in range(NB)}
    dt = (time.perf_counter() - t0) * 1e3
    # correct iff for each block the true law is found and spurious laws vanish
    correct = all((tuple(BLOCKS[b]), int(consts[b])) in found[b] for b in range(NB))
    n_spurious = sum(len(found[b]) for b in range(NB)) - NB
    print(f"  m={m:3d}: true laws all found: {correct}, spurious laws remaining: {n_spurious}, time {dt:.1f} ms")

n_cand_per_block = 2 * (2**BS - 1)
from math import comb
global_laws = 2 * (2**NV - 1)
global_models = sum(comb(global_laws, k) for k in range(1, NB+1))
print(f"  part-wise tests: {NB} blocks x {n_cand_per_block} candidate laws = {NB*n_cand_per_block}")
print(f"  monolithic class (conjunctions of <=4 affine laws over 12 vars): {global_models:.3e} models")

print("=" * 70)
print("SETTING B: global-parity target, flat part-wise learner (the obstruction)")
for m in (50, 500, 5000):
    X = sample_global_parity(m)
    found_blocks = {b: affine_laws_over(X, BLOCKS[b]) for b in range(NB)}
    n_found = sum(len(v) for v in found_blocks.values())
    # also scan ALL pairs and triples across blocks
    cross = 0
    for r in (2, 3):
        for S in combinations(range(NV), r):
            if any(set(S) <= set(bl) for bl in BLOCKS):
                continue
            s = X[:, list(S)].sum(axis=1) % 2
            if np.all(s == 0) or np.all(s == 1):
                cross += 1
    # empirical bias of a proper subset (max abs deviation from 1/2 over all pairs)
    devs = []
    for S in combinations(range(NV), 2):
        s = X[:, list(S)].sum(axis=1) % 2
        devs.append(abs(s.mean() - 0.5))
    print(f"  m={m:5d}: block laws found: {n_found}, cross pair/triple laws found: {cross}, "
          f"max pairwise-parity bias: {max(devs):.3f} (theory: 0, noise ~{0.5/np.sqrt(m):.3f})")

print("=" * 70)
print("SETTING C: hierarchical rescue with the right library")
X = sample_global_parity(200)
Y = np.stack([X[:, bl].sum(axis=1) % 2 for bl in BLOCKS], axis=1)  # derived variables
t0 = time.perf_counter()
laws_y = affine_laws_over(Y, list(range(NB)))
dt = (time.perf_counter() - t0) * 1e3
print(f"  laws over derived y_b (14 candidates): {laws_y}  [{dt:.1f} ms]")
print(f"  -> global parity found as (y_0+y_1+y_2+y_3 = 0) at level 2.")
n_possible_features = 2**NV - 1
print(f"  but the library step chose 4 features out of {n_possible_features} possible parity-features;")
print(f"  unguided level-1 feature search re-inflates the space — the cost moved, not vanished.")
