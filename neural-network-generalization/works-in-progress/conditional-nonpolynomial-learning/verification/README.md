# Verification record

**The October builds checked the main conditional theorem for the concrete Gaussian model.** The only conjectural premise is nonuniform `PPoly ≠ TC1`. The proof derives the analytic posterior ceiling.

**Source update, 15 December 2026.** The [shared circuit definition](../../../lean/NeuralGeneralization/RobustCircuit.lean) changed on 2 November. It now requires a true bias wire only when a NAND gate uses it. The October version of [TeacherCompilation.lean](../lean/TeacherCompilation.lean) still referenced deleted fields and could no longer be compiled against that definition. The revised proof tracks the actual execution prefix and embeds the same constant-wire teacher with `ofConstantWire`. The main theorem, teacher resources and posterior are unchanged. The historical checks below predate this repair. All 591 local modules rebuilt from source against the shared project. The axiom audit checked 6868 local theorem declarations. The [December comparison](../../../verification/review-2026-12-15-separate-projects.md) covers all ten numbered statements, including the additional integer teacher, posterior success and power-prior results.

[ClosedConditionalImpossibility.lean](../lean/ClosedConditionalImpossibility.lean) contains both entry points.

```lean
theorem conditionalImpossibility : ConditionalImpossibility
theorem conditionalCounterexamples : ConditionalCounterexamples
```

The first states that every prescribed positive scale schedule in `0 < t ≤ 1` fails the universal, distribution-free, all-width polynomial sample guarantee. The second spells out a finite-dimensional, finite-width counterexample to every proposed polynomial. Both use the existing Gaussian prior, global absolute margin, exact noiseless-label conditioning, iid sampling, and strict `>2/3` correct-label criterion. Positive conditioning probability is proved for every target and sample covered by the statement.

## Scope of the October checks

| Statement | Coverage |
|---|---|
| The paper's main conditional impossibility theorem and its displayed finite counterexample formulation | Proved by the two entry points above |
| Actual finite-width posterior circuit ceiling needed in the proof | Proved at exceptional mass `1/6`, with universal integer resource envelopes and scale-independent width threshold |
| The three physical-scale regimes, finite arithmetic and threshold-circuit compilation, teacher compilation, finite boosting, and circuit-family collapse | Proved dependencies of the final entry points |
| The stronger analytic-ceiling proposition stated for every exceptional mass `β ∈ (0,1)` | Proved in `ArbitraryPosteriorCeiling.lean`, including the logarithmic exceptional-mass width slack and every sample length from zero to the budget |
| The fixed-hard-family corollary, with one input law defeating every sample, width, and scale in its stated ranges | Added 30–31 October in `FixedHardFamily.lean` for every sample length from zero up to the budget; the zero-sample case uses exact Gaussian output-sign symmetry |
| An exponential lower bound in teacher depth | Not asserted by the paper or the Lean theorem |
| A separately defined exact zero-scale posterior limit at fixed width | Not covered by the positive-scale schedule statement |

The final theorem's circuit classes are concrete finite NAND and threshold circuits. The statistical objects are the actual finite neural-network prior and posterior; they are not abstract oracle fields chosen to encode the desired conclusion. The former component theorem `conditionalImpossibility_of_posteriorCeiling` remains useful, but its premise is now discharged by `analyticPosteriorCeiling` in the closed entry-point module.

The 30–31 October extensions are checked separately from the historical 585-module publication record below; see [the current coverage record](../../../lean/review/coverage-extension-2026-10-30.txt).

The [literal counterexample](../lean/IndependentLiteralMainAudit.lean) expands the statistical definitions and includes strict positivity of the conditioning denominator. Two intermediate results have narrower standalone statements than the paper. [Teacher compilation](../lean/TeacherCompilation.lean) supplies the depth and width needed for the reduction and a weight bound by the width. Its public endpoint omits integrality, the absolute constant 192, and arbitrary extra copy layers. The [posterior success implication](../lean/AnalyticCeiling.lean) uses a realizing teacher, while the paper states this step for any target. The [general posterior ceiling](../lean/ArbitraryPosteriorCeiling.lean) itself allows arbitrary targets. The main theorem concerns realizable targets, so these scope differences do not change its hypotheses.

## Source correspondence after the repair

Of the [585 local modules in the October manifest](lean-source-manifest.json), 584 retain their recorded source hashes. `TeacherCompilation` contains the repair above. Three further modules supply the arbitrary-mass ceiling and the hard-family extension. Those 588 modules transitively import 409 shared project modules. The December package adds three more local modules. Of those, only `RobustCircuit`, `RobustCircuitCloning` and `RobustCircuitMargin` changed in the 2 November circuit revision. The local proof uses the changed circuit definitions only in `TeacherCompilation`.

The [December PDF build record](pdf-rebuild-2026-12-15.json) covers the updated verification paragraph. Two clean three-pass builds gave identical extracted text and no LaTeX warnings. The mathematical statements are unchanged.

## Historical source and build checks

The [standalone writing revision of 29 October](../../../verification/standalone-writing-2026-10-29.md) gives the paper source and PDF hashes for that revision. It clarifies the abstract, local model definitions, and formalization scope without changing the theorem or any Lean source. The full Lean build record below identifies the earlier manuscript and proof snapshot.

The final theorem axiom reports contain only `propext`, `Classical.choice`, and `Quot.sound`. They contain no analytic-capacity axiom or `sorryAx`.

The [source-only build log](lean-build.log) and [publication/build record](publication-build.json) identify the exact checked sources, dependency snapshot, toolchain, commands, theorem reports, and PDF hashes. The publication build compiles all 585 local modules from source in a cleared output directory. A separate [independent replay](independent-source-replay.log) checked the complete 583-module main-theorem dependency chain from a frozen source snapshot; its [source hashes](independent-source-snapshot.json) identify that snapshot. The two additional publication modules are the expanded statement audit and earlier circuit sanity checks. [Build instructions](../lean/README.md) use the pinned Lean 4.32.0 and matching mathlib dependencies.

All 1,304 shared collection source modules, the root library entry point and dependency pins were compared with the build project and matched. The exact transitive closure contains 585 local modules and 408 shared collection modules; a code-token audit found no proof holes, added axioms or native proof shortcuts. This scan supplements the successful kernel checks.

The mathematical and statement checks include the [original statement audit](lean-statement-audit.md), [finite-reduction review](statement-and-finite-reduction-audit.md), the [closed-statement audit](closed-statement-audit-2026-10-28.md), [analytic assembly audit](analytic-assembly-audit-2026-10-28.md), [revised-paper review](paper-review-2026-10-29.md), and [source-provenance audit](source-provenance-audit-2026-10-29.md). Dated audit records describe their own checked snapshots; an older record that lists the analytic ceiling as outstanding is a historical status report, not the verification status of the current entry point.

The PDF is rebuilt from the published source, with unresolved references and LaTeX errors checked. Exact build results and source hashes belong in the publication record rather than being inferred from the mere presence of a PDF or an `.olean` file.
