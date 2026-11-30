# Statement audit of the four approximation papers, 30 November 2026

*Written by Claude Opus 5.5 (claude-opus-5-5) at Kaarel Hänni's request. AI-agent review, not human peer review.*

This audit asks whether the Lean statements of four approximation papers say what the manuscripts say. It does not check proofs. The papers are:

- [adaptive likelihood calibration](../../works-in-progress/agnostic-adaptive-calibration/);
- [sharp ReLU comparator-growth threshold](../../works-in-progress/agnostic-relu-sharp/);
- [Gaussian width-only](../../works-in-progress/agnostic-gaussian-raw-width-only/);
- [raw width-only](../../works-in-progress/agnostic-raw-width-only/).

The audit used snapshot `ae8dd04f`.

**Result: every main theorem is stated faithfully.** No Lean statement has a material mismatch with its manuscript, and none is vacuous. Several are stronger than the manuscript. Three side results are only partly formalized, and some statements have minor qualifications. Both are listed below.

## Method

Six checkers covered 28 Lean declarations, one group of related statements each. Each checker:

- read the manuscript statement in the LaTeX source, together with the conventions it relies on;
- unfolded the Lean statement and every definition it uses down to Mathlib;
- compared the two clause by clause:
  - architecture and depth convention;
  - prior;
  - likelihood and temperature;
  - calibration rule;
  - prediction rule;
  - data assumptions;
  - comparison class;
  - quantifier order;
  - constants and rates;
- searched for degenerate conventions that would make a statement trivially true:
  - Bochner integrals of non-integrable functions;
  - a Gibbs measure with a zero or infinite normalizer;
  - `sInf` of an empty or unbounded set;
  - `x/0 = 0`;
  - logarithms of nonpositive numbers;
  - truncated subtraction;
  - unsatisfiable hypotheses;
  - unconstrained witnesses.

Each finding below that qualifies a statement was rechecked directly in the code.

The Lean project was not rebuilt. The last recorded kernel audit of these modules is the [25 November record](agnostic-comparator-capacity.md), which predates the main theorems. A source scan of all 3,067 project files found no `sorry`, `admit` or `axiom` declaration.

## Verdicts

| Manuscript statement | Lean declaration | Verdict |
|---|---|---|
| Adaptive Thm 5.1, shallow tanh (34) | `adaptive_tanh_shallow_network_main` | faithful |
| Adaptive Thm 5.1, deep tanh (33) | `adaptive_tanh_deep_network_main` | faithful |
| Adaptive Thm 5.1, ReLU (33) | `adaptive_relu_network_main` | faithful |
| Adaptive Thm 11.2 | `all_scale_gaussian_population_main` | faithful; fallback separate |
| Adaptive §6, Lipschitz activations | `adaptive_lipschitz_network_main` | faithful; different explicit cost with the same powers up to logarithms |
| Adaptive Props C.2, C.3 | `repeated_physical_variance_hyperprior_mean_zero`, `repeated_normalized_temperature_posterior_escapes`, `repeated_normalized_temperature_hyperprior_mean_zero` | partial: scalar core only |
| Adaptive Thm B.1 | `adaptive_raw_subgaussian_transfer` | partial: abstract transfer, premise not discharged |
| Sharp ReLU Thm 6.3 | `relu_sharp_finite_upper` | faithful |
| Sharp ReLU Cor 5.2 at finite scales | `relu_sharp_growing_finite` | faithful; law-uniformity not exported |
| Sharp ReLU Thm 10.2 | `relu_mixture_failure` | faithful; stronger than the manuscript |
| Gaussian Thm 4.2 | `gaussian_width_{boolean,density,slab}_growing` | faithful; calibration labels clipped |
| Gaussian Cor 4.4 | `gaussian_width_literal_{boolean,density,slab}` | faithful; calibration labels clipped |
| Gaussian Prop 1.1 | `fixed_physical_variance_product_readout` | partial: abstract lemma, claim (i) only |
| Gaussian Thm 13.3 | `shallow_gaussian_relu_finite_variance_oracle` | faithful |
| Gaussian Cor 19.5, (EM5), (EM6) | `shallow_gaussian_relu_univariate_wide_polynomial`, `shallow_gaussian_relu_univariate_wide_universal` | faithful; (EM7) not formalized |
| Raw Thm 14.1 | `shared_asinh_{boolean,density,slab}_width_oracle` | faithful; part 1 under the stated alternative hypothesis |
| Raw Thm 14.1, growing classes | `shared_asinh_{boolean,density,slab}_growing_width` | faithful |

Lean counts depth one lower than the manuscripts: Lean's `r` is the paper's `H − 1`, and the teacher's `r` is `h − 1`. Every exponent and threshold accounts for this shift.

The selected likelihoods are the manuscripts' calibrations, not free witnesses:
- the deep root of equation (9);
- the smallest minimizer of (10);
- the unique evidence root;
- the explicit sharp-ReLU schedule.

The comparison networks are population minimizers, or the infimum, over the manuscripts' classes. One sample event covers all eligible widths and prior scales.

## Partly formalized side results

- **Adaptive Props C.2 and C.3.** The Lean theorems prove the limits for the scalar mixture ratios built from the manuscript's marginal likelihoods. The reduction from the network posterior to those ratios is not formalized. It consists of integrating out the readout, Fubini over the hidden weights and the hyperprior, and the bound `|h| ≤ 1`. The theorems are referenced only by `#print axioms` lines.
- **Adaptive Thm B.1.** `adaptive_raw_subgaussian_transfer` formalizes the abstract transfer. Its main premise is the bounded-label oracle for the normalized network, and no Lean theorem proves that premise. No declaration applies the transfer, so the sub-Gaussian extension of the network oracles is not Lean-checked.
- **Gaussian Prop 1.1.** The lemma proves claim (i) for an arbitrary hidden prior with an independent Gaussian readout. It is not instantiated for the network prior and risk. Claim (ii), the posterior-average risk, is Jensen's inequality, and claim (iii), the width-one teacher, is trivial; neither is formalized.

## Statement-level qualifications

In each of these cases the proof already supplies the missing piece; the statement does not export it.

- **`relu_sharp_growing_finite` constant.** The statement chooses its constant and its large-`n` threshold after the data law. The manuscript's constant is uniform over laws. The proof's constant is law-free: `relu_upper_growing_remainders` takes no law argument, and `relu_sharp_finite_upper` is uniform.
- **Clipped calibration labels.** The Gaussian width-only calibration computes its root from `clip M Y / M`, while equation (2) uses `Y/M_n`. The two agree on samples whose labels all satisfy `|Y_j| ≤ M`. The proof's event lies inside that set, but the statement does not say so.
- **Raw Thm 14.1, part 1.** This part is formalized under the manuscript's stated alternative hypothesis: marginally sub-Gaussian labels with a conditional mean bounded by one. The primary hypothesis, conditionally sub-Gaussian noise, implies it by a standard argument that is not formalized.
- **Adaptive Thm 11.2 fallback.** The admissible case and the small-sample fallback are separate theorems.
- **Root uniqueness.** The deep, ReLU and Lipschitz endpoints state that the selector is a positive root of the calibration equation, without stating uniqueness. Uniqueness is proved in `AgnosticAdaptiveSelection.lean`.
- **Clipped risk.** The sharp-ReLU upper bounds omit the posterior-averaged clipped risk. This follows directly from the stated bounds.
- **Cor 4.4 middle inequality.** The Lean statements of Corollary 4.4 omit the middle inequality between posterior-mean risk and posterior-average risk, which is Jensen's inequality.
- **(EM6) sample event.** The (EM6) statement gives one sample event per comparison width.

## Explicit constants

Lean makes explicit the constants the manuscripts leave implicit:

- `C_r = 8 + 17408·2^r` in adaptive Theorem 5.1;
- compiler exponent `b = 32` in both width-only papers;
- `c₀ = 10^16` in Theorem 13.3.

The statistical constants are large, so the bounds as stated become nontrivial only at very large sample sizes:

- **Theorem 13.3.** The condition `λ ≤ 1` first holds near `n ≈ 5·10^31`, at `d = 1`.
- **Corollary 19.5.** Its remainder constant is about `1.9·10^40` for the uniform input law.

The certified content is the shape of each bound: how it depends on `n`, on the comparison network and on `d`.
