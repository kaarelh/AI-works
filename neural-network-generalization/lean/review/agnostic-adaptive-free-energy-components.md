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

The deterministic cover and local statistical event, the all-scale
teacher comparison, and the final all-scale population oracle still
require formalization.
