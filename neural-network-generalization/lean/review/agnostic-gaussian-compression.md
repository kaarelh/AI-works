# Gaussian feature compression

**December 15 update.** The [statement table](../../verification/agnostic-statements.md) and [verification record](../../works-in-progress/agnostic-gaussian-raw-width-only/verification/) cover the affine comparator, evidence-root and raw-label schedules, high-scale branch and sample-size statements. Earlier exclusions in the dated notes below describe the source at the time of the review.

| Manuscript step | Lean formalization |
| --- | --- |
| Orthogonal capture of the preceding feature operator | `feature_operator_rank_projection` in [AgnosticGaussianFeatureProjection.lean](../NeuralGeneralization/AgnosticGaussianFeatureProjection.lean) bounds the dimension by the Hilbert–Schmidt energy divided by the squared operator cutoff. It uses a maximal orthonormal family of directions above the cutoff. |
| Conditional residual operator and diagonal limits | `gaussian_residual_operator_diagonal_event` in [AgnosticGaussianResidualTail.lean](../NeuralGeneralization/AgnosticGaussianResidualTail.lean) proves both bounds from the covariance and pointwise variance caps for arbitrary fixed latent shifts. The same measurable event covers every residual coefficient vector. The proof uses exact variance addition and a quarter-net, with concentration obtained from the proved Gaussian transport inequality. |
| Variance-dependent smooth features | `gaussian_tanh_mean_lipschitz`, `gaussian_tanh_square_lipschitz`, and `gaussian_tanh_smoothed_ranges` in [AgnosticGaussianSmoothedFeature.lean](../NeuralGeneralization/AgnosticGaussianSmoothedFeature.lean) give the Lipschitz and range estimates for the Gaussian-smoothed mean and square down to variance zero. |
| Retained and residual coordinates of an actual Gaussian layer | `gaussian_projected_layer_coordinates` and `gaussian_shifted_feature_mean` in [AgnosticGaussianLayerResidual.lean](../NeuralGeneralization/AgnosticGaussianLayerResidual.lean) identify the exact independent Gaussian factors and their smoothed conditional means. `gaussian_feature_complement_covariance` bounds the covariance of the omitted coordinates. |
| Conditioning on preceding random layers | `gaussian_conditional_projected_layer` in [AgnosticGaussianConditionalLayer.lean](../NeuralGeneralization/AgnosticGaussianConditionalLayer.lean) proves the joint measurable residual event. The chosen retained projection comes from a finite family, with rank at most `4 / η` at residual operator cutoff `√η`. Integrating over the selected fibers preserves the exception bound. |
| Averaged factor and pair representation | `gaussian_program_factor_energy`, `gaussian_program_factor_pair_identity`, and `gaussian_program_pair_second_moment` in [AgnosticGaussianProgramMoments.lean](../NeuralGeneralization/AgnosticGaussianProgramMoments.lean) give Bessel's bound, the scalar formula for factor energy, and the exact second moment equal to the retained rank. |
| Factor and variance error in a single layer | `gaussian_program_residual_transfer` in [AgnosticGaussianProgramResidual.lean](../NeuralGeneralization/AgnosticGaussianProgramResidual.lean) transfers the conditional residual event to changes in the retained factors and variance. `gaussian_program_state_propagation` in [AgnosticGaussianProgramState.lean](../NeuralGeneralization/AgnosticGaussianProgramState.lean) bounds the population errors from changing the preceding state. |
| Sampling and the scalar parameter cover | `gaussian_program_factor_sampling` and `gaussian_program_variance_sampling` in [AgnosticGaussianSampledProgram.lean](../NeuralGeneralization/AgnosticGaussianSampledProgram.lean) give the separate sample errors and parameter energy bounds. `gaussian_program_uniform_cover` in [AgnosticGaussianProgramCover.lean](../NeuralGeneralization/AgnosticGaussianProgramCover.lean) covers the resulting compact bounded-parameter family. `gaussian_program_factor_adjacent_exponents` gives the adjacent sample-size exponents. |
| Simultaneous prior event for actual weights | `gaussian_native_good_event` in [AgnosticGaussianNativeGood.lean](../NeuralGeneralization/AgnosticGaussianNativeGood.lean) works at physical scale `τ / √N`. It intersects every internal residual event with the first-layer, internal operator, and readout norm event. |
| Multilayer program construction | `gaussian_program_assembly` in [AgnosticGaussianProgramAssembly.lean](../NeuralGeneralization/AgnosticGaussianProgramAssembly.lean) combines the native first layer, all internal layers, and the clipped terminal readout. It takes quantitative sample and error budgets and proves the resulting population squared error with every coordinate in one fixed parameter box. |
| The all-width program family | `gaussian_large_width_program_approximation` in [AgnosticGaussianProgramLargeWidth.lean](../NeuralGeneralization/AgnosticGaussianProgramLargeWidth.lean) substitutes the effective-width schedule. The smaller widths use exact padding into one native parameter box. `gaussian_program_class_compact` and `gaussian_program_class_uniform_cover` in [AgnosticGaussianProgramCompact.lean](../NeuralGeneralization/AgnosticGaussianProgramCompact.lean) prove compactness and coverage of the union. `gaussian_common_program_approximation` gives its population approximation and prior probability bound in both regimes. |
| Entropy and sample-dependent good sets | `gaussian_common_program_log_card` in [AgnosticGaussianProgramEntropy.lean](../NeuralGeneralization/AgnosticGaussianProgramEntropy.lean) proves the exponents `H²+2H−3` and `4H−2`, with a single logarithmic factor. The finite-dictionary distance test in [AgnosticGaussianProgramGoodTest.lean](../NeuralGeneralization/AgnosticGaussianProgramGoodTest.lean) preserves the prior probability bound and verifies joint measurability for the population and empirical input mixture. |
| Localized statistical comparison | `gaussian_localized_grid_event` in [AgnosticGaussianLocalizedGrid.lean](../NeuralGeneralization/AgnosticGaussianLocalizedGrid.lean) fixes one sample event before the width and prior scale are chosen. The grid entropy gives the localized variance budget in [AgnosticGaussianLocalizedGridBudget.lean](../NeuralGeneralization/AgnosticGaussianLocalizedGridBudget.lean). `gaussian_localized_on_grid_event` in [AgnosticGaussianLocalizedLocal.lean](../NeuralGeneralization/AgnosticGaussianLocalizedLocal.lean) uses the least passing dyadic good-set index to prove the local population inequality and the exponential prior moment on the same event. |

The localized Bernstein budget and its exponents check in [AgnosticGaussianLocalizedBudget.lean](../NeuralGeneralization/AgnosticGaussianLocalizedBudget.lean). The common sample event and the evidence-calibrated oracle are used in the statistical interface below.


## Statistical interface for the Gaussian width manuscript

- [AgnosticGaussianWidthCalibration.lean](../NeuralGeneralization/AgnosticGaussianWidthCalibration.lean) proves uniqueness, measurability and the range of the positive root with the exponents in the manuscript. [AgnosticGaussianLocalizedConstants.lean](../NeuralGeneralization/AgnosticGaussianLocalizedConstants.lean) proves that the displayed logarithmic coefficients suffice, with one constant depending only on hidden depth.
- [AgnosticGaussianWidthCertificate.lean](../NeuralGeneralization/AgnosticGaussianWidthCertificate.lean) proves the population bound on the common event and the fallback at normalized parameter `2 * ω`. The exact prior mean-loss bound of two comes from the independent centered final readout and the bounded tanh hidden features.
- [AgnosticGaussianWidthRawOracle.lean](../NeuralGeneralization/AgnosticGaussianWidthRawOracle.lean) proves `gaussian_width_raw_comparison`, corresponding to `lem:gaussian-interface`. It uses the physical Gaussian prior with `ν = τ²` and the unmodified data and network output in the Gibbs likelihood with parameter `λ = M_n² λ′`. The loss is a mean, so the observation variance is `n λ ν / N`. The same event at confidence `1 − δ` holds at every width at least the fixed comparison width and every `0 < ν ≤ 1`.
- [AgnosticGaussianWidthNormalization.lean](../NeuralGeneralization/AgnosticGaussianWidthNormalization.lean) proves equality of the normalized proof posterior and the physical raw posterior when the sample labels lie in the cap. The label-tail proof integrates the marginal squared overshoot and charges at most `δ / 4` for that sample event. Population Minkowski and Jensen give the manuscript's tail term and the raw posterior mean bound.

## Coefficient-free comparisons

- [AgnosticGaussianWidthCompilerOracle.lean](../NeuralGeneralization/AgnosticGaussianWidthCompilerOracle.lean) selects a deterministic near-minimizer over all finite affine ReLU coefficients. It rescales only the comparison network's readout, charges the population clipping and compiler errors, and gives a common event for widths that contain the compiled network.
- [AgnosticGaussianWidthBooleanOracle.lean](../NeuralGeneralization/AgnosticGaussianWidthBooleanOracle.lean) uses the actual signed-majority realization at accuracy `n⁻²`. Its cap has exponent `32` and its hidden depth condition is `H ≥ 32(h + 1)` in the manuscript's notation.
- [AgnosticGaussianBoxNetwork.lean](../NeuralGeneralization/AgnosticGaussianBoxNetwork.lean) realizes the two-hidden-layer box construction with an exact constant wire. Lean verifies its coefficient cap, the `2^d` overlap bound in [AgnosticGaussianBoxGrid.lean](../NeuralGeneralization/AgnosticGaussianBoxGrid.lean), and the output envelope after any number of signed copying layers.
- [AgnosticGaussianWidthContinuousOracle.lean](../NeuralGeneralization/AgnosticGaussianWidthContinuousOracle.lean) proves the coefficient-free oracle for bounded density and slab regularity with the deterministic width and coefficient counts of this grid. The density parameter in Lean is relative to the uniform probability law on the cube. The slab bound uses unit Euclidean normals as in the manuscript.
- [AgnosticGaussianWidthCompilerResources.lean](../NeuralGeneralization/AgnosticGaussianWidthCompilerResources.lean) proves the density powers `d` and `max(d, 2)`, and the slab powers `d/α` and `max(d/α, 1/α + 1/α²)`, with the stated logarithmic coefficient factor.

## Shallow ReLU with finite-variance labels

- [AgnosticGaussianWideVariance.lean](../NeuralGeneralization/AgnosticGaussianWideVariance.lean) proves the wide finite-variance path oracle (GF2), also at arbitrary likelihood scales between the prescribed lower bound and one. The theorem applies on a common event at all `N ≥ n` and `0 < ν ≤ 1`.
- [AgnosticGaussianAllWidthRelu.lean](../NeuralGeneralization/AgnosticGaussianAllWidthRelu.lean) proves (GA3) at every learner width that can accommodate the comparison network. Both theorems use the original likelihood at physical variance `n λ ν / N`.
- [AgnosticGaussianUniversalSchedule.lean](../NeuralGeneralization/AgnosticGaussianUniversalSchedule.lean) proves that the two schedules with logarithmic powers six and eight are eventually admissible in each fixed dimension. The schedules are independent of the label moment bound and confidence. The onset can depend on both.
- [AgnosticGaussianShallowTeacher.lean](../NeuralGeneralization/AgnosticGaussianShallowTeacher.lean) proves continuity of the risk with finite-variance labels and existence of a population minimizer on each coefficient box. Its path bound is `2*d*k*B²` at width `k`. An affine teacher of width `k-1` and cap `B ≥ 1` embeds in this box by adding the constant wire.
- [AgnosticGaussianShallowGrowing.lean](../NeuralGeneralization/AgnosticGaussianShallowGrowing.lean) gives growing-width risk bounds at comparator width `⌊n^(1/4)⌋+1`, including the bias wire. The bounds hold for the infimum over the coefficient box. At widths `N ≥ n` the remainder is of order `(1+log(n+2))^7*n^(-1/4)`. At widths `N ≥ ⌊n^(1/4)⌋+1` it is of order `(1+log(n+2))^9*n^(-1/4)`.

## All-width bounded monotone activations

- [AgnosticGaussianMonotonePatterns.lean](../NeuralGeneralization/AgnosticGaussianMonotonePatterns.lean) represents the values of any bounded monotone ridge on a finite input list as a probability mixture of affine halfspace patterns. The threshold at a plateau uses the largest observed preactivation in the nonpositive class. The dictionary size is at most `(n+1)^(d+1)` and the signed hull retains its variation budget.
- [AgnosticGaussianMonotoneCover.lean](../NeuralGeneralization/AgnosticGaussianMonotoneCover.lean) obtains internal supremum-norm covers by independent sparse averaging within that dictionary. At tolerance `B/2^k` the log cardinality is bounded by a universal multiple of `(d+1)*4^k*(1+log(n+1))^2`. The relative squared-loss proof accepts these covers directly. [AgnosticGaussianMonotoneSquare.lean](../NeuralGeneralization/AgnosticGaussianMonotoneSquare.lean) checks one relative squared-norm event for all finite signed ridge sums and all tolerances.
- [AgnosticGaussianMonotoneMultiplier.lean](../NeuralGeneralization/AgnosticGaussianMonotoneMultiplier.lean) proves the uniform weighted multiplier estimate for any square-integrable multiplier, including the actual residual `Y-g(X)`. The finite halfspace count gives one logarithm in its second-moment estimate. A dense parameter sequence extends the bound to all parameter vectors.
- [AgnosticGaussianBoundedComparison.lean](../NeuralGeneralization/AgnosticGaussianBoundedComparison.lean) proves (AW2) with balanced clone groups and a penalty on the full quadratic energy. Balanced groups preserve the comparison function and readout variation exactly. The constants account for the difference between balanced groups and equal-sized groups with unused neurons. Gaussian perturbations are in the native physical coordinates and their root-mean-square output error is uniform in width.
- [AgnosticGaussianBoundedOracle.lean](../NeuralGeneralization/AgnosticGaussianBoundedOracle.lean) proves (AW3) for the ordinary raw likelihood and prediction at every `N ≥ C`, including a common event for all eligible likelihood and Gaussian prior scales. The proof integrates a global relative inequality over the full posterior. It gives coefficient one and the resource `1 + E_g + (d+2) log(e (n+1) (V+1) (sqrt(L)+1))`. The `n+1` in the logarithm changes the paper's resource by at most a constant factor for positive sample size. The proof uses the (a_0=d) prior convention.
- [AgnosticGaussianBoundedScale.lean](../NeuralGeneralization/AgnosticGaussianBoundedScale.lean) bounds the statistical scale by `C_K (d+1) log^4(e n L)/n` and checks the balanced choice in (AW4). The stated nontrivial-range condition ensures the balanced likelihood is admissible.
- [AgnosticGaussianBoundedGrowing.lean](../NeuralGeneralization/AgnosticGaussianBoundedGrowing.lean) checks (AW7) at the fixed schedule `λ=n^(-3/4)` with no moment bound or confidence input. For teacher width `⌊n^(1/4)⌋` and fixed coefficient cap, it minimizes risk on the compact teacher box and proves a coefficient-one bound with remainder of order `(1+log(n+2))^4*n^(-1/4)` at every learner width at least the teacher width.

## Variation-weighted midpoint oracles

The manuscript's variation resource (AD1) is `gaussianMidpointResource`.
`gaussian_variation_comparison_pack` samples exactly the learner's \(N\)
rows independently from the teacher with probabilities proportional to
absolute readout weights. Each sampled network has the original variation
\(V\). The mean incoming energy is \(J_g\), the charged readout energy is
\(2V^2\), and the mean empirical squared loss exceeds that of the teacher
by at most \(K^2V^2/N\). This includes the zero-variation case. Integrating
the full-coordinate Gaussian comparison for each sampled network preserves
the needed energy penalty. The sampling error is absorbed into
\(K^2\lambda V^2\) as soon as \(N\lambda\ge1\).

| Manuscript result | Checked Lean theorem |
| --- | --- |
| (FV2)–(FV3), unrestricted labels of finite second moment | `shallow_gaussian_finite_variance_midpoint` |
| (FV4), balanced finite-variance scale | `shallow_gaussian_finite_variance_midpoint_balanced` |
| (AD10), bounded labels and comparator bounded by one on the cube | `shallow_gaussian_all_d_sharp` |
| (WM2), bounded labels and arbitrary fixed comparator | `shallow_gaussian_uncapped_all_d` |
| (WM3), balanced scale | `shallow_gaussian_uncapped_all_d_balanced` |

For bounded labels, `gaussian_monotone_bounded_multiplier_event` uses
exponential symmetrization and the weighted finite halfspace patterns.
Its square-root term uses the residual second moment. The linear term
uses the residual envelope, which the nontrivial resource range absorbs
in (WM2). The finite-variance route uses the square-moment multiplier and
keeps the \(1/\delta\) dependence in (FV2). The transfer controls the
unrestricted posterior and its ordinary mean under the original data law.
Both routes preserve the paper's coefficient one and the fourth
logarithmic power in its statistical scale. The checked constants use
\(a_0=d\) and the physical variance \(n\lambda\nu/N\).

## Uniform-interval schedule obstruction

- `gaussian_radial_posterior_energy` differentiates the Gaussian evidence after a radial change of variables. The squared-loss factor bounds the weighted cross term uniformly near the scaling parameter one. The proof differentiates the scalar dilation and uses the positive homogeneity of ReLU, including at gate boundaries.
- `shallow_gaussian_relu_radial_energy` transfers that identity to the original Gaussian coordinates. It gives the exact dimension term \((d+2)\nu\) and the empirical label-square contribution divided by \(2\lambda\).
- `gaussian_triangle_square_moment` and `gaussian_triangle_network_correlation` give the moment \(1/3\) and the bound \(Q_N(w)/(24m^2)\). Affine orthogonality makes each neuron's contribution vanish on every period without an interior kink. The one-period hinge integrals are evaluated explicitly.
- `gaussian_triangle_zero_risk_teacher` verifies the exact width \(2m+1\), coefficient cap \(4m\), and zero risk under the noiseless triangular law on the uniform interval.
- `shallow_gaussian_univariate_schedule_obstruction` proves both sample-wise lower bounds with the empirical label-square term. `shallow_gaussian_univariate_obstruction_iid` checks the almost-sure and expected-risk bounds under IID noiseless training data.

## Coefficient-free univariate comparison spline

The interpolation proof uses a uniform grid of spacing \(\Delta\in[t,2t]\).
A cell without an original knot is unchanged. A slope jump at a grid
point requires a knot in the open interval spanning the two neighboring
cells. Each original knot therefore marks at most one cell and at most
two possible new slope jumps. This proves the error estimate and the
width bound with a grid proof of the paper's spline comparison.

`clipped_shallow_relu_interval_knots` checks that clipping a rescaled
width-\(C\) shallow ReLU teacher to \([-1,1]\) uses at most \(3C+2\) knots.
`clipped_shallow_relu_spline_compiler` converts it to a raw shallow
network of width at most \(6C+6\) and path mass at most
\(2+(4+16(3C+2))/t\). Its output lies in \([-1,1]\) on the interval.
The integrated absolute error is at most \(4\kappa(3C+2)t^\alpha\) under
the paper's upper interval-mass bound.

## Marginal sub-Gaussian observations and univariate width

`shallow_gaussian_relu_label_normalization` transports the proof
posterior at prior scale `ν/M` by multiplying every parameter by
`sqrt M`. Homogeneity gives exactly the original prior and likelihood
on the sample event where all labels already lie within the proof
cap. `shallow_gaussian_relu_transfer_normalized_risk` recovers the
raw posterior and ordinary raw mean risks on the original joint law.

`shallow_gaussian_relu_wide_marginal` gives the wide confidence bound
in the manuscript's normalization schedule (GG1) at physical scale
`M² l`, with the sample-size condition `M l ≤ 1`. The learner can
be narrower than the comparator. `shallow_gaussian_relu_wide_marginal_expectation`
integrates this result at confidence `n⁻²⁰`. The polynomial
exceptional-sample estimate holds for arbitrary finite observed labels
and the eighth label moment follows from the exponential envelope.

`shallow_gaussian_relu_univariate_width_oracle` proves the coefficient-one
comparison with the infimum of the arbitrary-coefficient width class.
Every \(N\ge6C+6\) and \(0<\nu\le1\) shares its sample event. The
resolution identity gives the factor
\((C+1)\kappa^{1/(\alpha+1)}n^{-\alpha/(2(\alpha+1))}\) explicitly.
The deterministic likelihood scale can be chosen independently of the
comparison width, interval-mass constants, and comparison risk.
The proof uses the all-width bounded-label oracle after normalization
and instantiates the variance parameter mapping above. The theorem
gives a separate event for each declared comparison width.

## Empirical design comparison on one interval

`iid_interval_right_tail_event` controls the empirical masses of all
right-tail subintervals in a finite family of equal-length bins.
It extends finite-grid Bernstein bounds to all thresholds by
monotonicity and the upper interval-mass bound.
`lipschitz_interval_integral_discrepancy` uses the layer-cake formula
on increasing functions to turn this CDF event into an integral
comparison. `interval_cell_sq_integral_discrepancy` gives a local
relative squared-norm bound for every continuous function with a
Lipschitz secant residual and a lower interval-mass bound.

## Localized univariate losses and the wide posterior

The uniform-grid design event gives the manuscript's relative
squared-norm bound with a remainder proportional to the squared secant
variation. The secant variation of either shallow ReLU or tanh is at
most twice its path mass. Both results hold uniformly over finite
network widths.

The multiplier proof uses interval tails weighted by the positive and
negative parts of the bounded residual. On each cell, the population
squared norm controls the affine part and the secant variation controls
the interpolation residual. A proof grid with resolution determined by
the path-penalty coefficient gives the multiplier remainder explicitly.
The resulting relative squared-loss event includes the original
empirical risk with the actual observed labels.

`shallow_gaussian_relu_univariate_wide_sharp_at_scale` combines this
event with the Gaussian empirical midpoint comparison. It proves a
coefficient-one path oracle simultaneously at all learner widths at
least the sample size and at all the paper's finite Gaussian scales.
The path-penalty condition is explicit and the proof retains the
unrestricted prior, likelihood, and posterior mean.
`shallow_gaussian_relu_univariate_wide_width_at_resolution` applies this
oracle to the infimum over the arbitrary-coefficient width class.
It gives the finite-sample bound as a function of the spline resolution
and the likelihood scale.

## Localized comparison at the compiler width

`shallow_gaussian_relu_univariate_localized_at_scale` replaces the wide
empirical midpoint by a balanced Gaussian comparison that fits at
every learner width at least the comparator width. It controls excess
risk above a measurable conditional-mean baseline, with the relative
risk tolerance appearing explicitly. Using baseline zero gives a
bound in terms of ordinary risk. The width-class version
`shallow_gaussian_relu_univariate_localized_width_at_resolution`
works for every learner width at least (6C+6).

## Shallow tanh with the native Gaussian posterior

The independent Gaussian prior can be grouped by neuron pack via a
measure-preserving equivalence. Complementary coordinate replacements
of a posterior draw by independent comparison packs have total KL
bounded by the original KL plus one comparison bank's KL. Averaging
the two empirical squared losses over independent fair masks retains a
half-distance penalty and produces a variance term of order (1/N).
This proves the strong midpoint inequality for the actual Gaussian
tanh likelihood at (Nlambdage4). The formal argument uses
complementary Bernoulli masks in place of a fixed-size subset.

A uniform mixture of smoothed teacher packs satisfies the stated KL
and moment estimates. Its mean is independent of the Gaussian prior
scale. `shallow_gaussian_tanh_univariate_midpoint_at_scale`
applies the localized loss estimate to the original bounded teacher
and pays an explicit smoothing error. It proves a coefficient-one
risk bound simultaneously in the prior scale and eligible learner
width, with the multiplier and design remainders displayed separately.

## Optimized schedules and finite moments

The wide shallow ReLU oracle now has the declared-width and shared
universal likelihood schedules in Lean. The localized oracle has the
declared budget, the width-independent polynomial schedule, and the
width-independent near-one schedule with a common event across eligible
comparison widths. The tanh midpoint oracle yields the bounded-label
polynomial. These statements exhibit the confidence factors and their
finite-sample admissibility conditions explicitly.

The univariate schedule transfers use deterministic label normalization
and the original joint input law. The normalized activation for bounded
learners and the rescaled Gaussian variance for ReLU give exactly the
physical posterior at the rescaled likelihood. The resulting sub-Gaussian
oracle bounds retain coefficient one, or the same near-one slack in
excess risk, with the absolute tail correction displayed. The all-width
ReLU finite-variance oracle has a sub-Gaussian expected-risk companion.
The bounded monotone oracle has both the sub-Gaussian probability and
expected-risk versions. Moment bounds for the raw posterior control
the contribution from the exceptional samples in each expectation proof.

## Universal consistency in probability

`shallow_relu_approximation_L2` and
`shallow_bounded_monotone_approximation_L2` prove approximation on any
finite input measure supported on the cube. Orthogonality to every
affine ridge forces the signed integrable density to vanish on every
closed halfspace. This uses bounded pointwise approximations of the
halfspace indicator, including its boundary, and uniqueness of the
dual characteristic function. The approximating finite ridge sums
are realized by the actual shallow architecture.

`shallow_gaussian_relu_universal_consistency` and
`shallow_gaussian_bounded_monotone_universal_consistency` use that
density and the Bayes risk decomposition to prove the two arms of the
universal consistency corollary. The likelihood schedules are
independent of the label moment. For each error and failure tolerance
there is one finite width threshold and, eventually in sample size,
one event that works for all larger finite widths and all Gaussian
scales in the paper's range. The raw posterior mean and posterior
average both lie between the Bayes risk and the stated tolerance.

The declared-resource arbitrary-input midpoint schedule
`shallow_gaussian_all_d_declared_polynomial` gives the balanced
square-root remainder for (AD11) and (WM3). It uses a declared
resource bound and verifies the width condition at every learner
width at least the sample count.

## Uncapped comparisons under marginal label tails

`shallow_gaussian_midpoint_marginal` gives (WM2) under the marginal
sub-Gaussian envelope. The proof uses a deterministic label cutoff,
transfers the population loss back to the original distribution, and
preserves the original Gibbs temperature. The uniform statistical
scale is bounded by a constant times `log(e*n/δ)^5/n`, and the label-tail
remainder is bounded by a constant times `n^(-10)`.
[Marginal-label theorem](../NeuralGeneralization/AgnosticGaussianMidpointMarginal.lean)

`shallow_gaussian_midpoint_log_schedule` gives (WM8) with the exact
temperature `log(e*n/δ)^7/n`. The class action budget controls the
penalty, while the temperature is independent of that budget. One
event for a deterministic near-minimizer gives the coefficient-one
infimum for both risks and covers all learner widths at least `n`.
[Class and schedule theorems](../NeuralGeneralization/AgnosticGaussianMidpointSchedule.lean)

`shallow_gaussian_midpoint_growing_coefficients` uses the declared width
and coefficient exponents to obtain the rate with polynomial power
`u+v-1/2`. `shallow_gaussian_hardtanh_growing_relu` implements the
affine ReLU teacher by an exact hardtanh network on the input cube.
The variation grows at most as the width times the squared
coefficient cap, and the incoming action is at most `9*d`. This gives
the paper's `u+2*v-1/2` rate for that learner.
[Growing comparison classes](../NeuralGeneralization/AgnosticGaussianMidpointGrowingClasses.lean)

## Coefficient-free growing classes

`gaussian_width_boolean_growing`, `gaussian_width_density_growing` and
`gaussian_width_slab_growing` give the three cases of the deep Gaussian
width-only theorem with explicit logarithmic factors. The deterministic
compiler budget is substituted into the physical likelihood oracle
without changing the prior, the posterior, or its common confidence
event. The two statistical powers are `-1/v_H+2a` and
`-1/ρ_H+2r_H*a`. They use `a=2*32*h*u` on Boolean inputs,
`a=(d+max(d,2))*(h*u+t)` for bounded density, and the slab exponent
from the paper. The rate algebra proves that these terms vanish with
the stated strict growth inequalities.
[Growing-class theorems](../NeuralGeneralization/AgnosticGaussianWidthGrowingCases.lean)

The three `gaussian_width_literal_*` theorems use the exact exponents
in the polynomial-width corollary. Their proofs check eventual compiler
containment at learner width `n` and keep one event for all larger widths
and prior scales.
[Literal schedules](../NeuralGeneralization/AgnosticGaussianWidthLiteralSchedules.lean)

`gaussian_width_boolean_samples` gives the sufficient sample budget
uniformly in dimension and teacher width. It uses the explicit factor
`(d+1)^2*((d+1)*(C+1)^h)^(128*v_H)*ε^(-v_H)` times a logarithmic
factor and a constant depending on the fixed depths and label scale.
The event controls both physical posterior risks at every width that
contains the Boolean compiler.
[Boolean sample bound](../NeuralGeneralization/AgnosticGaussianWidthBooleanSamples.lean)

## Statement notes (30 November 2026)

A [statement audit](agnostic-statement-audit-2026-11-30.md) found the main Gaussian width-only statements faithful, with these qualifications.

- **Calibration labels.** In `gaussian_width_{boolean,density,slab}_growing` and the `gaussian_width_literal_{boolean,density,slab}` theorems, the evidence root is computed from the clipped normalized labels `clip M Y / M` (`gaussianWidthNormalizeLabel`). The manuscript's equation (2) uses `Y/M_n`. The two agree on samples with every `|Y_j| ≤ M`, and the proof's sample event lies inside that set (`AgnosticGaussianWidthRawOracle.lean`). The statements do not export this containment.
- **Proposition 1.1.** `fixed_physical_variance_product_readout` proves claim (i) for an arbitrary hidden prior with an independent Gaussian readout. No declaration instantiates it for the actual network prior and risk. Claim (ii), the posterior-average risk, and claim (iii), the width-one teacher, are not formalized.
- **Corollary 19.5.** The universal schedule in `shallow_gaussian_relu_univariate_wide_universal` does not depend on the comparison width, but each comparison width gets its own sample event. The word "shared" above refers to the schedule. The sample-size inversion (EM7) has no Lean statement.
- **Corollary 4.4.** The Lean statements give both upper bounds but not the middle inequality between posterior-mean risk and posterior-average risk, which is Jensen's inequality.
