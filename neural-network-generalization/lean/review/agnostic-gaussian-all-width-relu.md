# All-width Gaussian ReLU oracle

| Manuscript step | Lean formalization |
| --- | --- |
| Joint empirical-loss and energy cutoff (GA2) | `shallow_gaussian_relu_joint_energy_tail` in [AgnosticGaussianJointEnergyTail.lean](../NeuralGeneralization/AgnosticGaussianJointEnergyTail.lean) gives the posterior integral of `1 + Q²` beyond the joint cutoff at every positive width. The estimate is `(n+1)⁻⁴⁰`. The theorem `gaussianJointEnergyCutoff_le` bounds the required cutoff by the manuscript's stated form with constant 1000. |
| Local and integrated centered comparison (GA6–GA7) | `all_width_relu_local` and `all_width_relu_integrate` in [AgnosticGaussianOracle.lean](../NeuralGeneralization/AgnosticGaussianOracle.lean) combine the squared-output and multiplier deviations with the empirical and tail comparisons. |
