# Gaussian feature compression

| Manuscript step | Lean formalization |
| --- | --- |
| Orthogonal capture of the preceding feature operator | `feature_operator_rank_projection` in [AgnosticGaussianFeatureProjection.lean](../NeuralGeneralization/AgnosticGaussianFeatureProjection.lean) bounds the dimension by the Hilbert–Schmidt energy divided by the squared operator cutoff. It uses a maximal orthonormal family of directions above the cutoff. |
| Conditional residual operator and diagonal limits | `gaussian_residual_operator_diagonal_event` in [AgnosticGaussianResidualTail.lean](../NeuralGeneralization/AgnosticGaussianResidualTail.lean) proves both bounds from the covariance and pointwise variance caps for arbitrary fixed latent shifts. The same measurable event covers every residual coefficient vector. The proof uses exact variance addition and a quarter-net, with concentration obtained from the proved Gaussian transport inequality. |
| Variance-dependent smooth features | `gaussian_tanh_mean_lipschitz`, `gaussian_tanh_square_lipschitz`, and `gaussian_tanh_smoothed_ranges` in [AgnosticGaussianSmoothedFeature.lean](../NeuralGeneralization/AgnosticGaussianSmoothedFeature.lean) give the Lipschitz and range estimates for the Gaussian-smoothed mean and square down to variance zero. |

The native inter-layer decomposition and the deterministic program-family entropy bound still need proofs.
