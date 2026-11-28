# Selective Gaussian perturbation of the actual ReLU network

This checkpoint extends the [sparse ReLU comparison record](agnostic-relu-sparse-comparison.md).

| Manuscript portion | Lean formalization |
| --- | --- |
| Gaussian law and fresh layers in `lem:relu-profile-comparison` | [AgnosticGaussianFreshBlock.lean](../NeuralGeneralization/AgnosticGaussianFreshBlock.lean) isolates a fixed block from a standard Gaussian bank and maps the bank to the exact shifted and selectively narrowed prior. [AgnosticGaussianFreshLayer.lean](../NeuralGeneralization/AgnosticGaussianFreshLayer.lean) transports the layerwise moment bound through the split when the earlier state uses only the complement. |
| Output bound in `lem:relu-profile-comparison` | [AgnosticReluNormalizedRows.lean](../NeuralGeneralization/AgnosticReluNormalizedRows.lean) proves the first-layer, internal-layer and readout formulas in energy coordinates. [AgnosticReluProfileMoments.lean](../NeuralGeneralization/AgnosticReluProfileMoments.lean) iterates the squared error, proves the stated RMS inequality, and combines it with the exact entropy bound. Cancelling the conditional cross term also gives a squared error bound linear in the number of layers. |
| `lem:finite-perturbation` | The all-rows specialization in [AgnosticReluProfileMoments.lean](../NeuralGeneralization/AgnosticReluProfileMoments.lean) applies to the product Gaussian with the manuscript's scaled covariance. |
| Low-temperature empirical comparison | [AgnosticReluEmpiricalComparison.lean](../NeuralGeneralization/AgnosticReluEmpiricalComparison.lean) integrates the residual perturbation bound over a finite sample and proves the variational inequality for the actual Gaussian posterior. |

The empirical separation, the high-temperature bound and the occupancy event still need proofs for `thm:relu-mixture-failure`. All four main theorem formalizations are still in progress. The papers were unchanged.
