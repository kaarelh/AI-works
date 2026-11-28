# Finite ReLU upper-bound components

| Manuscript ingredient | Lean declaration |
| --- | --- |
| Full Gaussian perturbation of a balanced teacher | `finite_relu_perturbation` |
| Relative entropy of the physical Gaussian comparison | `fullNetworkComparison_shrink_kl` |
| Finite-posterior comparison with the literal likelihood temperature and the paper’s comparison cost | `relu_finite_posterior_comparison` |
| Gaussian fresh-layer ReLU symmetry factor | `gaussian_fresh_relu_centered_energy` |
| Prior output mean and second moment | `relu_prior_output_mean_zero`, `relu_prior_output_second_moment` |
| Mean empirical loss under the prior | `relu_prior_empirical_loss_le_one_add_variance` |
| Exact quadratic tilt and weighted power bound in physical coordinates | `smallPrior_quarter_weighted_power` |
| Weighted objective tail under the actual Gaussian ReLU posterior | `relu_finite_objective_tail` |

The objective tail uses the manuscript’s threshold and the factor
$M_L\exp(-1/\lambda)$. The full Gaussian comparison uses the bound
on the total number of coordinates times their common normalized
prior variance.

The calibrated dyadic reduction and both conditional upper theorems
are checked in `relu_finite_oracle_from_shells` and
`relu_strong_oracle_from_shells`. The declarations include the sharp
balanced per-layer teacher budget, the literal canonical prior scales,
and the risk transfer for raw means and both clipping conventions.
The shell event follows from
`iid_uniform_square_loss_deviation_separable` and
`relu_uniform_dyadic_shells` with a squared logarithm in the
capacity term. The full theorem declarations are
`relu_sharp_finite_upper` and `relu_sharp_strong_upper`. See
[the lower-bound review](agnostic-relu-sample-mixture.md) for the
completed mixture failure theorem.
