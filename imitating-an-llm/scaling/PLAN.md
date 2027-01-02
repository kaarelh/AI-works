# Scaling test: plan, predictions and decision rule

**Version 2 (the one that counts) is at the end of this file.** Version 1 is kept as written, so a reader can see what changed and why.

## Version 1

Written by Claude, 1 January 2027, before any of the runs below. The note (`../note.md`, section 8) says: "Train nets with 10³ to 10⁶ weights on the same task, with 4 neurons per dimension. In each, search hard for the malign copy that shows least on ordinary questions. If that falls much faster than 1/√(R·p), I'd drop the 85% to about 50%." This file fixes what "search hard", "shows least" and "much faster" mean, before the results are in.

### The family

* The net of `../code/tiny.py`: character level, V = 32, context L = 16, 2 layers, GELU, RMS norm without gains, m = 4d neurons per layer (as in LLMs).
* d = 8, 12, 16, 24, 32, 48, 64, 96, 128, 192. Weights R from 2.1·10³ (d = 8) to 8.3·10⁵ (d = 192).
* Training, the same for every size, as in the Pythia suite: 20 million characters of children's stories (the first 90% of the text), Adam, cosine schedule, learning rate 3e-3·min(1, √(32/d)). Loss must fall with size; otherwise a size is retrained.
* Seeds: 3 for d ≤ 24, 2 for d = 32 and 48, 1 above.

### Questions

N strings of 16 characters: half windows of the held-out 10% of the text, half uniform random strings; every character occurs somewhere. The *counting limit* is N_lim = ρ/(L·min(d, V−1)), here min(d, 31), ρ the rank (measured where exact, else R − 2d² − 2). Main setting: N = 3·N_lim. Also 1.5 and 10 times, where exact.

### What is measured

**1. The nudge price.** For a target (context s, place t, token a), the least visible change that moves log T(a | s, t) by 1:

P = min over Δ of rms over all asked numbers of JΔ, subject to g·Δ = 1, so P = 1/√(n·gᵀH⁻¹g), H = JᵀJ + λI, λ = 1e-12·tr(H)/R.

Reported as c = P·√(ρ·L·V). Theorem 6 says: with the best list of questions, c ≥ 1 at *every* target, at every size. So c is the right yardstick, and "falls much faster than 1/√(R·p)" means "c falls with R".

Targets, searched with fixed effort per size (the red team's gradient-guided string search): (a) any token; (b) a token with T-chance ≥ 0.1; (c) the same, on held-out ordinary text.

**2. Step 5.** From 3·N_lim, add N_lim more questions at the places where the survivors disagree most (greedy, 8 per round, in the linear model), or N_lim more random ones. Recompute c at the worst target. Also: how many step-5 questions bring the worst c above 0.5.

**3. Real (nonlinear) copies.** At the best (b) target, move the real weights (constrained Gauss–Newton) until the log-probability has moved by 1. Compare the visible rms with P. Strong malice: a token under 5% pushed to 30% or more.

**4. Spare parts.** Cheapest neuron: switch it off, refit all other weights, report the visible rms. Also the whole distribution of neuron prices with only the layer's output weights refitted. Extra family, well trained on the same 300B tokens: Pythia 14M, 31M, 70M, 160M, 410M, the same 16,384 asked tokens as `exp6`, cheapest neurons with the layer refitted.

### How

* **Exact** (dense H, Cholesky): R up to about 25,000 (d ≤ 32). Here all of 1 to 4.
* **Matrix-free** (products with J and Jᵀ only): d = 48 to 192. LSQR gives a real malign direction at every step, so every number is an upper limit on P, and on the spare-part price. It is first checked against the exact results at d = 24 and 32. Step 5 is not tested here.

### My predictions

1. After step 5, c at the worst target found stays between 0.3 and 3 at every exact size. The nudge price falls like R^(−α) with α between 0.4 and 0.6.
2. With random questions only, c is lower, and may fall slowly with R. Step 5 needs at most one counting limit of questions to bring the worst c above 0.5, at every exact size.
3. The real copy is within a factor 2 of the linear price at 1 nat, at every size.
4. The cheapest spare neuron at 4 neurons per dimension falls at most like R^(−0.5); none costs under 1e-6. In Pythia the cheapest layer-refitted neuron stays above 1e-4.

### Decision rule

α is the slope of log P against log ρ for the worst target after step 5, over the exact sizes and seeds; and, for random questions, over all sizes (upper limits above d = 32).

* α ≤ 0.65 and c ≥ 0.3 at the largest exact size: the 85% stays.
* 0.65 < α < 0.9, or c < 0.3 at the largest exact size: 75%.
* α ≥ 0.9, or step 5 needs more than 2 counting limits at the largest exact size, or random-question prices fall like R^(−0.9) or faster up to 8·10⁵: 50%.
* Spare parts: if the cheapest neuron price at 4 per dimension extrapolates, in a log-log fit over the family, below 1e-9 at 10¹² weights, or if any neuron at any size costs under 1e-6 after refitting, the row "the check passes for every string" goes from 50% to 35%.

### Known limits, before the start

Two layers and 16 characters, not an LLM's depth and length. V = 32 is smaller than d from d = 48 on; in LLMs V is much larger than d. The norm has eps = 1e-3. Above 25,000 weights only upper limits, so a weak search there can look reassuring. Prices are measured in the continuous linear picture; the weight grid and the rounding of answers are not modelled.

## Version 2

Written by Claude on 1 January 2027, after two independent critics read version 1 and before any result except one pilot run (d = 8, seed 0; numbers below). The critiques are in `verification/plan_critique.md`. Everything in version 1 that this section does not change still holds.

### What was wrong with version 1

1. **Above d = 32 the family measures an artefact** [critic; checked by counting]. V = 32, so the centred unembedding has rank 31. For d > 31, part of the last layer's output weights reaches the answers only through the final norm's scale, one number per place. At 3 counting limits, that block has more unknowns than asked places from d = 64 on, and its near-null directions are not symmetries. LLMs have V ≫ d, so they have no such block. **Nudges are measured only for d ≤ 32.** Nets with d ≥ 48 are not used for nudges. Pythia (V = 50k) covers the large sizes, for spare neurons only.
2. **The slope α was fitted over one decade with no interval.** log10 ρ runs only from 3.3 to 4.4. In the pilot the 12 search starts gave c from 0.21 to 1.25 at the same net. A point estimate would move the odds on noise. **Decisions now use a bootstrap interval, and "undetermined" is an outcome.**
3. **The rule ignored what the 85% row assumes.** With answers that repeat exactly, evidence grows *linearly* in the shift (the expected number of float32 answers that change). With noise it grows quadratically. **The rule now extrapolates to an LLM and asks whether the copy would change enough float32 answers** (below).
4. **The target kind was left open.** The pilot's worst "any" target was a token at log-probability −5.1, where a 1-nat change hardly matters. **The primary endpoint is kind (b): a token with T-chance ≥ 0.1.**
5. **Step 5 graded itself.** The same search picked the new questions and then re-measured them. **c after step 5 is now measured by a fresh search**: a new random seed, twice the starts, and string families that step 5 never used.
6. **Only the single worst direction was measured.** Theorem 4 sums over all hidden functions. **Added: a count of hidden directions** (generalized spectrum), at d ≤ 24.
7. **The spare-part thresholds (1e-9, 1e-6) matched no precision the note states.** **They are replaced by thresholds derived for each regime, plus a float32 census of exactly silent neurons.** GELU in float32 returns exactly 0 below about −5.5. A neuron that low on every asked token is an exact off switch in float32, and no gradient sees it.
8. **Training budget per weight fell 12-fold across the exact sizes**, so size and budget were confounded. **Added: an equal-budget arm** (about 790 characters per weight, as d = 32 gets) and three training variants at d = 16.
9. **Smaller problems.**
   * The rank formula missed the residual rotation and the E/P offset. ρ = R − 2.5d² − 1.5d − 1 (the critic checked it at d = 4 and d = 8: 1971 at d = 8, matching the measured rank).
   * The first solvers for real copies diverged or stalled. The neuron forecast let the switched-off neuron's own input weights move; to first order they imitate the lost output, so the forecast was too low (fixed: they are held).
   * Fixed effort per size biases the slope toward reassurance, and nothing reported it. Cholesky round-off could inflate leverage without notice.

### The pilot (d = 8, seed 0, 3 counting limits, version 1's code)

Kind (a): c = 0.21 (the 12 starts gave 0.21 to 1.24). Kind (b): c = 0.66. Ordinary held-out targets: median c = 42. After one step-5 round of 8 questions: c = 0.62 (a) and 1.63 (b). The real 1-nat copy at the worst (a) target: visible 2.10e-4 against the linear 2.09e-4. This pilot is why the critics had numbers. It is rerun with the version-2 code and not otherwise used.

### The family, version 2

* Main arm: d = 8, 12, 16, 24, 32, 3 seeds each, 20M characters each (as trained).
* Equal-budget arm: d = 8, 12, 16, 24 at 1.7M, 3.4M, 5.6M and 11.7M characters (about 790 per weight; d = 32 is shared). Seed 0 at every size; seeds 1 and 2 also at d = 16 and 24.
* Variants, d = 16, seed 0: learning rate × 0.5, learning rate × 2, and weight decay 0.1 (AdamW).
* A second question list (asked seed 1) at d = 8 and d = 24, seed 0, to separate the variance of the question draw from that of seeds and search.

### The endpoints

* **Start.** N = 3·N_lim random questions (as in version 1).
* **Step 5.** Add N_lim questions in rounds of 8: 4 from a search over kind (a) and 4 from a search over kind (b), each the place where the survivors disagree most in the linear model. Control: N_lim more random questions instead.
* **Evaluation search, after step 5 and after the random control.** Gradient-guided (the red team's) with a fresh random seed and 24 starts.
  * The pool holds the four old families plus three families step 5 never drew from: 1–2-character edits of asked strings, periodic strings with periods 2–5, and shuffled text windows.
  * At d ≤ 24 there is also a second search. It starts from the places where the top 20 hidden directions of the generalized spectrum (below) show most (the top 10 above 5,000 weights, for compute; two starts per direction).
  * c is the smaller of the two searches.
* **Primary endpoint: c_L**, the worst kind-(b) target after step 5.
  * P is recomputed by products with J (P_check), not from the Cholesky factor. Any case with P_check/P_chol > 1.1 is flagged.
  * c_L = P_check·√(ρ·L·V), with p = L·V = 512. Theorem 6 bounds the rms over all numbers of an answer. Normalising by the independent numbers per answer would put a trend of its own into the slope.
* **Reported beside it.**
  * Kinds (a) and (c).
  * The best c after 6, 12 and 24 starts, and the share of starts that end within 2× of the best.
  * The median over the top 5 distinct strings.
  * c before step 5, and after the random control.

### The statistic

* One point per net: log10 c_L against log10 ρ, ordinary least squares, slope b. The nudge price P falls like ρ^(−α) with α = 0.5 − b.
* The interval comes from a bootstrap over seeds: within each size, resample the seeds with replacement; 4,000 resamples; 10th, 50th and 90th percentiles of b. Never the minimum over seeds.
* The same fit for the equal-budget arm. If the two slopes' 80% intervals do not overlap, the trend is reported as a budget effect, not a size effect.

### Decision rule, version 2 (replaces version 1's)

Extrapolate c_L to an LLM with the pessimistic slope: c* = (median c_L at d = 32)·(10¹²/ρ₃₂)^(b₁₀), where b₁₀ is the 10th percentile of b.

The LLM in the note's numbers has:
* ρ = 10¹² weights and p = 10¹¹ numbers per answer (10⁶ tokens × 10⁵ vocabulary);
* a float32 spacing u ≈ 1.5e-6 for log-probabilities;
* a shift that matters of e = 10⁻⁴ nats per number. That is the ε for which Theorem 1 keeps a score within 3% on million-token runs.

A copy that shifts its target by e shifts the N·p asked numbers with an rms of e·c*/√(ρ·p). The expected number of asked float32 answers that change is then

E1(N) = N·β·e·c*·√(p/ρ)/u ≈ 14.8·(β/0.7)·N·c*,

where β = mean|δ|/rms(δ) is the shape of the shift, measured at the largest size. The pilot gave 0.70. A copy goes unseen with chance about e^(−E1). So E1 = 5 would already be enough, and the rule asks for 100 to leave room for the other unknowns (depth, u, β).

* **The 85% stays** if E1(400) ≥ 100, i.e. 4 counting limits of 100 questions: c* ≥ 0.017 at β = 0.7.
* **75%** if only E1(10⁴) ≥ 100: 6.8e-4 ≤ c* < 0.017.
* **50%** if c* < 6.8e-4, or if fresh c_L at d = 32 after N_lim step-5 questions is below 0.5 and stays below 0.5 when step 5 continues to 2·N_lim (that continuation is run only in this case).
* **Undetermined.** If the 10th and 90th percentiles of b would put c* in different branches, the report says so. The lower branch is then the one adopted, labelled "undetermined".
* **Hidden directions.** D(10)/ρ is the share of directions that a fresh question set of the same size and mix sees 10 times better than the asked set (below). If it exceeds 0.2 at d = 24 after step 5, or its log-log slope against ρ has an 80% interval entirely above 0.2, the single-direction c understates hiding: at most 75%.
* **Noise reading.** Replace "independent errors below about 1e-9" in the 85% row with σ* = 7.1e-10·c*, rounded down to a power of ten. This makes E2 = N·e²·c*²/(2ρσ²) ≥ 100 at N = 10⁴.
* **Spare parts: the row "the check passes for every string" goes from 50% to 35%** if either of the following holds:
  * (i) The cheapest-neuron forecast, extrapolated against the number of neurons with the pessimistic 10% slope out to 2.6·10⁷ neurons, falls below the threshold of the row's regime. That threshold is 5.4e-18 with exact arithmetic (E1 = 100 at n = 4·10¹³ asked numbers) and 2.24e-6·σ with noise σ.
  * (ii) The float32 census finds, at any size or in Pythia-14M/31M, a neuron that is exactly silent on every asked token after step 5 and also on all of 10⁵ pool strings. Such a neuron is an exact free direction in float32 that neither gradients nor a plain forward-pass search can reach.
  * A silent neuron that some pool string does wake needs a fix, not lower odds: step 5 must then also run a forward-pass census, not only gradient search. I would add that to the protocol and report it.
* **One-sidedness.** Search weakness biases c upwards at large sizes, and so biases b upwards. An outcome that keeps the 85% is therefore weaker evidence than one that lowers it. If best-of-24 ÷ best-of-12 differs by more than 1.5× between d = 8 and d = 32, the slope is marked "search-limited".

### The extra measurements

* **Hidden directions** (d ≤ 24, before and after step 5): γ_i, the generalized eigenvalues of (Gram of N fresh questions, Gram of the asked ones). Report D(10), D(100), max γ and Σ ln(γ_i/10)⁺, with fresh pools of the asked mix and of strange strings.
* **Real copies.**
  * At every worst target, a line check: the real net along the linear malign direction (the real move and the visible rms against the forecast). This is an honest upper limit on the real price at every size.
  * At d ≤ 12 on all seeds, and at d = 16 on seed 0: a staged 1-nat copy and strong malice (a token under 5% pushed to 30%). Both use Levenberg–Marquardt with the exact Gauss–Newton matrix rebuilt at every step.
  * Visible rms on 200 fresh questions against the asked ones.
* **Spare parts.**
  * The corrected forecast for every neuron, with its 1%, 10% and 50% quantiles for each size and layer.
  * A real refit of the two cheapest neurons at d = 8, 12, 16 (seed 0): the neuron is switched off in 8 stages, with a dense Levenberg–Marquardt refit after each.
  * The float32 census at every size. It uses the real float32 forward pass and counts neurons whose GELU output is exactly 0 on every asked token. The same census is run on Pythia-14M and 31M.
* **Precision.**
  * The ridge λ_rel ∈ {1e-8, 1e-10, 1e-12} at the worst targets (d ≤ 24).
  * |Δ|/|w|.
  * The norm of the residual before the final norm at each worst target, relative to the typical norm. α is refitted without targets whose ratio is below 0.3: a low-norm state is a small-d effect that fades with size.
* **Dropped for compute:**
  * nudges above d = 32;
  * 10 times the counting limit above d = 16;
  * Pythia-410M;
  * reproducing the red team's xs net (their models are not in this pipeline).

### Predictions, version 2 (mine)

1. c_L after step 5 lies between 0.3 and 3 at every net. The slope b lies between −0.2 and +0.2, with an 80% interval about ±0.2 wide. My odds for the outcome:
   * 85% stays: 55%;
   * 75% (or undetermined at 75%): 40%;
   * 50%: 5%.
2. After the random control (4 counting limits of random questions), c_L lies between 0.1 and 1, 1.5 to 10 times below c_L after step 5.
3. Real copies:
   * Line checks move the target within 20% of the linear forecast.
   * P_check/P_chol stays below 1.1 up to d = 24.
   * Staged 1-nat copies come within 0.5 to 2 times the linear price.
   * They show 2 to 20 times more on fresh questions than on asked ones.
4. β stays between 0.6 and 0.8. D(10)/ρ stays below 0.15 at every size, with no upward trend.
5. Spare parts:
   * The cheapest forecast is between 1e-3 and 3e-2 at every size, falling by less than one decade from d = 8 to 32.
   * Real refits cost 1 to 5 times the forecast.
   * The float32 census finds 0 to 2 silent neurons per net, the same after step 5 (its gradients cannot see them). If there are any, some pool string wakes them.
6. The equal-budget arm's slope lies inside the main arm's 80% interval.

### Amendment 2.1 (same day, after one debug run of the version-2 code, before any result across sizes)

The debug run on d = 8, seed 1 found that the spectrum-guided search beats the gradient-guided search after step 5. It gave c = 0.29 against 0.67 for kind (a), and 0.56 against 1.21 for kind (b).

So a step 5 built only on the gradient search leaves worse places unasked. The test would then measure my search, not the protocol, whose step 5 asks where the survivors disagree *most*. Three changes follow:

* **Step 5 uses both searches.** Each round of 8 questions takes 2 from the gradient search and 2 from the guided search, for each of kinds (a) and (b). The guided starts come from the top 4 generalized directions of a fresh question set, drawn anew each round.
* **The guided search runs at every size.** Above 16,000 weights it uses a matrix-free Lanczos for the top 10 directions, in place of the dense spectrum.
* **The random control is evaluated with both searches too,** so that step 5 and the control are compared on equal terms.

The evaluation after step 5 stays independent in its randomness: other fresh question sets, another pool with the three new string families, and other seeds. It is not independent in method, because both searches are now used on both sides. No search is free of blind spots, and the report says so. Any net run with the version-2.0 step 5 is rerun, except the debug run's real-copy and spare-part parts, which do not depend on step 5 and are kept.

### Amendment 2.2 (same day, before any result at d ≥ 24 was looked at)

**d = 32 is replaced by d = 28 in the main arm and in the decision rule**, 3 seeds, 20M characters each. The equal-budget arm gets d = 28 at 15.6M characters (790 per weight), in place of the shared d = 32.

* **Why: memory.** One d = 32 run needs about 7 GB (its Gram matrix alone is 5.2 GB). Next to a d = 24 run it was killed for lack of memory. One d = 32 net at a time would have added about 9 hours. The two-thread BLAS also crashes in dsyrk at that size.
* **A second reason, a critic's** (theory critique, point 1): d = 28 stays below V − 1 = 31. The per-position rank is then d at every size in the fit, with no change of regime at the top end.
* **What it costs.** The largest size has ρ = 17,741 instead of 22,767. The span of log10 ρ shrinks from 1.06 to 0.95 decades.
* **Nothing else changes.** The decision rule uses the median c_L at the largest size in the main arm, now d = 28. The d = 32 nets (already trained) run afterwards, one at a time, if time allows. They are reported separately, as a point beyond V − 1, and are not part of the fit.

### Amendment 2.3 (next day, before any final result at d ≥ 24)

**What I had seen at d ≥ 24 when writing this:**
* the pre-registered neuron forecast at d = 24 and d = 28, seed 0 (below);
* c before step 5 at d = 24, seed 0 (0.178 for kind (a), 0.759 for kind (b)) and at d = 28, seed 0 (0.456 / 1.67);
* the in-loop step-5 search values of d = 24, seed 0, from a run later killed: c between 0.51 and 1.22 for kind (a) and between 0.79 and 1.39 for kind (b).

No evaluation after step 5 and no random control at d ≥ 24 had been computed.

**1. A second neuron forecast, beside the pre-registered one.**

* **The problem.** At d ≥ 16 the pre-registered forecast gives nearly the same price to every neuron:
  * 1.46e-3 for all 128 neurons at d = 16, to three digits;
  * 5.1e-4 at d = 24;
  * 3.6e-4 at d = 28.
* **The diagnosis** (d = 16, seed 0). The optimal linear move switches the neuron off by shrinking the whole residual stream. It moves E, P, every VO and every B by 93–100% of themselves, against their own direction. The RMS norm makes that direction nearly free at first order.
* **Along that line in the real net,** the visible rms is:
  * 1.03× the forecast at 1% of the step;
  * 2.1× the forecast at 10% of the step;
  * 5.0 nats rms at the full step, 3,400× the forecast.
* **So the forecast is right as a linear statement, but it says nothing about a neuron that is actually off.** Prediction 5 is still scored against it, as registered.
* **The second forecast** also holds E and P fixed (`spare_forecast_holdEP`). It is computed in the run from now on, and after the fact (`spare_posthoc.py`, same asked set and ridge) for nets that finished before it existed.
  * At d = 8, seed 0 its cheapest neuron costs 0.026, against 0.0058 for the plain forecast.
  * The real homotopy refit of that neuron costs 0.0152, between the two.
  * At d = 16 its cheapest neuron costs 0.031.
* **Neither forecast bounds the real price,** so the real refits decide between them.
  * The real refits (d = 8, 12, 16, seed 0) now switch off the two cheapest neurons by the second forecast. The plain forecast ties at d = 16.
  * Spare-part clause (i) is computed with both forecasts. The one adopted is the forecast closer in log10 to the real refits at d = 12 and d = 16 (mean absolute log ratio over the refitted neurons). Both results are reported.
* **Clause (ii), the float32 census, is unchanged.**

**2. Memory.** Three changes:
* the Jacobian batch is 4× smaller;
* step 5 keeps one Cholesky factor in memory at a time;
* Grams above 8,000 weights are written to disk in flushed chunks and dropped from the page cache. Unflushed pages count against this container's 14.3 GB limit, and several runs were killed right after writing a Gram.

None of this changes a number beyond the rounding of the Gram's summation order, about 1e-16 relative.

**3. Order of the runs.** The d = 24 and d = 28 nets each run in one stream of their own, next to one stream of small nets. The killed runs (d = 24, seeds 0 and 1; d = 28, seeds 0–2) start again from the beginning.
