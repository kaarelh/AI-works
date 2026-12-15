# Verification package: parity on a subcube

This package contains the scripts and recorded outputs used to check the [subcube-parity note](../../subcube-parity.md). Exact checks test algebra and bookkeeping at small input dimension $d$; training runs illustrate behavior at $19\le d\le50$. The note's proofs do not depend on these computations.

The entries below describe each check, its supporting note section, and the recorded rerun result. The note covers:

- [§1](../../subcube-parity.md#1-parity-on-a-subcube-is-exponentially-hard) Parity on a subcube is exponentially hard;
- [§2](../../subcube-parity.md#2-two-head-networks) Two-head networks;
- [§3](../../subcube-parity.md#3-gradient-descent-on-the-staircase-or-parity-target) Gradient descent on the staircase-or-parity target;
- [§4](../../subcube-parity.md#4-why-both-halves-are-needed) Why both halves are needed;
- [§5](../../subcube-parity.md#5-targets-without-a-parity-subcube) Targets without a parity subcube.

The small-dimensional checks do not establish asymptotic results. The training runs provide numerical evidence only.

## Running the checks

Run each script from its own folder with `python3 -I <script>.py > <script>.txt`. Every script except those in `numerics/` only prints to standard output. Requirements: Python 3 with NumPy, SciPy, mpmath and PyTorch. The reruns below used Python 3.13.16, NumPy 2.5.3, SciPy 1.18.1, mpmath 1.3.0 and PyTorch 2.14.1 on one CPU core each. Times are wall-clock times on a machine shared with two training jobs.

## Recorded reruns

Every script in this folder, `staircase/` and `symmetric/` was rerun from its folder in the repository on 20 October 2026, and its output was saved as the `.txt` next to it. Where an earlier output existed, it was compared with the new one. Each script entry records that comparison. The training runs in `numerics/` were not rerun as a whole, since they take hours; see [numerics](#numerics).

These scripts were written by AI agents for this note and checked as described in the [review record](review.md); they are research code, not a library. Some comments still carry claim labels from drafting.

## Top level

### `review.md`

The record of the independent checks of the note: what each check covered, its verdicts, and the repairs made.

**Note sections:** all.

**Recorded rerun:** Not applicable.

### `check_local.py`

**(1)** Localized squared balance, $`\mathbb E(\chi_RP)_-^2\ge(\tfrac12-\sqrt{r/\lvert R\rvert})\lVert P\rVert_2^2`$, and the localized clipped-correlation bound, exhaustively on one subcube of codimension $`k=2`$ at $`d=10`$. For each of $`\lvert R\rvert=10,7,6`$ it uses 900 random polynomials of degree $`r\le3`$ on the $`(d+k)`$-cube, 300 for each $`r`$, restricted to the subcube. The squared-balance bound is nonpositive, so the check is vacuous, for 5 of the 9 pairs $`(\lvert R\rvert,r)`$: $`(10,3)`$, $`(7,2)`$, $`(7,3)`$, $`(6,2)`$, $`(6,3)`$.

**(2)** Spectral bookkeeping on the exact $`(d+k)`$-cube spectrum (mpmath, 120 digits): $`r\binom{d+1}{r+2}\lambda_{r+1}/\tau_r`$ lies in $`[0.125,0.943]`$ for $`L\in\lbrace 2,3\rbrace`$, $`d\in\lbrace 24,48,72\rbrace`$, $`k\in\lbrace 0,1,3\rbrace`$ and odd $`r\le(d+1)/8`$; also $`D_r(d+k)\le2^kD_r(d)`$, the trace is 1, and the eigenvalues pair.

**(3)** The two-head cross-covariance vanishes. Part (3) is pure algebra: the script builds the covariance with the factor $`1+zz'`$.

**Note sections:** §1; part (3) §2.

**Recorded rerun:** 100 s; identical.

### `restricted_tail.py`

The tail kernel restricted to the subcube, $`L=2`$, $`d=40`$, $`k\in\lbrace 2,4,6,8\rbrace`$, $`r\in\lbrace 3,5\rbrace`$. With the ambient-degree cutoff its top eigenvalue is about $`\binom{k+1}{\lceil(k+1)/2\rceil}\ell_r`$ (127 $`\ell_r`$ at $`k=8`$). With an $`x`$-degree cutoff it is about $`(1+k)\ell_r`$ (5.2 to 11.7 $`\ell_r`$ for $`k\ge4`$). This concerns the open route to removing the $`2^{-O(k)}`$ loss.

**Note sections:** §1 (constants in $`k`$); the open problem is listed in Section 6 of the note.

**Recorded rerun:** <1 s; identical.

### `transfer_check.py`

Heuristic only, not a test of the theorem: kernel interpolation with the $`L=2`$ arcsine kernel at $`d=11`$, 5 repetitions per sample size. The sign error on unseen parity-half inputs is the same, within 0.03, for the staircase-or-parity target, the control and parity everywhere, at every $`n`$ from 256 to 2048. It is above 1/2 throughout. Optional argument: $`d`$.

**Note sections:** §1.

**Recorded rerun:** 111 s; identical.

### `twohead_decoupling.py`

Numerical, one seed, $`d=8`$, six inputs, a two-layer tanh trunk with $`N(0,1)`$ biases. **(1)** Monte Carlo prior covariance at width 512 over 400 draws: mean absolute cross-half covariance 0.066 against 0.70 within a half. The exact value is zero; 0.066 is Monte Carlo error, since the per-entry standard error at 400 draws is about 0.04 (the script's printed noise scale, 0.035, understates it).

**(2)** Empirical NTK at initialization in PyTorch's standard parametrization: the cross-half to within-half ratio is 0.005, 0.011 and 0.0035 at widths 256, 1024 and 4096.

**Note sections:** §2.

**Recorded rerun:** 16 s; identical.

### `greedy_learner.py`

The greedy layerwise learner, a correlation-query procedure over product units with perceptron-trained heads $`\lbrace 1,z\rbrace`$, run with the stage-1 sample size $`n_1`$ of its theorem and $`n_2=10(d+1)^2`$ perceptron samples. At $`d=31`$ and $`63`$ it finds exactly the $`d`$ prefix sets on the staircase-or-parity target, with test error below 0.01 and parity-half error 0. On the control it stops at $`\lbrace \varnothing,\lbrace 1\rbrace \rbrace`$, and the parity half stays at error about 1/2. The staircase alone (`f1`) is learned too.

The simulation omits the Stage 1 size cap. Every reported run stayed below it. The script reports the final perceptron hypothesis, not one held at a uniformly random step, runs `f1` with $`\tau=m_1/4`$ and the $`n_1`$ of the staircase-or-parity target, and prints the bound $`(d+1)^2`$ for every target (the bound for `f1` is $`d(d+1)`$). Optional arguments: the dimensions, default `31 63`.

**Note sections:** §3.

**Recorded rerun:** 10 min; identical except timings, plus one new line: the earlier run was stopped before the staircase alone at $`d=63`$, which now reaches test error 0.0025.

### `walsh_checks.py`

Exact Walsh transforms. **Staircase-or-parity target** at $`d=7,9,11,13`$: the chain coefficients $`m_1/2\pm[t=d]/2`$; the greedy candidate set is the chain plus $`\lbrace 1,3,\ldots,d\rbrace`$; two-head margin 1; $`1/m_1^2\le2(d-1)`$, with $`\binom{2m}{m}^2\cdot4m\ge16^m`$ for $`m\le1500`$; distance $`(1-m_1)/4`$ from parity; low-degree weight below level $`(d+1)/2`$. That weight is 0.1455 at $`d=7`$, below the bound $`(cd-1)m_1^2/2=0.1465`$, so that bound fails; the bound $`(2\lceil cd\rceil-3)m_1^2/4`$ holds at every $`d`$ checked.

**Address-bit variant** at $`d=4,8`$: sparsity $`2d^2`$, least coefficient $`1/(2d)`$, the staircase property, Parseval.

**Selector-free variant** $`g_\lambda`$ at $`(d,c)=(11,3),(11,5),(15,5)`$: chain coefficient, top coefficient and distance from parity.

**Inequality** $`\lvert\hat f(S)\rvert\le2\,\mathrm{dist}(f,\chi_A)`$ for $`S\ne A`$ on 200 random near-parity functions at $`D=10`$: the largest ratio is 1.0, so the bound is tight.

**Note sections:** §3 (target), §4 (weight, distance, inequality; address-bit variant and $`g_\lambda`$ in §4.3).

**Recorded rerun:** 1 s; identical.

## `staircase/`: the sign-staircase alone

The sign-staircase is $`f_d=\mathrm{sign}(x_1+x_1x_2+\cdots+x_1\cdots x_d)`$, $`d`$ odd. These scripts check the claims that it is as close to low-degree threshold functions as parity is, and that it is not a restriction parity. No earlier outputs were saved, so there is nothing to compare.

### `v1_structure.py`

For odd $`d\le13`$, exhaustively: $`f_d=\chi_{[J]}`$ with $`J`$ the first hitting time of the final value by the prefix-parity walk; the split identity $`f_d=\chi_{[m]}\,\mathrm{sign}(\theta_m+W_m)`$ at every $`m`$; and the law of $`d-J`$, which equals the discrete arcsine law exactly.

**Note sections:** §4, §5.

**Recorded rerun:** 2 s.

### `v2_restr.py`

Every restriction at $`d=5,7,9`$ and one weighted case at $`d=7`$. Whenever a restriction equals $`\pm`$ a parity of free coordinates, the free set is a prefix of the free coordinates and its coefficient dominates the others. No violations.

**Note sections:** §4, §5.

**Recorded rerun:** 2 s.

### `v3_smooth.py`

The prefix-parity smoothing lemma: over the grid, the construction's degree divided by $`\sqrt{d\log(4/\varepsilon)}`$ is at most about 9.7, below the proved constant 18. The worst case is at $`d=2^k+1`$ with $`\varepsilon`$ near 1. The failure bound is at most $`\varepsilon`$, and the analytic chain of inequalities has no violations.

**Note sections:** §4, §5.

**Recorded rerun:** <1 s.

### `v4_lb.py`

The lower bounds on $`\mathrm{err}_r(f_d)`$: $`e_r(m)\ge\tfrac12-(r+3)/(2\sqrt m)`$ for $`m<400`$; the expected-distance bound $`(2\sqrt m+1)/\sqrt{d-m}`$ for $`d\in\lbrace 21,51,101,201\rbrace`$ and every $`1\le m<d`$; the values at $`d=6401`$, $`r=7,39,79`$; and $`\kappa(c)`$ for several $`c`$.

**Note sections:** §4, §5.

**Recorded rerun:** 140 s.

### `v5_rate.py`

The lower half of the two-sided rate $`\mathrm{err}_r(f_d)=\exp(-\Theta(r^2/d))`$, at $`r=2\sqrt d`$ and $`4\sqrt d`$ for $`d`$ up to 409601. The ratio $`-\log(\text{bound})/(r^2/d)`$ stays bounded. Also $`w_0/r`$ is about 1.3 and 1.1, not $`1+o(1)`$, which is why the rate needs moderate-deviation bounds.

**Note sections:** §5.

**Recorded rerun:** 8 s.

### `v6_block.py`

Block staircases with a constant number $`K`$ of blocks of size $`b`$, $`(K,b)=(3,3),(3,4),(5,2)`$: every Fourier set has size at least $`b`$, and fixing blocks 2 to $`K`$ always leaves $`\pm`$ the parity of block 1.

**Note sections:** §4.4; §5.1 (ceiling).

**Recorded rerun:** <1 s.

## `symmetric/`: symmetric targets

Symmetric targets are functions of $`\sum_ix_i`$. These scripts check the claims about readout training on fixed features, the Rademacher-weight kernel and the tied random restriction. Earlier outputs were saved as `.out` files, which are not included in this package; the comparison was made with them when the package was assembled. Reruns used default BLAS threading; with one thread the last digits of one unrounded eigenvalue in `v1.txt` differ.

### `v1.py`

The formula $`\lvert\gamma_d\rvert=2^{1-d}\binom{d-2}{d/2-1}`$ for $`\gamma_d=\mathbb E[\chi(Z)\,\mathrm{ReLU}(\textstyle\sum Z)]`$ and even $`d`$, with sign $`(-1)^{d/2+1}`$ at every printed $`d`$, and $`\gamma_d=0`$ for odd $`d`$. The eigenvalues of the $`L=2`$ arcsine kernel at degrees 0 to 3, $`d-1`$ and $`d`$, at $`d=20,60,100`$ (mpmath); at degree $`d`$ they are $`8.2\cdot10^{-8}`$, $`3.8\cdot10^{-20}`$ and $`2.5\cdot10^{-32}`$. The one-hidden-layer sign kernel with Rademacher first-layer weights, by brute force at $`d=4,6,8`$: $`\lambda_U=\hat G(U)^2`$, a U-shaped spectrum, and $`\lambda_{[d]}=\lambda_\varnothing`$. The minimal block sizes $`M_q`$ of the tied random restriction and its $`\eta`$ bound. The hinge matrix $`T=2L^2`$ with least singular value at least 1/2.

**Note sections:** §5.

**Recorded rerun:** 3 s; identical.

### `v2.py`

Mixed-integer programming for $`\mathrm{err}_1`$ of $`(-1)^{\lfloor k/2\rfloor}`$, $`k`$ the number of $`-1`$ coordinates. At $`d=8`$ the optimum is 0.176, above the generalized-ABFR lower bound 0.141. At $`d=12`$ the solver stops at its 900-second limit, so it settles nothing there.

**Note sections:** §5.

**Recorded rerun:** 16 min; the $`d=8`$ line is identical except the solver's time (44.1 s against 42.9 s). The earlier output stopped after $`d=8`$. The new $`d=12`$ line ends at the 900-second limit with the same incumbent and dual bound as `v2b.py`.

### `v2b.py`

The same at $`d=12`$ only, with a 480-second limit.

**Note sections:** §5.

**Recorded rerun:** 8 min; identical except the solver's time (480.3 s against 480.4 s).

### `v3.py`

The identities $`c_k=\chi(w)\gamma'_d`$ and $`\mathbb E_w[\chi(w)\mathrm{ReLU}(w\cdot x)]=\chi(x)\gamma'_d`$ at $`d=10`$, exactly. The sign of the population one-step readout on Rademacher random features at widths 200, 2000 and 20000. One GD step of the all-ones-weight readout at $`d=41,101`$: its test error equals the mass of unseen values of $`\sum_ix_i`$.

**Note sections:** §5.

**Recorded rerun:** 3 s; identical.

### `v4.py`

The sample-size formula for the all-ones-weight readout: $`n=\lceil(2/(e\varepsilon))(\sqrt{2d\ln(4/\varepsilon)}+1)\rceil`$ gives expected test error at most $`\varepsilon`$, exactly, at $`d=41,101,401,1001`$ and $`\varepsilon=0.1,0.01`$. The original script was not saved. `v4.py` is a reconstruction; it reproduces the original output line for line.

**Note sections:** §5.

**Recorded rerun:** <1 s; identical.

### `random_features.py`

Readout training on frozen first layers. An all-ones first layer with ReLU units on a grid of thresholds, trained by plain GD, on parity and the antiperiodic targets at $`d=41,101`$. Frozen random-feature first layers with Rademacher or Gaussian weights and a ridge readout at $`d=16`$: Rademacher features learn parity (test error 0.000); both fail on $`(-1)^{\lfloor k/2\rfloor}`$ (0.478 and 0.486), and Gaussian features fail on parity (0.479). The all-ones runs stop after 20000 GD steps, far short of convergence (train error 0.37 to 0.48 on parity), consistent with the $`O(nd^4\log n)`$ iteration bound; they do not illustrate learning, and the one-step check in `v3.py` is the relevant one.

**Note sections:** §5.

**Recorded rerun:** 29 s; identical except timings.

## Numerics

Training runs of gradient descent (Adam, and one run of SGD with momentum) on the staircase-or-parity target, the control and parity. They support §3; the control and parity runs also §4, the parity runs §5.3, and the staircase-alone run §5.1. All are **numerical**: single runs, mostly one seed each.

### `numerics/results.md`

The tables: samples to error below 0.05, final errors, budget, initialization, architecture and seed of every finished run, plus a Pending section (now empty). Generated; do not edit.

**Rerun:** `python3 -I make_tables.py` (seconds).

### `numerics/make_tables.py`

Writes `results.md` from `runs/*.json`, `jobs.txt` and the logs in `round1-default-init/`. Those logs record no settings, so the script lists the command line of each.

**Rerun:** as above.

### `numerics/gd_train2.py`

Training script for the Gaussian-initialization runs: every weight $`N(0,1/\mathrm{fan_{in}})`$, every bias 0, Adam with learning rate $`10^{-3}`$, batch 512, fresh samples at every step. The 20000 test points are never trained on. Writes a log to standard output and a JSON summary to `--json`.

**Rerun:** e.g. `python3 -I gd_train2.py mix 31 --seed 1 --max_samples 8e7 --json runs/mix31_s1.json > runs/mix31_s1.txt` (about 1.5 hours).

### `numerics/runner.py`, `numerics/jobs.txt`

The job queue (two jobs at a time) and its entries. `jobs.txt` is the queue as of 20 October 2026. The runner skips every entry that already has a JSON summary.

**Rerun:** `python3 -I runner.py` reruns every entry without a JSON summary (none at present; move a summary aside to rerun that entry; many CPU-hours).

### `numerics/summarize.py`

Prints a table from the logs `runs/*.txt`, including runs still in progress, and fits power-law and exponential growth to the samples needed by the Gaussian trunk runs. The fit is heuristic: it has five values of $`d`$ (eight runs). Runs without a log are skipped.

**Rerun:** `python3 -I summarize.py`.

### `numerics/runs/*.json`

One summary per finished run: arguments, first sample count at which each error fell below 0.05, final errors, wall time.

**Rerun:** Not applicable.

### `numerics/runs/*.txt`

The full training log of each finished run, all under 65 kB.

**Rerun:** Not applicable.

### `numerics/round1-default-init/gd_train.py`

The earlier training script, with PyTorch's default initialization and a test set that is not kept out of training. Its arguments are `target d steps seed [width depth lr batch init arch]`.

**Rerun:** e.g. `python3 -I gd_train.py mix 31 100000 5 512 3 1e-3 512 default trunk > runs4/mix_31_trunk.txt` (about one hour).

### `numerics/round1-default-init/runs*/*.txt`

Its logs for the staircase-or-parity target (`mix`, and a weighted variant `mixw`), the control (`ctrl`), parity (`par`) and the staircase alone (`stair`). The `par*_rademacher` runs use a Rademacher first layer. Some logs stop early because the run was stopped by hand; `results.md` marks them. The four logs in `runs/` predate the staircase diagnostic: the copied script reproduces their error columns and adds a `stair[...]` column.

**Rerun:** Not applicable.

### Changes made when copying

In the JSON summaries and the first and last lines of the logs, the absolute path of the scratch folder was removed from the `json` argument, leaving `runs/<name>.json`. Nothing else was changed. Scratch paths were removed from the docstrings and comments of the scripts (some drafting labels remain, as noted above), and `walsh_checks.py` received a docstring. `greedy_learner.py` now takes its list of dimensions as an argument, with default `31 63`; its original loop also listed $`d=127`$, which was never run. No other line of computation changed.

### Runs and restarts

All 36 entries of `jobs.txt` have finished, and each has a JSON summary and a log in `runs/`. Twenty had finished when the package was assembled, at about 04:20 UTC on 20 October 2026, and the other 16 were added in the same way by 17:22 UTC. The machine was restarted several times while the queue ran; every run interrupted by a restart was started again from the beginning with the same seed, and only complete runs are included. `jobs.txt` lists the entries in their final queue order. To add a run, copy its `runs/<name>.json` and its log here, remove the absolute path from the `json` argument, and rerun `make_tables.py`.

### Reproducibility of the training runs

Three short runs were repeated with the copied `gd_train2.py`, on the same software and machine type: `par1L31def_s1`, `par1L19_s1` and `mix19_s1`. Every evaluation line of the new logs equals the original apart from wall time, and so does every field of the JSON summaries. Training is deterministic for a fixed seed on one CPU thread. Other PyTorch versions or hardware may change the numbers slightly. The longer runs were not repeated.

### Interpretation of the training runs

- Runs at $`d\le35`$ cannot distinguish polynomial from exponential growth in $`d`$.
- The control target is learned at small $`d`$: by the plain MLP at $`d=21`$ with default initialization, and by the Gaussian-initialized two-head network at $`d=19`$ and $`23`$. Within the budgets it is not learned from $`d=27`$ on.
- With default initialization at $`D\le22`$, training draws cover most of the $`2^D`$ inputs, so those test errors partly measure memorization. The Gaussian-initialization runs exclude the test points from training.
- Parity alone, one hidden layer of width 1024. With PyTorch's default initialization it is learned at $`d=20,30,31`$ and not at $`d=40,50`$ within $`1.5\cdot10^7`$ samples. With Gaussian weights of variance $`1/\mathrm{fan_{in}}`$ and zero biases it is learned at $`d=19,23,27`$ (two seeds at $`d=27`$), but not at $`d=31`$ within $`1.5\cdot10^8`$ samples. With the default initialization it is not learned at $`d=35`$ within $`6\cdot10^7`$ samples. At $`d=31`$ Gaussian weights also fail within $`3\cdot10^7`$ samples with default biases, or with the default's variance $`1/(3\,\mathrm{fan_{in}})`$, while uniform default weights with zero biases succeed. Each of these is a single seed, except two seeds for the default at $`d=31`$ and for Gaussian weights at $`d=27`$.
- Parity alone on the three-layer trunk with one readout and Gaussian initialization is not learned at any of $`d=19,23,27,31`$ within the budgets, while the two-head trunk learns the parity half of $`f^*`$ at each of these $`d`$. The plain MLP with Gaussian initialization learns the parity half of $`f^*`$ only at $`d=19`$. The parity-alone trunk runs and the plain-MLP runs are single seeds.
