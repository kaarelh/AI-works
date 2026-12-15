# Lean proof of the conditional NNbayes theorem

The paper's central theorem has a closed Lean proof in [ClosedConditionalImpossibility.lean](ClosedConditionalImpossibility.lean):

```lean
theorem conditionalImpossibility : ConditionalImpossibility
```

The exact type, defined in [NNBayesStatement.lean](NNBayesStatement.lean), is

```lean
PPoly ≠ TC1 → ∀ T : CanonicalSchedule, ¬ UniversalPolynomialGuarantee T
```

There is **no additional analytic premise**. `analyticPosteriorCeiling` proves the actual Gaussian posterior ceiling that the finite reduction uses. The main theorem and its counterexample formulation report only Lean's standard axioms `propext`, `Classical.choice`, and `Quot.sound`. The complexity-class separation is an explicit hypothesis of the mathematical implication, not an added Lean axiom.

[IndependentLiteralMainAudit.lean](IndependentLiteralMainAudit.lean) expands the conclusion directly into the finite-width Gaussian posterior: every proposed polynomial has an eligible teacher, width, input law and sample count for which confidence-error mass exceeds `1/16` with sample probability greater than `1/2`. It also proves that the conditioning denominator is strictly positive for every sample.

## Statement and scope

The network is the original fully connected tanh network with independent Gaussian weights, global absolute output margin strictly greater than `1/2`, and exact noiseless training labels. Training and testing share an arbitrary input law; samples are IID, so repeated inputs are allowed. A prediction fails the confidence criterion when correct-label posterior probability is at most `2/3`.

Each prescribed scale schedule has `0 < t(d,L,N) ≤ 1`, fixed before the input law and sample. Its first, hidden, and readout variances are `t²/d`, `t²/N`, and `t²/N²`. This includes each fixed `gamma ≥ 1` at finite width. The exact zero-temperature posterior obtained by taking the scale to zero at fixed width is a different limiting object and is not asserted by this theorem.

The denied guarantee has one polynomial jointly in input dimension, bounded-weight teacher width and depth, valid at every learner width at least teacher width and every common input law. This is not an exponential-depth lower bound or a hardness theorem for the uniform input law.

The `fixed_hard_family` theorem in [FixedHardFamily.lean](FixedHardFamily.lean) proves the fixed-hard-family corollary for all sample lengths, including zero, up to the budget, with one law common to all eligible widths and scales. The empty-sample case follows from the exact Gaussian output-sign symmetry proved in the main Lean library.

The auxiliary ceiling for every `0 < beta < 1` is proved by `posterior_circuit_ceiling_all_beta` in [ArbitraryPosteriorCeiling.lean](ArbitraryPosteriorCeiling.lean), with the logarithmic beta width slack and all sample lengths from zero up to the budget. It uses actual Gaussian mass and circuit-construction estimates.

## Proof map

| Step | Checked source |
|---|---|
| Actual neural model, prior variances, IID probabilities, positive denominators, and exact quantifiers | [NNBayesStatement](NNBayesStatement.lean) |
| Concrete NAND/threshold circuits and nonuniform complexity classes | [Circuits](Circuits.lean), [CircuitFamilies](CircuitFamilies.lean), [ThresholdToBoolean](ThresholdToBoolean.lean) |
| Bounded-weight NAND-to-tanh teacher compiler | [TeacherCompilation](TeacherCompilation.lean), [TeacherFamilies](TeacherFamilies.lean) |
| Actual memorizer lower bound for the conditioning event | [UniformMemorizerDenominatorClosed](analytic/UniformMemorizerDenominatorClosed.lean) |
| Actual finite-event entropy extraction and normalized path repair | [UniformMarginPathWidth](analytic/UniformMarginPathWidth.lean), [FullPosteriorCeilingBridge](analytic/FullPosteriorCeilingBridge.lean) |
| Small-action path to an actual small parallel circuit, uniformly for `0<t≤1` | [PhysicalSmallActionCapacity](analytic/PhysicalSmallActionCapacity.lean) |
| Far-strong path to an actual small parallel circuit | [ActualFarStrongCapacity](analytic/ActualFarStrongCapacity.lean) |
| Long nearcritical path to an actual small parallel circuit | [ActualLongNearcriticalCapacity](analytic/ActualLongNearcriticalCapacity.lean) |
| Exhaustive scale split and actual posterior circuit mass | [UniformCapacityAssembly](analytic/UniformCapacityAssembly.lean), [StructuralPosteriorAssembly](analytic/StructuralPosteriorAssembly.lean) |
| Weak voter extraction, finite boosting, and majority circuits | [FiniteReductionPosterior](FiniteReductionPosterior.lean), [FiniteReductionBoosting](FiniteReductionBoosting.lean), [FiniteReductionCircuits](FiniteReductionCircuits.lean), [PosteriorBridge](PosteriorBridge.lean) |
| Polynomial families, depth padding, and complexity-class contrapositive | [FamilyResources](FamilyResources.lean), [FamilyCollapse](FamilyCollapse.lean) |
| Fixed hard family, including zero samples | [FixedHardFamily](FixedHardFamily.lean) |
| Every-beta posterior ceiling | [ArbitraryCeilingBridge](ArbitraryCeilingBridge.lean), [ArbitraryPosteriorCeiling](ArbitraryPosteriorCeiling.lean) |
| Closed main theorem and literal statement audit | [ClosedConditionalImpossibility](ClosedConditionalImpossibility.lean), [IndependentLiteralMainAudit](IndependentLiteralMainAudit.lean) |

The original publication contains 585 local modules: the 583-module closed theorem dependency chain, an independent expanded-statement audit, and the earlier circuit sanity checks. They use the collection's concrete neural-model library and pinned mathlib. The [dependency audit](DEPENDENCY-AUDIT.md) explains how the analytic constructions connect to the original posterior; the [verification record](../verification/README.md) identifies the checked source snapshots and reproducible build.

The 30–31 October extension has 588 local modules, including the fixed hard family and the two arbitrary-beta modules. Its fresh source-build and axiom checks are recorded in [its verification record](../../../lean/review/verification/coverage-gaps-2026-10-31/record.json).

The December check built all 591 local modules. [RecheckOtherTeacher](RecheckOtherTeacher.lean) gives the integer bound 192 and arbitrary padding. [RecheckOtherSuccess](RecheckOtherSuccess.lean) proves the weak-voter lemma and the implication from posterior success to a small threshold circuit for an arbitrary target. [RecheckOtherPower](RecheckOtherPower.lean) specializes to every fixed power exponent at least one and gives the positive formulation of class collapse.

## Reproduction

Use the collection's pinned Lean 4.32.0 and mathlib dependencies in [the main Lean project](../../../lean/). After installing that project's dependencies, run:

```sh
./build.sh
```

The script builds imported collection modules through Lake, clears its generated local output directory, and compiles all local sources in dependency order. It does not inherit a scratch `LEAN_PATH`. Generated objects remain under `.build/release/`. A matching pinned project and Lake executable may be supplied:

```sh
./build.sh /absolute/path/to/matching-lean-project /absolute/path/to/lake
```
