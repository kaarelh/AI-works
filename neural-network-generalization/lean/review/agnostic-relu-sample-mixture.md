# Sharp ReLU lower bound on the sampled law

The checked declarations prove the sharp agnostic ReLU paper’s
mixture failure theorem in Section 5.
The preceding layerwise, Gaussian, and conditional empirical arguments
are listed in [the conditional separation review](agnostic-relu-conditional-separation.md).

| Paper ingredient | Lean declaration |
| --- | --- |
| Independent nuisance signs and the four literal signal masses | `reluMixtureDataLaw`, `reluMixtureDrawLaw_sample_atoms`, `reluMixtureDrawLaw_sample_data` |
| The bounded tent as conditional mean and the exact Bayes risk | `reluMixtureTarget_realized`, `reluMixtureRisk_eq` |
| Diagonal covariance of the real input marginal and its uniform eigenvalue interval | `reluMixtureDataLaw_inputCovariance`, `reluMixtureInput_variance_bounds` |
| Exact singleton occupancy expectation and finite IID bounded differences | `iid_singletonOccupancy_uniform_lower`, `iid_finite_bounded_differences_lower` |
| Collision covariance, variance and squared-count tail | `iid_ordered_collision_moments`, `iid_occupancy_square_failure` |
| One sample event for the required five count inequalities | `relu_lower_sample_event` |
| Sector and empirical separation of each actual raw or clipped posterior component | `relu_lower_posterior_sample_separation` |
| Common witness with squared norm at most eleven | `reluMixtureWitnessNorm_le_eleven` |
| Excess squared risk at least one over 300000, including arbitrary measurable predictions off observed atoms | `relu_lower_population_from_sample` |
| Uniform risk bound on a measurable event for the actual real-valued IID sample | `relu_finite_mixture_failure_probability` |

The event has probability at least
$1-4\exp(-n/7200)-1/n$. Its exponential terms come from keeping
fixed slack in the singleton, total signal, and two inner signal
counts. The proof of the collision bound counts ordered pairs and
includes the possible diagonal contributions separately.

The declarations `relu_small_temperature_cutoff` and
`relu_large_temperature_cutoff` establish the needed cutoff
inequalities. The proof takes a power cutoff with exponent between
one over the number of affine layers and twice the comparator
growth exponent divided by that number. The low-temperature
memorizer comparison, zero-network energy bound, and deterministic
input-pair bound prove `relu_lower_minimizer_sample_separation`.

The theorem `relu_mixture_failure` uses the manuscript’s width,
coefficient, risk, and sample probability constants. Its common
event covers arbitrary mixtures of raw or clipped finite Gaussian
posterior means and strong-prior global minimizers. The companion
declaration `relu_canonical_scale_allowed` covers the canonical
prior exponents at least one. The two main upper bounds in the same
paper remain separate obligations.

## Update (30 November 2026)

This record predates the current manuscript numbering and the upper-bound proofs.
- The mixture failure theorem is now Theorem 10.2, in Section 10.
- `relu_mixture_failure` states the manuscript's probability bound `1-2exp(-n^(1/3)/2)-2exp(-n/320)-1/n`. `relu_lower_sample_probability_relaxation` derives it from the bound above.
- Both upper bounds now have Lean proofs; see the [main correspondence](agnostic-relu-main-correspondence.md).
