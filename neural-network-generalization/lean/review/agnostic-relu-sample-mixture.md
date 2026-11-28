# Sharp ReLU lower bound on the sampled law

The checked declarations cover the IID sample and the finite-scale
population separation in Section 5 of the sharp agnostic ReLU paper.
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

The finite-scale theorem takes explicit small- and large-temperature
cutoff inequalities. The passage from the strict comparator-growth
exponent to these inequalities and the strong-prior global-minimizer
components remain to be checked. No manuscript source has changed.
