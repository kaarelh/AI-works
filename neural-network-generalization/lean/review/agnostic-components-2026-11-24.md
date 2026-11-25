# Agnostic regression proof components, 24 November 2026

The reference snapshot is `fe57ddb58d8a011f560821f09ea8ec32b1937732`.
This is a partial formalization of the four papers below. The table distinguishes
a checked manuscript lemma from a checked step of a larger proof. Source and PDF
statements are unchanged.

| Manuscript | Paper statement or proof step | Lean coverage |
| --- | --- | --- |
| [Agnostic adaptive calibration](../../works-in-progress/agnostic-adaptive-calibration/source/paper.tex) | Positive root of `eq:root-calibration` and `ag-eq:root`, including noninteger exponents | [Calibration](../NeuralGeneralization/AgnosticCalibration.lean) checks strict monotonicity, existence, uniqueness, sample measurability given measurability at each fixed temperature, and the comparison bound after taking powers. [Gibbs](../NeuralGeneralization/AgnosticGibbs.lean) proves that the Laplace free energy satisfies the hypotheses for existence and uniqueness with an integrable nonnegative empirical loss. |
| Same | `lem:joint-tail`, `ag-lem:teacher-comparison`, `ag-thm:certificate`, shallow optimization after `eq:shallow-certificate` | [GibbsTail](../NeuralGeneralization/AgnosticGibbsTail.lean) checks the weighted tail before inserting the Gaussian moment and the free-energy bound given a prior neighborhood. [Certificates](../NeuralGeneralization/AgnosticCertificates.lean) checks posterior integration given the local and tail estimates and the entropy and variational identities. It also checks the literal factors 4 and 20 for the shallow comparison cost and the arithmetic converting Bernstein's population-dependent bound to one using empirical risk. |
| [Sharp agnostic ReLU](../../works-in-progress/agnostic-relu-sharp/source/paper.tex) | `lem:sector`, `lem:separator`, and last step of `thm:relu-mixture-failure` | [ReluMixtures](../NeuralGeneralization/AgnosticReluMixtures.lean) checks sector preservation under probability mixtures and clipping, the common finite-support separator with a possible empirical-identity defect, and integrability at observed atoms. Predictions at unobserved atoms are arbitrary. [ShallowRelu](../NeuralGeneralization/AgnosticShallowRelu.lean) proves the sector for readout minimizers and checks the final numeric risk bound from `c = 1/160` and `V ≤ 11`. The finite Gaussian sector proof still needs the conditional matrix readout identity. |
| Same | `thm:upper` | [ShallowRelu](../NeuralGeneralization/AgnosticShallowRelu.lean) checks the literal quarter and sixteenth energy payments on nonunit shells. The smooth-loss event, balanced deep comparison, and strong-prior concentration remain separate. |
| [Gaussian raw width oracle](../../works-in-progress/agnostic-gaussian-raw-width-only/source/paper.tex) | (GA1), (GM1), (GA6), (GA7) | [ShallowRelu](../NeuralGeneralization/AgnosticShallowRelu.lean) checks balancing a normalized ReLU atom, the half-energy path inequality, and the empirical square-loss midpoint identity. [GaussianOracle](../NeuralGeneralization/AgnosticGaussianOracle.lean) checks the centered-loss transfer and posterior integration under the stated statistical, comparison, and tail premises, retaining comparator coefficient one. |
| Gaussian raw width and adaptive calibration | Both fixed-physical-variance obstructions | [GaussianShrinkage](../NeuralGeneralization/AgnosticGaussianShrinkage.lean) proves the actual scalar Gaussian posterior mean by completing the square, including zero conditional variance, and the mixture bound over hidden posterior variances. [GaussianOracle](../NeuralGeneralization/AgnosticGaussianOracle.lean) checks the bounded-hidden variance cap `ν/N`. [GaussianReadout](../NeuralGeneralization/AgnosticGaussianReadout.lean) derives the posterior-mean interval and squared-loss lower bound from the actual product of the independent Gaussian readout weights and an arbitrary independent hidden prior. |
| [Raw width oracle](../../works-in-progress/agnostic-raw-width-only/source/paper.tex) | `thm:raw-width-oracle`, clipping cost, supported-comparison reduction, and numerical infimum | [CompilerRisk](../NeuralGeneralization/AgnosticCompilerRisk.lean) checks the clipping penalty and transfer from the compiled raw function's population RMS error to square risk. [WidthReduction](../NeuralGeneralization/AgnosticWidthReduction.lean) defines the raw posterior with summed residuals and proves the coefficient-one infimum bound from the imported supported-comparison inequality and compiler certificates. It also proves the likelihood identity under proof-only joint scaling of labels and outputs. |

Across the four papers, [RawRisk](../NeuralGeneralization/AgnosticRawRisk.lean)
checks Jensen's inequality for the raw posterior mean on the original labels.
It also checks passage to the infimum of individual teacher bounds.

The main network theorems still require the following proofs in Lean:

- Adaptive calibration requires the common statistical event, neural energy
  capacity, Gaussian-neighborhood costs, and their assembly for the simultaneous
  width and coefficient comparisons. This includes the specialized shallow and
  sub-Gaussian conclusions.
- Sharp ReLU requires the sample event, comparator implementation and the
  small-variance limit for the positive result. The negative result requires
  the input-law and teacher constructions, the uniform empirical separation of
  all temperatures and finite Gaussian scales, and the collision probability
  estimate. The separator does not itself establish any empirical gap.
- Gaussian width-only requires the Gaussian neighborhood and midpoint
  compression constructions, uniform empirical norm and multiplier bounds, and
  their assembly into the finite-variance, sub-Gaussian, and coefficient-free
  theorems. The separately stated bounded-activation, one-dimensional, and
  schedule-specific lower bounds remain open in Lean.
- Raw width-only requires the latent Student, Gamma and Dirichlet prior
  construction, the imported statistical interfaces, and the digital compiler
  on Boolean, density-bounded and slab-regular input laws. The finite-variance,
  fixed-temperature, matched-variance and light-tailed-readout extensions also
  remain open in Lean.

From the Lean project with its dependencies installed:

```sh
lake build
lake env lean CheckAgnosticComponents.lean
```

The Lean 4.32.0 audit checks 52 declarations. The only axioms reported are
`propext`, `Classical.choice`, and `Quot.sound`.
