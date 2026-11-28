# Sparse ReLU memorizer and Gaussian comparison

This checkpoint extends the [Gaussian readout sector record](agnostic-gaussian-readout-sector.md).

| Manuscript portion | Lean formalization |
| --- | --- |
| Sparse gated memorizer, `lem:relu-gated-memorizer` | [AgnosticGatedMemorizer.lean](../NeuralGeneralization/AgnosticGatedMemorizer.lean) constructs the network at every allowed width and depth. It uses a common real rescaling for the first-layer slots and two signed coordinates for deeper propagation. The proof preserves the active supports under layer balancing and obtains the manuscript's stated energy budget. |
| Entropy line of `lem:relu-profile-comparison` | [AgnosticSelectiveGaussian.lean](../NeuralGeneralization/AgnosticSelectiveGaussian.lean) splits the finite Gaussian law into the narrowed coordinates and their complement. It proves the exact entropy identity, counts the narrowed coordinates, and derives the stated width-uniform bound for the comparison in the physical network coordinates. |
| Conditional second moments for the profile comparison | [AgnosticGaussianRowMoments.lean](../NeuralGeneralization/AgnosticGaussianRowMoments.lean) computes the Gaussian row's conditional second moment, including cancellation of the cross term. [AgnosticGaussianLayerMoments.lean](../NeuralGeneralization/AgnosticGaussianLayerMoments.lean) gives the selected-coordinate error bound with a fresh Gaussian matrix and an arbitrary earlier state, using the energy of the supported mean matrix. |

The layer moment bound still needs to be applied through the concrete network to prove the second line of `lem:relu-profile-comparison`. The common sample event, empirical separation and final mixture lower bound remain open. The four papers were unchanged.
