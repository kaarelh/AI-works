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
