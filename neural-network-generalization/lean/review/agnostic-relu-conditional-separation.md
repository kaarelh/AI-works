# Conditional empirical separation for the sharp ReLU lower bound

This checkpoint extends the [selective perturbation record](agnostic-relu-profile-perturbation.md).

| Manuscript portion | Lean formalization |
| --- | --- |
| Small-temperature empirical separation | [AgnosticReluLowerArithmetic.lean](../NeuralGeneralization/AgnosticReluLowerArithmetic.lean) proves the empirical cell-mean decomposition, the singleton energy bound, and the fitting-error implication. [AgnosticReluConditionalSeparation.lean](../NeuralGeneralization/AgnosticReluConditionalSeparation.lean) constructs the sparse comparator from the sample, applies the actual posterior variational inequality and Jensen, and gives the empirical gap for both raw and clipped raw means. It checks the manuscript's narrowing schedule and its empirical perturbation cost. |
| Large-temperature empirical separation | [AgnosticGaussianPairMoments.lean](../NeuralGeneralization/AgnosticGaussianPairMoments.lean) gives all even paired-input moments for a finite Gaussian network with a one-Lipschitz activation. [AgnosticHighTemperaturePairs.lean](../NeuralGeneralization/AgnosticHighTemperaturePairs.lean) converts a prior moment of order proportional to inverse Gibbs temperature to a width-uniform posterior mean difference bound. This proof uses the distribution of the two evaluated outputs directly. [AgnosticReluConditionalSeparation.lean](../NeuralGeneralization/AgnosticReluConditionalSeparation.lean) uses that bound on the two inner signal atoms. |
| Common deterministic sample conditions | The two halves share one sample and one cutoff in [AgnosticReluConditionalSeparation.lean](../NeuralGeneralization/AgnosticReluConditionalSeparation.lean). The file also checks the Gaussian-readout sector at the manuscript's empirical-mean likelihood scaling. |

The sample law, probability of the occupancy event, asymptotic budget inequalities and final population statement still need proofs for `thm:relu-mixture-failure`. Its extension to mixtures of global minimizers still needs to be connected. The four papers were unchanged.
