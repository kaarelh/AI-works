# Gaussian comparison and ReLU capacity

This checkpoint adds ten audited declarations to the [previous coverage record](agnostic-components-2026-11-25.md), for a total of 108. The kernel audit reports only `propext`, `Classical.choice`, and `Quot.sound`.

| Manuscript result | Lean formalization |
| --- | --- |
| Sharp ReLU, Lemma `teacher` | [AgnosticReluTeacher.lean](../NeuralGeneralization/AgnosticReluTeacher.lean) proves the stated energy and amplitude bounds. The comparator is zero padded and balanced at any larger width. Its output is preserved on all real inputs, including the case of zero layer energy. |
| Sharp ReLU, Lemma `capacity` | [AgnosticReluCapacity.lean](../NeuralGeneralization/AgnosticReluCapacity.lean) bounds the empirical Rademacher mean with the absolute supremum over the union of positive learner widths. The constant and energy exponent are those in the paper. The pointwise amplitude estimate remains in [AgnosticDeepReluEnergy.lean](../NeuralGeneralization/AgnosticDeepReluEnergy.lean). |
| Sharp ReLU, Lemma `tent` | [AgnosticReluTent.lean](../NeuralGeneralization/AgnosticReluTent.lean) implements the four-group tent in the actual architecture at the stated width, coefficient cap, and depth. The output realizes the named interpolation values and has absolute value at most one on the whole real line. |
| Gaussian comparison in the finite ReLU and adaptive oracle arguments | [AgnosticGaussianComparator.lean](../NeuralGeneralization/AgnosticGaussianComparator.lean) proves finite KL, its exact value for independent shifted coordinates, and the entropy bound when the prior standard deviation is multiplied by a factor in `(0,1]`. This uses the weighted model in whitened coordinates. The risk of the perturbed network still requires a separate bound. |
| Fixed-comparator upper deviation in the ReLU and adaptive oracles | [AgnosticComparatorConcentration.lean](../NeuralGeneralization/AgnosticComparatorConcentration.lean) proves the IID bounded-loss upper tail with the same square-root term and a linear term of `b*t/(3*n)`. The papers use `2*b*t/(3*n)`. |

The end-to-end main theorems remain open. In particular, the sharp ReLU upper bounds still need the smooth-loss uniform deviation estimate and assembly, and the mixture lower bound still needs its memorizer, readout-sector and empirical separation arguments. The adaptive and width-only oracles still need their prior-specific comparisons and common statistical events.

The Lean 4.32.0 project import and `CheckAgnosticComponents.lean` were checked with warnings treated as errors.
