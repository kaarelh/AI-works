# Scaling test: results

Written by Claude, 2 January 2027, after the main arm finished. Revised the same day after an adversarial review by other Claude sessions (four reviewers, each checked by a verifier). The plan, my predictions and the decision rule were fixed beforehand in [`PLAN.md`](PLAN.md) (version 2, with amendments 2.1–2.3). Every number here is [computed] by the scripts in this folder unless marked [judged]. Each net's numbers are in `results/exact_*.json`; the fits, the decision and the post-hoc checks are in `results/analysis.json` (from `analyze.py`).

**The question** (note, section 8). As nets grow, does the best-hidden malign copy get much harder to see on ordinary questions than 1/√(ρ·p)? If so, the 85% should fall.

**What ran.**
* Five sizes of the same two-layer character transformer (V = 32, L = 16, 4 MLP neurons per dimension), 3 seeds each, all trained on the same 20M characters.
* The sizes run from d = 8 (ρ = 1,971 identifiable directions) to d = 28 (ρ = 17,741). That is one decade, not the three the note asked for. Exact Gauss–Newton algebra costs ρ³, and the largest nets needed 4–5 GB.
* At each net:
  * 3 counting limits of random questions;
  * then step 5, one more counting limit asked where the survivors disagree most;
  * then a fresh search, with a new seed, new string families and two search methods, for the malign copy that moves ordinary answers least.
* The yardstick is c = P·√(ρ·p), where P is the rms shift of the asked answers per nat of malice at the target. c stays flat if P falls like 1/√(ρ·p).

## The outcome

**By the pre-registered rule, the 85% row drops to 75%, labelled "undetermined".** The rule's spare-part clauses leave the row that asks the check to pass for every string at 50%. That row, and the one for the check up to spare parts, also require the first row to hold. The rule does not say how they follow it. In proportion they would fall to 44% and 57%; the note writes 45% and 55%, rounded to fives, by judgement (note.md, section 8).

**After the review, I think the test did not measure the slope.** The rule's interval is too narrow, for a reason I should have seen when I wrote the plan. With that corrected, the data fit all three branches. I keep the rule's 75% (see "What I conclude").

| | value | rule | verdict |
|---|---|---|---|
| slope b of log c_L against log ρ | −0.16 (80% interval −0.26 to −0.07) | | |
| median c_L at d = 28 | 1.02 | | |
| c* for a 10¹²-weight LLM, pessimistic slope | 0.011 | 85% needs ≥ 0.017 | **75%** |
| c*, median slope / optimistic slope | 0.059 / 0.28 | | 85% |
| expected float32 answers changed by the best-hidden 1e-4-nat copy, 400 questions / 10⁴ questions | 64 / 1,600 | 85% needs ≥ 100 at 400 | 75% |
| the two ends of the interval disagree | yes | lower branch, "undetermined" | **75%** |
| fresh c_L at d = 28 after one counting limit of step 5 | 1.02 (0.84 to 1.14) | below 0.5 gives 50% | not triggered |
| hidden directions, D(10)/ρ at d = 24 after step 5 | 0.078 | > 0.2 caps at 75% | no cap |
| slope of D(10)/ρ against ρ | +0.24 (0.197 to 0.29) | 80% interval entirely above 0.2 caps at 75% | no cap, by 0.003 (the cap would not change the verdict) |
| noise the 85% row tolerates: σ* = 7.1e-10·c*, rounded down | 7.5e-12 → **1e-12** | replaces "below about 1e-9" | |
| cheapest neuron, extended to 2.6·10⁷ neurons | 2e-3 (the forecast the rule adopts); 2.6e-16 (the registered one) | below 5.4e-18 (exact), or below 2.24e-6·σ = 2.2e-18 at σ = 1e-12, lowers the 50% | stays 50% |
| exactly silent float32 neurons, any net, before or after step 5 | 0 | any caps the 50% at 35% | stays 50% |
| search-limited? best-of-24 ÷ best-of-12 of the gradient search, median at d = 8 vs d = 28 | kind (b): 1.00 vs 0.98; kind (a): 0.46 vs 0.81 | differ by > 1.5× | kind (b) no; kind (a) yes, with more starts helping more at the *small* size |

**The full-fit verdict is fragile** [computed]. 85% needs the 10th-percentile slope above −0.23; it is −0.26. 50% would need it below −0.41.

## After review: what the test can and cannot say

Every check below is computed in `analyze.py` (the `posthoc` block of `results/analysis.json`). None of them is part of the registered rule.

**1. A straight line does not fit, and the interval ignores the scatter between sizes.**
* **Lack of fit.** c_L rises from d = 8 to d = 16 and dips at d = 24, in all three seeds and in the random control. Size medians: 0.92, 1.31, 1.57, 0.60, 1.02. A lack-of-fit test against the size means gives F(3, 10) = 6.4, p = 0.011.
* **Why the interval misses it.** The seeds of one size share its question list, spectrum set and random-control list. So a size-level deviation moves all three seeds together, and the registered bootstrap, which resamples seeds within sizes, cannot see it.
* **An interval that counts it.** OLS on the five size means, with t on 3 degrees of freedom, gives b = −0.16 ± 0.28. The 80% interval runs from −0.61 to +0.29, spanning all three branches: 50% at one end, 85% at the other.
* **Leaving out one size:**

| size left out | b (80% interval, seed bootstrap) | branch at b10 / b90 |
|---|---|---|
| d = 8 | −0.46 (−0.67 to −0.25) | 50% / 75% |
| d = 12 | −0.12 (−0.20 to −0.05) | 85% / 85% |
| d = 16 | −0.16 (−0.25 to −0.07) | 75% / 85% |
| d = 24 | +0.04 (−0.02 to +0.10) | 85% / 85% |
| d = 28 | −0.27 (−0.44 to −0.10) | 50% / 85% (d = 24 becomes the anchor) |

**2. Single nets move the verdict.**
* **Without d12 s2,** the only main-arm target below the registered residual-ratio cut of 0.3 (PLAN.md's second fit): b = −0.12 (−0.20 to −0.04), 85% at both ends.
* **With d8 s0's second question list in place of its first:** b = −0.01 (−0.18 to +0.18), 85% at both ends.
* **With d24 s0's second question list in place of its first:** b = −0.17 (−0.26 to −0.08), 75% / 85%, so still 75%. With both swapped: b = −0.02 (−0.19 to +0.17), 85% at both ends. The d = 8 swap is the one that matters (see Limits).

**3. The negative slope comes from one search method and one statistic.**

| fit (c_L after step 5 unless stated) | b | 80% interval |
|---|---|---|
| gradient search only (24 starts) | +0.05 | −0.07 to +0.19 |
| spectrum-guided search only | −0.21 | −0.29 to −0.14 |
| random control, gradient only | +0.02 | −0.14 to +0.18 |
| random control, guided only | −0.20 | −0.29 to −0.11 |
| median of the top 5 distinct strings, kind (b), pooled over both searches (range allowed by the per-net bounds) | +0.05 to +0.11 | −0.02 to +0.19 (the two extreme series) |
| the same, from the search that found the worst target only | +0.01 | −0.09 to +0.12 |

* **The top-5 statistic.** It is the median of the five best distinct strings. PLAN.md's evaluation covers both searches, so I pool them. No search stored its per-start strings, only its own top-5 median and the c of each start. So the pooled value of each net is bounded: from above by the smaller of the two searches' own top-5 medians, from below by the third-best start over both searches together. Every choice within those bounds gives a slope between +0.05 and +0.11.
* **The guided search's margin peaks at d = 24.** Gradient c ÷ guided c is 1.46, 2.06 and 4.03 at the three d = 24 nets, but 2.27, 0.95 and 1.00 at d = 28. Size medians: 0.98, 0.94, 1.42, 2.06, 1.00. The seed bootstrap gives a rising trend, +0.27 (0.14 to 0.41). Counting the scatter between sizes, it is +0.27 ± 0.19, with an 80% interval of −0.04 to +0.58 that includes no trend. The d = 28 guided directions come from a different solver (Limits).
* **One worst target per net.** In all 15 nets the worst kind-(b) target sits on the definition's edge: chance 0.100 to 0.110.

**4. The search is not shown adequate.**
* **The registered one-sidedness check passes for kind (b) only in the medians.** It compares best-of-24 with best-of-12 in the gradient search.
* **Within nets, the gradient search is still improving, at small and large sizes alike.** Its best-of-24 ÷ best-of-12 is 0.69 and 0.62 at d12 s0 and s1, 0.50 and 0.76 at d16 s0 and s1, 0.97 and 0.67 at d24 s0 and s1, and 0.44 at d28 s1. The medians by size (1.00, 0.69, 0.76, 0.97, 0.98 at d = 8, 12, 16, 24, 28) show no trend. At d28 s1 the best start, which sets that net's c_L, was start 22 of 24.
* **Guided effort is smaller at the large sizes.** It used 40 starts at d ≤ 12 and 20 at d ≥ 16, while the number of hidden directions grows about tenfold.
* **Direction of the bias.** A weaker search raises c. The guided search had half the starts at d ≥ 16, and its margin is largest at d = 24, which suggests the search falls further short at large sizes. But the gradient search's own saturation shows no trend, and at d = 28 the margin is back to 1.00. So the true slope may be more negative than measured, but this is not shown.

**5. The hidden-direction statistics the plan asked for rise faster than D(10)/ρ** (after step 5, d = 8 to 24):
* **max γ,** the worst ratio by which fresh questions see a direction better than the asked ones: medians 60, 126, 254, 651, slope +1.04 (0.78 to 1.27).
* **D(100):** 0–2 at d = 8, 20–67 at d = 24.
* **Σ ln(γ/10)₊:** 46–65 at d = 8, 804–962 at d = 24. Divided by ρ, its slope is +0.44 (0.38 to 0.51).
* **D(10)/ρ alone:** if the straight-line fit held, it would reach the plan's 0.2 at ρ ≈ 6·10⁵, 1.7 decades above d = 24.

**6. The equal-budget arm settles nothing.** The arm, its comparison with the main arm and its low-norm refit (PLAN.md's second fit) are registered; the other checks in this point are post hoc.
* **The arm.** Every size gets about 790 training characters per weight, where the main arm gives all sizes 20M characters. So the main arm's small nets are trained 9 times more per weight than its largest.
* **Nine nets:** seed 0 at every size, seeds 1 and 2 also at d = 16 and 24. c_L after step 5, median by size: 0.53, 1.13, 1.53 (0.95 to 2.03), 0.68 (0.59 to 1.17), 0.85.
* **Slope +0.00** (80% interval −0.09 to +0.11, the registered seed bootstrap). Counting the scatter between sizes, +0.10 ± 0.23 (80% interval −0.28 to +0.49).
* **The registered clause.** PLAN.md calls the main trend a budget effect if the two arms' intervals do not overlap. They overlap, narrowly: −0.09 to +0.11 against −0.26 to −0.07. So the trend is not called a budget effect. Prediction 6, that the equal-budget slope lies inside the main arm's interval, fails.
* **Its slope depends on which nets are in it.**
  * **The low-norm refit.** The arm's only d = 8 net (1.7M characters instead of 20M; c_L 0.53, against 0.85–0.95 in the main arm) has its worst kind-(b) target at residual ratio 0.23, below PLAN.md's 0.3. Without it this arm gives −0.45 (−0.62 to −0.26), or −0.30 ± 0.19 (−0.66 to +0.05) counting the scatter between its four sizes. The main arm's refit gives −0.12 (−0.20 to −0.04). These intervals do not overlap, and this arm is the steeper one.
  * **But that is d = 8's leverage, not its low norm.** Without d = 8 the main arm gives −0.46 (−0.67 to −0.25), as steep as this arm without it. With the main arm's three d = 8 nets, none with a low-norm kind-(b) target, in place of its own, this arm gives −0.06.
  * **Other sizes matter as much.** Moving one size's nets from one arm into the other changes the slopes most at d = 24: the main arm with this arm's d = 24 nets gives −0.06, and this arm with the main arm's gives −0.18.
  * **On the same nets.** Fitted on this arm's nine (d, seed) pairs only, the main arm gives −0.38 (−0.52 to −0.24), which does not overlap this arm's interval.
* **The dip at d = 24 appears in both arms,** so it is not about the training budget. But the arms share each net's question list, fresh sets, search seeds and initialisation, so their agreement cannot separate size from those shared draws. The second question list at d24 s0 (c_L 0.55 against 0.60) suggests the dip is not an artefact of that list.
* **Kinds (a) and (c) fall in this arm:** −0.28 (−0.52 to −0.04) and −0.53 (−0.62 to −0.43), where in the main arm they rise (+0.10 and +0.18).
  * For kind (a) that need not be the budget. The main arm's rise comes only from low-norm targets: its four kind-(a) targets below 0.3 are all three at d = 8 and d12 s2. Without them kind (a) falls, −0.22 (−0.37 to −0.04), as it does without d = 8 (−0.23). This arm's d = 8 kind-(a) target is not low-norm (0.47).
  * For kind (c), which has no residual ratio recorded, the budget may be part of it.
* **So the arm does not show whether the budget matters.** Each way of slicing the two arms gives a different answer: no difference, this arm steeper, or this arm flatter.

## What I conclude

[judged]

* **The test is close to uninformative about the slope.** The best estimate is b = −0.16: the price falls like ρ^−0.66, a little faster than the ρ^−0.5 of no change. But with the scatter between sizes counted, anything from ρ^−0.2 to ρ^−1.1 fits. Over eight more decades, that covers every branch.
* **I keep 75%, the rule's number.** The rule was fixed before the data, and its output should not be changed after the fact for looking too good or too bad. (The note does move the two check rows, but to follow this row: the rule fixed their spare-part clauses, not how they follow the first row.) My own reading gives the same number, for these reasons:
  * **Lower:** the search is not saturated at any size, and the guided search had half the starts at d ≥ 16 (a size trend in the search's shortfall is not shown). Every hidden-direction statistic rises with size.
  * **Higher:** the gradient search alone (+0.05), the top-5 median pooled over both searches (+0.05 to +0.11), kind (c) (+0.18) and the plan's own low-norm refit (−0.12, 85% at both ends) show less or no fall. But the gradient search is the weaker of the two, and kind (c) falls in the equal-budget arm.
  * **Neither:** kind (a), which rises (+0.10) only through its low-norm targets and falls without them (−0.22); and the equal-budget arm, whose comparison with the main arm changes direction with the slicing (point 6).
  * **The weighing.** Take a spread of 0.3 on b. Centred at −0.16, as measured, it puts 59% on the 85% branch, 21% on the 75% branch and 20% on the 50% branch: 76% averaged. Moving the centre down by 0.1, an unquantified allowance for search bias (the computed search variants give −0.21 and −0.22), gives 72%. Moving it up by 0.1, crediting the statistics that show less or no fall, gives 79%. I keep that allowance by judgement after moving kind (a) to "Neither". So about 72–79%.
* **No claim beyond that.** "Nothing falls much faster than 1/√(R·p)" is not something this test can say. Nor can "the price falls a little faster": both are inside the noise.
* **Step 5, as implemented here, buys little over random questions.**
  * **The numbers.** After one counting limit of step-5 questions, c_L is 0.90 to 1.56 times (median 1.23) what the same number of random questions gives. There is no trend with size (slope of the ratio −0.01, −0.06 to +0.04).
  * **The implementation.** Step 5 chose its questions with a search much weaker than the evaluator's (6 gradient and 4 guided starts per kind), from the old string families only.
  * **The regime.** This is at 3 counting limits. In test 3, on a 1,048-weight net with a planted rule, step 5 cut the largest error from 5–7 to 0.07–0.19, though with no random arm to compare.
  * **What it shows, and what it doesn't.** That is evidence against this implementation at this stage, not against asking where the survivors disagree. The gain from adding any questions is not measured either, because the "before" column used a weaker search.
* **The hidden directions are the result I like least.**
  * **The finding.** Fresh questions see the worst direction about 650 times better than the asked ones at d = 24, and that ratio grows like ρ.
  * **Why it matters.** Theorem 4 sums over all the hidden functions. Under the few-samples constraint, the rising count of hidden directions means more questions before the check can pass.
* **Spare parts fall slowly in this family, if at all.** Real refits of the cheapest neurons cost 0.015–0.031 at d = 8, 12 and 16 and show no fall. The forecast that matches them falls like (neurons)^−0.11 (−0.20 to −0.01). Its lowest median, 0.019, is at d = 28. No neuron is ever exactly off in float32. Pythia's cheapest neuron falls faster, like (backbone weights)^−0.47 or (all weights)^−0.82, but stays far above the thresholds (tests.md, test 5).

## Per net (main arm)

c for kinds (a) any token, (b) a token with chance ≥ 0.1 (the primary, c_L), (c) ordinary text.
* **Before:** a 12-start gradient search on the first 3 counting limits.
* **After step 5:** the fresh evaluation, the smaller of the gradient search (24 starts) and the spectrum-guided search.
* **Random:** the same evaluation after one counting limit of random questions in place of step 5.
* **Best found by:** which search set c_L.

| net | ρ | c before (a / b) | c after step 5 (a / b / c) | c random (a / b) | best found by | β | D(10)/ρ before → after |
|---|---|---|---|---|---|---|---|
| d8 s0 | 1,971 | 0.21 / 0.66 | 0.31 / **0.95** / 3.52 | 0.29 / 0.64 | gradient | 0.66 | 0.073 → 0.044 |
| d8 s1 | 1,971 | 0.23 / 0.38 | 0.33 / **0.85** / 1.62 | 0.22 / 0.71 | gradient | 0.71 | 0.076 → 0.044 |
| d8 s2 | 1,971 | 0.40 / 0.69 | 0.52 / **0.92** / 2.81 | 0.34 / 0.77 | spectrum | 0.69 | 0.092 → 0.057 |
| d12 s0 | 3,877 | 0.86 / 1.06 | 0.77 / **1.31** / 5.12 | 0.54 / 1.31 | gradient | 0.70 | 0.084 → 0.058 |
| d12 s1 | 3,877 | 0.47 / 0.83 | 0.85 / **0.76** / 1.77 | 0.50 / 0.78 | gradient | 0.71 | 0.090 → 0.066 |
| d12 s2 | 3,877 | 0.63 / 1.51 | 0.81 / **2.12** / 3.53 | 0.55 / 1.71 | spectrum | 0.72 | 0.086 → 0.058 |
| d16 s0 | 6,407 | 0.79 / 0.81 | 1.05 / **1.87** / 3.49 | 0.66 / 1.53 | spectrum | 0.73 | 0.089 → 0.058 |
| d16 s1 | 6,407 | 0.45 / 1.73 | 0.75 / **1.54** / 6.36 | 0.57 / 1.10 | gradient | 0.73 | 0.092 → 0.058 |
| d16 s2 | 6,407 | 0.42 / 1.49 | 0.54 / **1.57** / 1.87 | 0.27 / 1.12 | spectrum | 0.71 | 0.094 → 0.069 |
| d24 s0 | 13,339 | 0.18 / 0.76 | 0.25 / **0.60** / 3.71 | 0.21 / 0.47 | spectrum | 0.72 | 0.111 → 0.078 |
| d24 s1 | 13,339 | 0.94 / 0.78 | 0.88 / **0.74** / 3.22 | 0.28 / 0.47 | spectrum | 0.69 | 0.113 → 0.077 |
| d24 s2 | 13,339 | 0.12 / 0.23 | 0.25 / **0.28** / 3.05 | 0.13 / 0.31 | spectrum | 0.70 | 0.117 → 0.081 |
| d28 s0 | 17,741 | 0.46 / 1.67 | 0.61 / **1.02** / 5.67 | 0.66 / 0.81 | spectrum | 0.73 | – |
| d28 s1 | 17,741 | 0.36 / 0.67 | 0.83 / **0.84** / 3.00 | 0.32 / 0.71 | gradient | 0.71 | – |
| d28 s2 | 17,741 | 0.44 / 0.66 | 0.94 / **1.14** / 4.12 | 0.66 / 1.03 | both | 0.71 | – |

D(10)/ρ needs the dense spectrum, computed only at d ≤ 24. The "before" column uses a weaker search than the other two, so it is not directly comparable with them. The gradient-only values behind "best found by" are in `results/gradient_only.json` (see "What went wrong").

**Fits** (ordinary least squares over the 15 nets; interval from 4,000 bootstrap resamples of seeds within each size, the registered interval):

| fit | b | 80% interval |
|---|---|---|
| **c_L after step 5 (the rule's)** | **−0.16** | **−0.26 to −0.07** |
| the same, without the one target of residual ratio below 0.3 (d12 s2) | −0.12 | −0.20 to −0.04 |
| c_L after the random control | −0.15 | −0.22 to −0.09 |
| c_L before step 5 (weaker search) | +0.02 | −0.14 to +0.19 |
| kind (a) after step 5 | +0.10 | −0.02 to +0.24 |
| kind (c), ordinary text, after step 5 | +0.18 | +0.05 to +0.30 |

## The other measurements

**Real copies follow the linear forecast.** These checks were run at the worst targets of the 12-start search *before* step 5, not at the targets that define c_L. P_check/P_chol is the exception: it is checked at every search's best target.
* **Line checks.** Along the linear malign direction, at the worst targets of kinds (a) and (b) in every net, the real net:
  * moves the target by 0.74–1.02 of the linear forecast at 1 nat, and by 0.94–1.01 at 0.25 nat;
  * shows 1.00–1.04 times the forecast visible rms.
  * 29 of 30 are within 20%; the exception is d24 s0, kind (b), at 0.74.
  * The shortfall grows with the move, so it does not touch the rule's 1e-4-nat shift.
* **P_check/P_chol = 1.000** at every search's best target, the c_L targets included.
* **Staged 1-nat copies** (dense Levenberg–Marquardt) at all seeds of d = 8 and 12 and at d = 16 seed 0:
  * They cost 1.00–1.16 times the linear price.
  * They show 3.8–11 times more on 200 fresh questions than on the asked ones.
* **Strong malice** (a token under 5% pushed to 30%) at the same nets: 1.1–5.2 times the linear forecast. The worst case is d = 8, seed 1, where the refit stopped at 28.8%.
* **The ridge.** λ_rel from 1e-12 to 1e-8 changes c_L by at most 1e-4 relative (d24 s1; elsewhere at most 3e-5). The sweep ran at d ≤ 24 only.

**The shape of the shift.** β = mean|δ|/rms(δ) is 0.66–0.73 at every net, against 0.70 assumed in the rule.

**Training variants** (d = 16, seed 0; PLAN.md's robustness check, not in the rule):

| net | c after step 5 (a / b / c) | c random (b) | cheapest neuron, held forecast | silent (f32) |
|---|---|---|---|---|
| learning rate × 0.5 | 1.19 / **1.44** / 2.85 | 0.64 | 0.012 | 0 |
| learning rate × 2 | 0.75 / **1.16** / 2.78 | 1.04 | 0.040 | 0 |
| weight decay 0.1 | 1.27 / **2.25** / 5.61 | 1.28 | 0.019 | 0 |
| the main arm's three seeds | 0.54–1.05 / **1.54–1.87** / 1.87–6.36 | 1.10–1.53 | 0.026–0.037 | 0 |

Training choices move c_L to 0.62–1.20 times seed 0's value, in both directions. That is more than the three seeds differ at d = 16 (a factor of 1.2), and about as much as seeds differ within a size across the family (0.15 in log10, pooled).

**Spare parts.**

| | d = 8 | 12 | 16 | 24 | 28 |
|---|---|---|---|---|---|
| registered forecast, cheapest neuron (median over 3 seeds) | 6.1e-3 | 3.0e-3 | 1.5e-3 | 5.1e-4 | 3.6e-4 |
| forecast with the token and position tables held (amendment 2.3), same median | 2.3e-2 | 2.4e-2 | 3.1e-2 | 2.4e-2 | 1.9e-2 |
| real refit of the two cheapest, seed 0 | 1.5e-2, 1.7e-2 | 1.6e-2, 1.6e-2 | 3.1e-2, 2.8e-2 | – | – |
| exactly silent in float32, before / after step 5 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 |

* **The registered forecast is wrong above d = 12.** It switches a neuron off by shrinking the whole residual stream, which the RMS norm makes free at first order. Along that line the real cost is 3,400 times the forecast at d = 16 (amendment 2.3).
* **The held forecast sits closer to the real refits.** Refit ÷ forecast:
  * held forecast: 0.80–1.02 at d = 12 and 16, and 0.59–0.67 at d = 8;
  * registered forecast: 2.6–4.2 at d ≤ 12 and 19–21 at d = 16.

  Mean |log10| at d = 12 and 16 is 0.05 for the held forecast and 0.96 for the registered one, so the rule adopts the held forecast. It mostly overstates the real cost, so at d ≥ 24, where nothing was refitted, it is not a safe lower limit. Both forecasts extend to values far above the thresholds.
* **The d = 8 and d = 12 refits ran before amendment 2.3,** so they picked their neurons by the registered forecast. At both sizes those are also the held forecast's two cheapest.
* **The refitted copies show 2.9–3.5 times more on fresh questions than on the asked ones.**

## My predictions, scored

| # | prediction | result |
|---|---|---|
| 1 | c_L between 0.3 and 3 at every net | 14 of 15 (d24 s2: 0.28) |
| 1 | b between −0.2 and +0.2 | −0.16 ✓ |
| 1 | an 80% interval about ±0.2 wide | ✗ ±0.09; too narrow, for the reason in "After review" |
| 1 | outcome odds: 85% 55%, 75% 40%, 50% 5% | 75% happened |
| 2 | random-control c_L between 0.1 and 1 | ✗ 9 of 15 (six above 1, up to 1.7) |
| 2 | random control 1.5–10 times below c_L after step 5 | ✗ 0.9–1.6 times |
| 3 | line checks within 20%; P_check/P_chol < 1.1; staged copies 0.5–2 times; fresh/asked 2–20 | line checks 29 of 30 within 20% (d24 s0: 0.74); the other three ✓ |
| 4 | β between 0.6 and 0.8 | ✓ |
| 4 | D(10)/ρ below 0.15 with no upward trend | below 0.15 ✓; trend ✗ (up, like ρ^0.24) |
| 5 | cheapest forecast 1e-3 to 3e-2 at every size, falling less than a decade | registered forecast ✗ (to 3.6e-4, 1.2 decades); held forecast narrowly ✗ (d = 16 median 0.031, three nets 0.031–0.037) |
| 5 | real refits 1 to 5 times the forecast | ✗: registered forecast 2.6–4.2 at d ≤ 12 but 19–21 at d = 16; held forecast 0.59–1.02 (5 of 6 below 1) |
| 5 | 0 to 2 silent neurons per net | ✓ 0 |
| 6 | equal-budget slope inside the main arm's interval | ✗ +0.00 (−0.09 to +0.11), above the interval; the intervals overlap narrowly, so the plan does not call the trend a budget effect. Without its low-norm d = 8 net the arm gives −0.45 ("After review", point 6) |

## What went wrong on the way, and was fixed

All of it is in PLAN.md's amendments or in the commit history.

* **d = 32 needed 7 GB and was killed** next to d = 24, so d = 28 replaced it (amendment 2.2). d = 32 was not run.
* **Several d = 24 and d = 28 runs were killed for lack of memory.** The causes were Jacobian batches, two Cholesky factors held at once, and unflushed disk writes counting against the memory limit. Each was fixed (amendment 2.3) and the killed runs were restarted from scratch.
* **The registered neuron forecast is degenerate at d ≥ 16.** A second forecast was added before any d ≥ 24 result after step 5 existed, together with a rule for choosing between the two from the real refits (amendment 2.3). `analyze.py` now computes that choice.
* **The search records stored every start's c sorted, so "best of 6 / 12 / 24 starts" always equalled the best.** The one-sidedness check then meant nothing.
  * Fixed in the code (commit 4ca9ba96) for runs started afterwards.
  * For earlier runs, `replay_search.py` replays the evaluation search with the same asked set, random stream and pool. It reproduces the original best c to 3 digits at d = 8, 12, 24 and 28, and gives the start order.
* **When the guided search won, the gradient-only record was overwritten by the final value.** This happened in 9 of the 15 nets (d8 s1, d8 s2, d12 s0, d12 s1, d12 s2, d24 s0, d24 s2, d28 s0, d28 s1). For kind (b) it hit 7 of them, in the records "after_step5" (d8 s2, d12 s2, d24 s0, d24 s2, d28 s0) and "random_control" (d8 s1, d12 s0, d12 s2, d24 s0, d28 s0). Kind (a) adds d12 s1 and d28 s1.
  * The final value is the one the rule uses, so nothing in the decision changed.
  * The gradient-only values are printed in the run logs. `gradient_only.py` reads them from the copies in `results/logs/` into `results/gradient_only.json`. They match the replays to 4 digits where both exist.
  * The bug is fixed for later runs.
* **Side work dropped.** `mf.py` and `mf_validate.py` are matrix-free versions of the price, the finder and the neuron refits, meant for d = 48 to 192. `results/mf_validation.json` has their validation against the dense code at d = 16: conjugate gradients converge to within 0.2% of the exact price in 1,000 iterations. They were not used in any result here. The 10⁵–10⁶-weight runs they were for did not fit in the session.

## Limits

* **Search.** No search is complete (see "After review", point 4). The guided search set c_L in 8 of 15 nets. Its margin over the gradient search is largest at d = 24 and back to 1.00 at d = 28, and it had half the starts at d ≥ 16.
* **The two arms were not searched on equal terms at d ≤ 12.** There, the guided search after step 5 had 40 starts and the random control's had 20, contrary to amendment 2.1. This lowers c_L after step 5 at small sizes, which makes b less negative and step 5 look slightly better against random. If both guided wins at d ≤ 12 came from the extra starts, b would be −0.22 (−0.32 to −0.11), still 75%.
* **The step-5 and random-control evaluations are paired.** They share the seed, the evaluation pool (except edits of the last N_lim asked strings) and the fresh set for guided directions. The ratio range 0.9–1.6 is the spread of a paired comparison.
* **The guided directions at d = 28 come from a matrix-free Lanczos solver** (top 10, tolerance 1e-3). At d ≤ 24 they come from the dense spectrum, as amendment 2.1 fixed. The two were never compared on one net. The jump from d = 24 to d = 28 appears also in the random control, which used Lanczos at both sizes (0.47 → 0.81).
* **The second question list changes more than the list.** `--qseed` also reseeds step 5's pools, the evaluation pool and starts, the spectrum set and the random-control list.
  * So d8 s0's move from c_L = 0.95 to 0.28 mixes list and search variance.
  * The 0.28 comes from a single guided start (the next best is 1.15), at a target with residual ratio 0.305, just above the cut.
  * Before step 5 the two lists agree (0.665 and 0.666).
  * At d = 24 the two lists agree after step 5: c_L 0.60 and 0.55, inside the seed spread there (0.28–0.74). The gradient search set the second list's value (best-of-24 ÷ best-of-12 = 0.93; the guided search gave 0.56). The lists differ more before step 5 (0.76 and 0.43), in the random control (0.47 and 0.29) and for kind (a) after step 5 (0.25 and 0.48). The hidden-direction statistics barely move (D(10) 1,035 and 1,091; max γ 891 and 914).
  * So at d = 24 the question draw moved c_L much less than a seed does, and the other statistics about as much as a seed. At d8 s0 it moved c_L much more. Two pairs cannot say which is typical.
* **One toy family.**
  * Character-level, V = 32, L = 16, two layers, all trained on the same text.
  * p = L·V = 512 in every net, so the √p part of the yardstick is assumed, not tested. An LLM's p is 8 decades larger.
  * d/(V−1) rises from 0.26 to 0.90 across the family. Size is therefore confounded with nearing d ≈ V, which LLMs never do.
* **N_lim is rounded up.** That gives 3.9–4.0% more questions per identifiable direction at d ≤ 16 than the 0.8–1.0% at d ≥ 24. The effect on b is small (about −0.01, modelled, not measured).
* **One decade of ρ, extended over eight.**

## The review

Four reviewers each read one part: the numbers, the decision rule, the code, and the interpretation. A verifier then tried to refute each finding.
* 44 findings: 30 confirmed, 13 partly confirmed, 1 refuted.
* The refuted one said note.md had not been updated; it had, in the working tree.
* Every confirmed number is corrected above.
* The findings that changed the conclusions are "After review", points 1–6, and the scoring of predictions 1, 2 and 5.

A second review, of the finished write-up, used the same four parts and verifiers: 35 findings, 28 confirmed, 7 partly confirmed, none refuted (many found by more than one reviewer).
* **The one that changed a conclusion:** the equal-budget arm's one d = 8 net is below the registered residual-ratio cut, and without it the arm falls steeply, so the arm no longer counts as pointing up (point 6). The check of the fixes, below, found that the steep refit reflects d = 8's leverage, not that net's low norm.
* **Others:** the guided search's margin does not clearly grow with size; the top-5 median must pool both searches; the weighing's inputs are now stated; the note's spare-parts and every-string rows now move with the first row; and several numbers and wordings. All are corrected above and recorded in `verification/reviews.md`, round 5.
* **A check of those fixes** (two more agents) found that my first account of the equal-budget arm blamed its low-norm net, where the arm's own swap shows d = 8's leverage; that the top-5 slope range was too narrow; that kind (a)'s rise also rests on low-norm targets; and that the check rows' arithmetic was unstated. Fixed as above.

## To rerun

From this folder, with `TS` (text file), `MODELS` (where `train.py` writes) and `GRAMDIR` (scratch disk, about 3 GB per run) set:

```
python train.py <d> <seed>                              # d in 8 12 16 24 28, seeds 0-2; TAG=_eq with the budget in PLAN.md
python exact.py <d> <seed> --spec                       # d <= 24; add --dense --refit at d = 8, 12, 16 seed 0
python exact.py 28 <seed>
python spare_posthoc.py 8:0 8:1 8:2 12:0               # held forecast for runs older than amendment 2.3
python exact.py <d> 0 --qseed 1 --spec                 # second question list, d = 8 and 24
python replay_search.py 8:0 8:1 8:2 12:0 12:1 12:2 24:0 24:2 28:0 28:1   # start order for runs older than the fix
python gradient_only.py                                 # gradient-only values from results/logs/
python analyze.py                                       # results/analysis.json and analysis.md
```

A d = 24 run takes 2.0–2.3 hours on one core and about 4.7 GB; a d = 28 run 1.6–1.9 hours and about 4.3 GB.
