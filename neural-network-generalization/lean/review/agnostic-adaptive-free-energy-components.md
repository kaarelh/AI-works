# Adaptive free-energy components

| Manuscript ingredient | Lean declaration |
| --- | --- |
| Gaussian-block energy law, including its exponential moment and tilted power bound | `adaptive_prior_energy_moments` |
| Population-risk envelope, posterior energy budget, and the raw-risk tail of size `n⁻⁴` | `adaptive_loss_envelope`, `adaptive_posterior_budget`, `adaptive_posterior_risk_tail` |
| A common IID deviation event across learner indices on dyadic energy classes | `adaptive_statistical_event` |
| Deep root and shallow square-root capacity certificates given that event | `adaptive_deep_certificate_from_event`, `adaptive_shallow_certificate_from_event` |
| Unique measurable deep root and measurable smallest minimizer of the shallow certificate | `adaptive_deep_calibration`, `adaptive_shallow_calibration` |
| Empirical comparison remainders | `adaptive_deep_comparison`, `shallow_certificate_comparison` |
| Abstract deep and shallow adaptive oracle inequalities, on shared measurable sample events | `adaptive_deep_abstract`, `adaptive_shallow_abstract` |
| Actual canonical Gaussian prior law | `adaptive_smallPrior_energy_law`, `adaptiveCanonicalNetworkPrior` |

The common event uses the checked square-loss concentration
introduced for the sharp ReLU paper. Its explicit capacity term
has a squared logarithm and takes the capacity bound over sample
lengths through twice the training sample size. The learner-specific
comparison guarantees and neural capacity bounds are separate from
these abstract components.

The abstract proofs use a second-countable parameter space and
continuous empirical and population risks to obtain a countable
determining class. The predictors and Gaussian energy are jointly
measurable. These conditions are available for the real neural
parameter spaces and their countable width unions.

For ReLU, `adaptive_relu_certificate` verifies the deep abstract
theorem on the actual physical Gaussian posterior for all
eligible widths and scales on one sample event. The explicit
fixed-teacher cost is proved by `adaptive_relu_teacher_neighborhood`.
The population arithmetic, compact teacher-class minimum, and
countable failure allocation are checked in
`AgnosticAdaptivePopulation.lean` and
`AgnosticAdaptiveTeacherClasses.lean`.

The canonical ReLU case of `thm:network-main` is proved by
`adaptive_relu_network_main`. Its measurable event covers the
individual learner widths, all eligible real scale exponents,
and the infimum over the positive integer teacher widths and
coefficient caps. `bounded_output_pad` identifies the fixed-width
coefficient box with the functions realizable at or below that
width. The two explicit calibration factors in the revised paper
are `adaptiveStatCoefficient` and `adaptiveReluPopulationResource`.

The tanh norm capacity in `lem:tanh-capacity` is checked by
`deep_tanh_post_first_rademacher` for positive energy caps and all
positive learner widths simultaneously. It uses the unrestricted
first-layer affine-halfspace bound, the common-threshold clipping
mixture, and the post-first-layer norm product. The bounded teacher
embedding and amplitude estimates are checked by
`bounded_teacher_clone_energy_le`, `tanh_teacher_amplitude`, and
`tanh_output_amplitude_energy`.

Both canonical tanh cases of `thm:network-main` are checked by
`adaptive_tanh_deep_network_main` and `adaptive_tanh_shallow_network_main`.
The capacity uses `tanhCapacity d r (n+n)`, with Lean's `r`
counting hidden layers after the first one. The comparison cost
uses the actual full Gaussian neighborhood of the cloned teacher.
The physical posteriors use the canonical scale on each width.
The deep selector uses the free-energy root, and the shallow
selector is the smallest minimizer of the physical certificate.
The population bounds include the infimum over all eligible teacher
caps, the probability and risk tail in the paper, and the same
risk bound for the raw posterior mean. The shallow constant is 32.

The all-prior-scales branch has the following checked ingredients.

| Manuscript ingredient | Lean declaration |
| --- | --- |
| Positive measurable real-power root and its admissible range | `all_scale_freeEnergy_calibration` |
| Physical operator-norm and boundary-block tails for the whole scale range | `all_scale_operator_norm_tail` |
| Operator-norm exponential moment with the paper's constant | `all_scale_operator_norm_log_mgf` |
| Width-uniform prior loss moments for activations of at most affine growth, including a nonzero value at the origin | `all_scale_prior_empirical_moments`, `all_scale_prior_population_moments` |
| Weighted raw-risk tail of order `n⁻³` | `all_scale_joint_tail` |
| Actual finite Gibbs and raw-mean risk certificate given the local statistical inequality | `all_scale_raw_certificate_from_local` |
| Uniform network amplitude and Lipschitz bounds, including the tanh power refinement | `all_scale_network_amplitude_lipschitz`, `all_scale_network_amplitude_refined` |
| Finite dyadic covers and a common local statistical event | `cubeGridCover_log_card_le`, `select_all_scale_grid_pair`, `all_scale_common_statistical_event` |
| Actual Gaussian posterior and raw-mean certificate `ag-thm:certificate` | `all_scale_network_certificate` |
| Balanced clone output, energy, and common low-dimensional row and state support | `output_grouped`, `groupedWeights_energy_le`, `exists_adapted_grouped_clone` |
| Uniform Gaussian teacher neighborhood with the exact half-energy exponent and specified cylinder cost | `all_scale_teacher_neighborhood_log_cost` |
| Free-energy comparison against any eligible teacher throughout the selected range | `all_scale_teacher_freeEnergy_comparison` |
| All-scale population oracle `ag-thm:main`, including the tanh refinement | `all_scale_gaussian_population_main` |

The all-scale population theorem uses a prior standard deviation of
`τ / √N` in whitened coordinates. The Gaussian likelihood corresponds
to a Gibbs temperature of `2λ / ω` for mean empirical square loss.
The result includes the positive measurable root, its full range,
the risk infimum over the integer teacher caps, and the additive
`n⁻³` tail for both risks. The identical prior for each canonical
`γ ≥ 1` is checked by `allScaleCanonicalIndex_prior`. The cap
concentration uses deterministic population minimizers.

The proof of the neighborhood uses the constrained-coordinate box
and the independent free-coordinate operator event. The free
component annihilates the teacher states, and the selected component
has Frobenius norm at most `η √m`. The translation bound keeps the
manuscript's factor of one half on the center energy. This gives the
specified neighborhood cost with the same `T_g`, `P_g` and
`η`. The formalization uses the admissible calibration. The
nonadmissible fallback and the separate selective ReLU refinement
are outside this theorem.

## Marginal label tails and variance normalization

`adaptive_raw_subgaussian_transfer` transfers any bounded-label
calibration satisfying the stated observation-map and integrability
premises. The temperature may depend on the entire normalized sample.
The proof keeps one common event across eligible architecture and
prior indices. `free_energy_scaled_square_loss` identifies the
observable root's free energy exactly, and
`adaptive_subgaussian_remainder_scale` gives the manuscript's
(T^{2/r}) and (T^2) factors.

`repeated_variance_weight_and_mean` integrates the repeated-input
Gaussian likelihood, with the common Gaussian normalization factor
omitted from both posterior integrals. The formula includes a
degenerate variance-zero Gaussian. The physical variance hyperprior
collapse is proved for every proper law on positive variances, with
an arbitrary width-dependent law of conditional readout variances.
The normalized-temperature result proves escape from every bounded
temperature interval and collapse of the raw posterior mean under an
unbounded prior. The proof uses the exact likelihood after rescaling
and uniform upper and lower evidence bounds.

## Full-energy oracle for globally Lipschitz activations

The Lipschitz oracle uses an internal net of scalar links at each
dyadic precision. For each consecutive pair of net representatives,
ordinary Rademacher contraction bounds the mean of its sign
supremum. The scalar difference has a small uniform envelope, which
bounds each coordinate difference and controls the maximum over the
finite set of pairs. Summing the dyadic increments yields
`scalar_link_rademacher_sum_bound` without a Gaussian-process
comparison theorem.

`lipschitz_network_sample_feature_budget` verifies inclusion of the
actual finite network in the iterated absolutely convex sample hull.
The energy bound handles activation offsets and every learner width.
`adaptive_lipschitz_certificate` verifies the observable free-energy
root, and `adaptive_lipschitz_network_main` gives the population oracle
simultaneously over integer width and coefficient caps. The Gaussian
comparison uses the already verified clone construction with
coordinatewise neighborhoods. Its explicit cost differs from the
manuscript's full-coordinate perturbation cost and has the same
quadratic teacher-resource powers up to logarithms. The statistical
exponent is total affine depth.

## Shallow ReLU path variation on the Euclidean ball

`adaptive_shallow_relu_path_oracle` checks the no-bias shallow
path-variation corollary with the original independent row variances
`τ²/d` and readout variances `τ²/N²`. The normalized Gaussian
coordinates preserve the score under the map to the original prior.
`ball_path_teacher_normalized` preserves the original teacher's path
variation and width. Balanced padding realizes that same predictor at
every eligible width.

The selected root is common to all comparators and observable from the
sample and prior. For each comparator there is one population event
across the eligible widths and scales, with bounds for the ordinary raw
posterior mean and posterior-average risk. The proof uses the
isotropic Gaussian energy moment bound for perturbations and a
quadratic-in-dimension prior risk bound inside the logarithmic
statistical shell count. `ball_path_budget_factor` displays the
`P + √d + 1` dependence. `ball_path_oracle_excess_bound` gives the
sufficient sample inequality with explicit logarithmic factors.

## Bounded variation of the activation derivative

`bv_profile_in_closed_hinge_hull` proves the scale-independent
normalized profile lemma on every finite evaluation set. It uses the
paper's coefficient budget `max 1 (K + V₁)`. The proof uses centered
piecewise-linear interpolants. Chord slopes are averages of the
derivative over successive intervals, so their total variation is
bounded by averaging the variation inequality on translated grids.

`sample_hinge_hull_rademacher_sum` proves the centered-hinge capacity
recurrence. `adaptive_bv_score_amplitude` and
`adaptive_bv_class_rademacher` give the exact envelope and capacity
coefficients from the bounded-variation section, including the
exponential depth dependence and the dimension logarithm.
`adaptive_bv_network_main` uses those coefficients in the full-energy
Gaussian calibration and gives the simultaneous population infimum
for both risks. It uses the same verified teacher neighborhoods as the
Lipschitz branch above.

## Selective ReLU comparison at every prior scale

`all_scale_relu_sparse_balanced` proves that exact layer balancing
preserves the padded teacher's zero coordinates. Its active sets have
the comparison width in each layer. The selective comparison narrows
the Gaussian variances entering those rows and the readout.
`all_scale_relu_teacher_freeEnergy_comparison` proves the paper's
sharper comparison cost at every eligible width and scale.

`all_scale_relu_population_selective` uses this cost in the all-scale
oracle on the common statistical event, including both posterior risk
conventions and the risk infimum over integer caps.
`all_scale_relu_selective_cost_order` bounds the covariance charge by
the balanced teacher energy times the explicit logarithmic factor.
`all_scale_relu_selective_growth_exponents` verifies the strict
growing-cap exponents at positive comparison risk.

## Calibration at small sample counts

`all_scale_network_total_certificate` selects the free-energy root when
the manuscript's admissibility test holds and the constant temperature
`ω * R₀` otherwise. The latter certificate is `exp(1/2) * R₀` and
holds deterministically for the raw mean and expected Gibbs risk.
`all_scale_gaussian_fallback_oracle` proves that the population oracle's
additive resource term covers this certificate, with a constant
depending only on dimension, depth, and the activation envelope.
[Fallback proofs](../NeuralGeneralization/AgnosticAllScaleFallback.lean)

`affine_activation_compiler` implements ordinary internal and readout
biases using one additional constant neuron per layer. Its output
equals the biased teacher on every real input. The coefficient factor
depends only on one nonzero value of the activation and its argument.
[Bias compiler](../NeuralGeneralization/AgnosticAffineActivationCompiler.lean)

## Statement notes (30 November 2026)

A [statement audit](agnostic-statement-audit-2026-11-30.md) found the following faithful to the manuscript:
- the canonical tanh and ReLU cases of `thm:network-main`;
- the all-scale oracle `ag-thm:main`;
- the Lipschitz oracle.

It also found:

- **Sub-Gaussian labels.** `adaptive_raw_subgaussian_transfer` formalizes the abstract transfer of `thm:subgaussian-adaptive-transfer`. Its bounded-label oracle for the normalized network is a premise that no Lean theorem discharges, and no declaration applies the transfer. The manuscript's sub-Gaussian extension of the network oracles is therefore not Lean-checked.
- **Variance and temperature hyperpriors.** `repeated_physical_variance_hyperprior_mean_zero` and the two `repeated_normalized_temperature_*` theorems prove the limits for the scalar mixture ratios of Propositions C.2 and C.3. The reduction from the network posterior to these ratios is not formalized. That reduction integrates out the readout and applies Fubini over the hidden weights and the hyperprior.
- **Small-sample fallback.** `all_scale_gaussian_population_main` assumes admissibility, and the fallback is proved separately in `AgnosticAllScaleFallback.lean`. Combining the two into the manuscript's single learner is immediate, but no theorem states it.
- **Root uniqueness.** The deep, ReLU and Lipschitz endpoints state only that the selected likelihood parameter is a positive root of the calibration equation. Uniqueness is proved separately (`AgnosticAdaptiveSelection.lean`), so the selector is the manuscript's.
- **The paper's own verification paragraph.** The paragraph in `source/paper.tex` predates the tanh formalization and understates the coverage.
