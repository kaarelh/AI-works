# Main theorems of the sharp ReLU paper

| Paper statement | Lean theorem | Scope |
| --- | --- | --- |
| `thm:upper` | [`relu_sharp_strong_upper`](../NeuralGeneralization/AgnosticReluSharpUpper.lean) | One measurable IID event covers every eligible width. It bounds each minimizer, the fixed-width limit superior of the posterior-averaged risk, and the corresponding raw and clipped predictions. Lean expresses the limit-superior bound by eventual inequalities with arbitrarily small positive slack. |
| `thm:finite-upper-relu` | [`relu_sharp_finite_upper`](../NeuralGeneralization/AgnosticReluSharpUpper.lean) | The same kind of IID event covers all eligible widths and canonical finite exponents. The statement includes the balanced comparison cost, the objective tail, and raw and clipped posterior-mean risks. |
| `thm:relu-mixture-failure` | [`relu_mixture_failure`](../NeuralGeneralization/AgnosticReluSharpLower.lean) | The strict exponent condition, probability, excess constant, covariance bounds, and width growth are checked. The event permits arbitrary mixtures of raw or pre-clipped finite posterior means and strong-prior minimizers. |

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
