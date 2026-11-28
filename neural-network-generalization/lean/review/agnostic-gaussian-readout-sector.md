# Gaussian readout sector and gated Fourier features

This checkpoint extends the [native raw-temperature record](agnostic-native-raw-temperature.md) with parts of the sharp ReLU mixture lower bound.

| Manuscript portion | Lean formalization |
| --- | --- |
| Gaussian-readout sector, `lem:sector` | [AgnosticGaussianRidge.lean](../NeuralGeneralization/AgnosticGaussianRidge.lean) identifies the actual Gaussian posterior readout mean with a minimizer of squared loss plus the ridge penalty. Reflection about the minimizer proves the identity. The first-order condition gives the sector inequality. [AgnosticGaussianSector.lean](../NeuralGeneralization/AgnosticGaussianSector.lean) integrates over arbitrary measurable hidden features under their reweighted law. [AgnosticNetworkSector.lean](../NeuralGeneralization/AgnosticNetworkSector.lean) covers independent centered Gaussian readout coordinates of any variance and specializes the result to the concrete finite Gaussian network prior. |
| Further mixtures, clipping, and population separator | [AgnosticReluMixtures.lean](../NeuralGeneralization/AgnosticReluMixtures.lean) checks the norm and clipping inequalities, Jensen for mixtures, and the common finite-support population separator. |
| Boolean features in `lem:relu-gated-memorizer` | [AgnosticGatedParity.lean](../NeuralGeneralization/AgnosticGatedParity.lean) checks the alternating hinge values on the Boolean sum grid, gives `(D+1) 2^D` gated feature slots, proves the half-unit preactivation margin and exact vanishing on the signal atoms, and derives the manuscript’s first-layer and Fourier coefficient bounds. |

The concrete sparse network, selective Gaussian perturbation, and common sample event still need proofs for `thm:relu-mixture-failure`. All four main theorem formalizations remain in progress. The papers were unchanged.
