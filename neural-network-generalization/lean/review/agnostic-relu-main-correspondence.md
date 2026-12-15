# Main theorems of the sharp ReLU paper

**December 15 update.** The [current table](../../verification/agnostic-statements.md) includes the uniform growing-width result and the [strong and finite upper bounds for clipped draws](../NeuralGeneralization/AgnosticReluSharpUpper.lean). The qualifications at the end of this record describe the November versions.

| Paper statement | Lean theorem | Scope |
| --- | --- | --- |
| `thm:upper` | [`relu_sharp_strong_upper`](../NeuralGeneralization/AgnosticReluSharpUpper.lean) | One measurable IID event covers every eligible width. It bounds each minimizer, the fixed-width limit superior of the posterior-averaged risk, and the corresponding raw and clipped predictions. Lean expresses the limit-superior bound by eventual inequalities with arbitrarily small positive slack. |
| `thm:finite-upper-relu` | [`relu_sharp_finite_upper`](../NeuralGeneralization/AgnosticReluSharpUpper.lean) | The same kind of IID event covers all eligible widths and canonical finite exponents. The statement includes the balanced comparison cost, the objective tail, and raw and clipped posterior-mean risks. |
| `thm:relu-mixture-failure` | [`relu_mixture_failure`](../NeuralGeneralization/AgnosticReluSharpLower.lean) | The strict exponent condition, probability, excess constant, and width growth are checked. The input covariance bounds are proved separately, by `reluMixtureDataLaw_inputCovariance`. The event permits arbitrary mixtures of raw or pre-clipped finite posterior means and strong-prior minimizers. |

The Lean architecture has `r + 1` hidden layers and total affine depth
`r + 2`. The prior argument `σ` is the standard deviation in
whitened coordinates. The finite posterior uses the manuscript's
likelihood factor with denominator `2 * λ * σ^2`.

The revised manuscript's explicit calibration is the one in
`reluShellDeviation` and `reluUpperRegularization`. The capacity
term has a squared logarithm. The strict exponent conditions and
the stated rates up to logarithms retain the same powers of sample
size. The inference of the growing-comparator rate from the explicit
upper bounds is given in the manuscript's corollary.

[Concentration proof and dependency repair](agnostic-smooth-loss-dependency.md) ·
[Lower-bound details](agnostic-relu-sample-mixture.md)

The growing-class corollary is checked by `relu_sharp_growing_strong`
and `relu_sharp_growing_finite`. A deterministic population minimizer
over the width and coefficient box also minimizes among narrower
networks by zero padding. The explicit shell calibration and
perturbation term give a fourth power of the sample logarithm times
the paper's polynomial rate. The same event covers the raw and
clipped conventions at the eligible learner widths and scales.

## Lower-bound consequences

`relu_mixture_failure_width_four` uses the same finite posterior and
strong-prior mixture family with a width-four teacher and growing
coefficient cap. `relu_no_joint_sample_polynomial` instantiates the
unit-capped lower bound at a fixed depth chosen from the proposed
width degree. The admissible sample count eventually exceeds every
bound of the stated polynomial form, while the lower bound holds with
probability at least one half.

`relu_individual_posterior_failure` gives the individual-posterior
corollary with its stated sample probability and excess constant.
Only singleton occupancy and the total number of signal observations
enter the event. Its low-temperature proof uses the singleton cells
to bound population risk directly. The high-temperature proof bounds
the posterior expectation of the absolute inner-pair output
difference. The theorem covers the raw and clipped posterior-average
risks, the raw mean, clipping that mean, and the mean of clipped draws.

`relu_localized_mixture_failure` proves the corollary for every fixed
noise mass `p` in `(0, 9/10]`. The atom law has Bayes risk `p`. The
same measurable sample event covers raw and pre-clipped posterior
means and strong-prior global minimizers. It gives the paper's
probability bound and the excess `p^3 * exp(-2*p) / 600000`. The proof
counts only the inner signal labels in the low-temperature fitting
budget and uses the outer anchors' zero residual in the population
separator. [Localized-noise theorem](../NeuralGeneralization/AgnosticReluLocalizedLower.lean)

## Statement notes (30 November 2026)

A [statement audit](agnostic-statement-audit-2026-11-30.md) found the theorems above faithful to the manuscript, with two qualifications.

- `relu_sharp_growing_finite` chooses its constant and its large-`n` threshold after the data law (`∃ C > 0, ∀ᶠ n` follows `D`). So the statement alone lets them depend on the law, while the manuscript's constant is uniform over input and label laws. The proof's constant does not depend on the law: `relu_upper_growing_remainders` takes no law argument, and `relu_sharp_finite_upper` is uniform. Moving `∃ C` before `D` would export this.
- The upper-bound statements cover the posterior-averaged raw risk and four mean-type predictions, but not the posterior-averaged clipped risk. That case follows immediately, because clipping lowers each squared loss against labels in `[-1, 1]`.
