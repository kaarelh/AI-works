# Agnostic regression proof coverage, 25 November 2026

This record extends the [initial four-paper correspondence](agnostic-components-2026-11-24.md).
The branch has 98 checked declarations, including 46 additions in this round.
The four manuscripts retain their original statements.

| Manuscript portion | Checked in this round | Scope |
| --- | --- | --- |
| Adaptive calibration, Gibbs variational and entropy steps | [AgnosticEntropy.lean](../NeuralGeneralization/AgnosticEntropy.lean) | Mathlib's KL divergence, the normalized posterior on the entire parameter space, attainment of the empirical free energy, and the exponential-moment energy inequality. The comparison law must have finite KL and finite empirical risk. |
| Adaptive calibration, relative deviation for a finite prediction class | [AgnosticRelativeConcentration.lean](../NeuralGeneralization/AgnosticRelativeConcentration.lean) | A measurable IID event with probability at least one minus the prescribed failure probability. The bound uses the paper's constants 3 and 4 and empirical risk. The proof derives the bounded nonnegative loss lower tail and applies a finite union bound. |
| Adaptive calibration, common uniform function cover | [AgnosticFiniteCover.lean](../NeuralGeneralization/AgnosticFiniteCover.lean) | An explicit finite cube grid with measurable centers and exact code count. The theorem covers all functions with the specified cube amplitude and Lipschitz bounds, with approximation error `2*A/q + a`. The statistical choice of shells and the architecture-specific bounds are separate obligations. |
| Sharp ReLU, exact width-independent amplitude and layer balancing | [AgnosticDeepReluEnergy.lean](../NeuralGeneralization/AgnosticDeepReluEnergy.lean) | The manuscript's amplitude constant and exponent hold for the actual continuous-input architecture. Positive-energy layers can be balanced exactly while preserving the output at every real input. The full comparator and Rademacher estimates remain separate. |
| Sharp ReLU, fixed-width strong-prior passage | [AgnosticColdLimit.lean](../NeuralGeneralization/AgnosticColdLimit.lean), [AgnosticGaussianCold.lean](../NeuralGeneralization/AgnosticGaussianCold.lean), [AgnosticStrongRelu.lean](../NeuralGeneralization/AgnosticStrongRelu.lean) | The actual finite Gaussian posterior concentrates in weighted risk at the global minimizers. If every minimizer satisfies the stated risk bound, every strictly larger bound holds eventually as the scale tends to zero. The proof constructs the minimizer, proves compactness of objective sublevels, and checks continuity and integrability of raw risk. The statistical bound on minimizers is still required. |
| Sharp ReLU and Gaussian width-only, exact Gaussian energy law | [AgnosticGaussianEnergy.lean](../NeuralGeneralization/AgnosticGaussianEnergy.lean) | Quadratic exponential moments, Gaussian power bounds, variance changes by exponential tilting, and the exact quarter-energy log moment for the actual weighted parameter Gaussian. The Gaussian comparator construction and the empirical multiplier bounds remain separate. |
| Raw width-only, variational inequality used by the statistical interfaces | [AgnosticEntropy.lean](../NeuralGeneralization/AgnosticEntropy.lean) | Applies to the untruncated likelihood whenever the stated integrability conditions hold. The hierarchical prior, its prior-neighborhood estimates, the digital compiler, and the full statistical interfaces still require proofs. |

The main theorem proofs remain incomplete. The all-scale adaptive oracle still
needs the neural cylinder bounds and the common-event assembly. The sharp ReLU
oracle still needs the smooth-loss uniform generalization step and its matching
neural capacity estimates. The sharp ReLU lower bound still needs the
construction and uniform empirical separation. The two width oracles still
need their network-specific comparison and statistical constructions.

The proof audit imports and checks all new modules in Lean 4.32.0. The only
reported axioms are `propext`, `Classical.choice`, and `Quot.sound`. From
the Lean project, the reproduction entry points are:

```sh
lake build
lake env lean CheckAgnosticComponents.lean
```
