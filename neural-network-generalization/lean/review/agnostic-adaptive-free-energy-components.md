# Adaptive free-energy components

| Manuscript ingredient | Lean declaration |
| --- | --- |
| Gaussian-block energy law, including its exponential moment and tilted power bound | `adaptive_prior_energy_moments` |
| Population-risk envelope, posterior energy budget, and the raw-risk tail of size `n⁻⁴` | `adaptive_loss_envelope`, `adaptive_posterior_budget`, `adaptive_posterior_risk_tail` |
| A common IID deviation event across learner indices on dyadic energy classes | `adaptive_statistical_event` |
| Deep root and shallow square-root capacity certificates given that event | `adaptive_deep_certificate_from_event`, `adaptive_shallow_certificate_from_event` |
| Unique measurable deep root and measurable smallest minimizer of the shallow certificate | `adaptive_deep_calibration`, `adaptive_shallow_calibration` |
| Empirical comparison remainders | `adaptive_deep_comparison`, `shallow_certificate_comparison` |

The common event uses the checked square-loss concentration
introduced for the sharp ReLU paper. Its explicit capacity term
has a squared logarithm and takes the capacity bound over sample
lengths through twice the training sample size. The learner-specific
comparison guarantees and neural capacity bounds are separate from
these abstract components.
