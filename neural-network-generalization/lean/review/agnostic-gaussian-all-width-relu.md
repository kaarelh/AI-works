# All-width Gaussian ReLU oracle

| Manuscript step | Lean formalization |
| --- | --- |
| Balanced finite Gaussian comparison (GA1) | `shallow_relu_exact_path_balance` realizes the comparison at every eligible width, with the first-layer and readout energies each equal to its path mass. `shallow_gaussian_relu_balanced_comparison` uses the actual native Gaussian law and likelihood and verifies the entropy and empirical perturbation terms. |
| Joint empirical-loss and energy cutoff (GA2) | `shallow_gaussian_relu_joint_energy_tail` in [AgnosticGaussianJointEnergyTail.lean](../NeuralGeneralization/AgnosticGaussianJointEnergyTail.lean) gives the posterior integral of `1 + Q²` beyond the joint cutoff at every positive width. The estimate is `(n+1)⁻⁴⁰`. The theorem `gaussianJointEnergyCutoff_le` bounds the required cutoff by the manuscript's stated form with constant 1000. |
| Finite-variance multiplier (GA4) | `shallow_relu_finite_variance_multiplier` checks one event for every finite shallow comparison with the common multiplier `Y`. It uses squared Rademacher symmetrization in the continuous-function norm and signed coordinate contraction, giving `4 √(M₂/(n δ))` at failure probability `δ`. |
| Relative second moment (GA5) | `shallow_relu_relative_square_event` uses the shift of each label to zero in the statistical proof and the balanced normalization to energy two. The same input event works for every width and path mass. `gaussian_width_scales` recovers the stated fourth log power in the schedule. |
| Local and integrated centered comparison (GA6–GA7) | `all_width_relu_local` and `all_width_relu_integrate` in [AgnosticGaussianOracle.lean](../NeuralGeneralization/AgnosticGaussianOracle.lean) combine the squared-output and multiplier deviations with the empirical and tail comparisons. |
| Main finite-variance theorem (GA3) | `shallow_gaussian_relu_finite_variance_oracle` in [AgnosticGaussianAllWidthRelu.lean](../NeuralGeneralization/AgnosticGaussianAllWidthRelu.lean) verifies `thm:all-width-relu` on a measurable event of probability at least `1-δ`, simultaneously for every positive width that can hold the comparison and every `0 < ν ≤ 1`. The posterior uses the native prior and exactly `2 λ ν / N` as its empirical-risk temperature. The theorem compares the ordinary raw mean and the posterior-averaged risk to the fixed teacher with leading risk coefficient one. |

The continuation to the growing-comparison and marginal sub-Gaussian schedules is separate from the finite-variance theorem.

## Finite-variance midpoint theorem at width at least the sample size

`shallow_relu_sparse_midpoint` realizes the midpoint of the two
training vectors with at most `n` active atoms and mass at most
`(P_f+P_g)/2`. The finite linear-dependence argument deletes
positive coefficients one at a time without changing the vector or
increasing mass.

`shallow_gaussian_relu_empirical_midpoint` proves (GM5). The proof
applies the Gibbs variational inequality to a Gaussian law around
each balanced midpoint, then integrates the resulting numerical
inequality. It uses the prior quadratic exponential moment at
`7/(16 σ²)` to absorb the extra logarithmic cost of selecting the
perturbation radius from the draw's path mass. The arithmetic gives
the empirical squared-disagreement and path terms with their stated
coefficients. This proof of (GM5) requires no jointly measurable
choice of compression.

`shallow_gaussian_relu_wide_finite_variance_teacher` checks (GF2) for
arbitrary finite shallow ReLU teachers, including teachers wider
than the learner. Its schedule is exactly
`c₁*(sqrt(L*b)+(d+2)*b)` with the specified fourth-power logarithm.
The learner uses the original data and native Gaussian prior.
The one confidence event covers every `N ≥ n` and `0 < ν ≤ 1`.
The proof transfers the squared-norm event to the midpoint
disagreement and applies the finite-variance multiplier event to the
deterministic teacher residual.

## Bounded labels at the deterministic sharp scale

`shallow_gaussian_relu_wide_bounded_teacher` proves (GS5), with
the likelihood schedule (GS1) and arbitrary finite shallow ReLU
comparators. The logarithm in the displayed complexity penalty uses
`(n+1)(d+2)` in place of `(n+1)(d+1)`; these differ by a bounded
factor.

The proof of (GS2) uses an exponential ghost-sample comparison
and coordinatewise bounded differences in the randomized signs,
with the conditional sum of squared multipliers as the variance
proxy. Integrating that proxy using the label bound gives the
dimension-independent terms `sqrt(R(g)*t/n)` and
`(2*P_g+1)*t/n`. No dimension-dependent threshold net or
unproved empirical-process inequality enters this step.
