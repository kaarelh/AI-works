# NNBayes paper and Lean statement review

[Selected Lean declarations](lean-endpoints.md) · [Paper statement index](paper-statements.tsv) · [Collection](../README.md)

The collection has **168 catalogued PDFs**. Of these, **22 have Lean developments for their central results**. The remaining 146 include papers with formalized ingredients and papers with only conventional proofs. In particular, an entry in the statement index does not mean Lean verifies the claim.

I found no counterexample to a headline result of the original five papers or the ten in the second batch. I found several meaningful differences between the manuscripts and the exported Lean statements. Several subsidiary statements were false without additional hypotheses. A change in a shared definition had also broken a proof in a separate Lean package. The table highlights differences that affect how a reader can use the results.

| Finding | Consequence and repair |
| --- | --- |
| The Gaussian univariate comparator in Lean lacked the paper's output bias. | At width one the resulting comparison class cannot represent a function with both signs. The risk infimum now ranges over affine readouts at the same hidden width. The proof shifts interval intercepts and rescales the bias along with the readout. |
| The adaptive sub-Gaussian transfer passed clipped labels to the selector. | Clipping changes the rule on exceptional samples. The statement now gives the selector the observed normalized labels. The proof uses their agreement with the clipped labels on the good event. |
| The conditional lower-bound compiler still used the retired permanent-wire definition. | The source now proves availability at the stage consuming the NAND bias. Earlier builds of the separate package predated this change to its imports. |
| The population-merging mass lemma exported only a strict half-margin. | The estimate around the compiled teacher gives a strict unit margin. Both ReLU and GELU versions now expose the stronger statement and retain the half-margin corollaries. |
| The Gaussian regression proof for the exactly matched likelihood bounded a discrepancy by $n^{-4}$ without tracking the teacher amplitude. | This step requires a sample threshold depending on the amplitude. The revised [evidence argument](../works-in-progress/agnostic-raw-width-only/source/matched-variance.tex) retains the squared amplitude in the budget, so the finite inequality holds for every positive sample size. |
| A continuous-depth Lipschitz ceiling omitted $T\ge1$. | With $T=0$ it would require exactly constant outputs at positive variance. The bound now has the condition used in Lean. All applications already satisfy it. |
| An affine teacher with no hidden layers could meet the stated normalized-depth hypothesis. | On two antipodal inputs a width-one clipped ReLU learner has output diameter at most one, so its squared risk against labels $-1,1$ is at least $1/4$. The theorem requires a nonempty hidden stack and counts the constant wires. |
| A sampling lemma in two parity papers allowed arbitrarily large tolerances. | One example suffices to violate the bound in that range. The applications can impose $0<η<1$ by increasing the sampling constant. |
| The ties example in `subcritical-gaussian-conditioning` assigned a winner too early. | Both signs retain mass for $0<\gamma\le1/2$. The speed $N^\gamma$ argument requires $\gamma>0$. The main parity theorem treats nonpositive exponents separately. |
| Four differentiations of Gaussian expectations assumed that a bounded $C^2$ test was sufficient. | The argument needs integrable derivatives. The revised statements assume bounded derivatives, as the actual tanh tests have. |
| Several auxiliary arguments had false steps. | These included a two-sided ReLU perturbation, the order of truncation and tolerance limits in a softplus large-deviation calculation, and near-orthogonality of an entire sign-flip orbit. The detailed reviews give the corrected proofs and their scope. |

## Coverage of the printed statements

The [first five papers](first-five-statements.md) have 73 indexed statements. Of these, 57 have direct Lean counterparts and 15 follow from checked results or an internal proof step. The remaining appendix proposition concerns the polynomial cost of converting a bounded-weight tanh network into a layered NAND circuit. Lean verifies the rational approximation and preservation of the output sign. The intermediate bit lengths and the size and depth of the Boolean implementation remain outside the proof. The main learning theorem already takes a Boolean circuit as its input.

The [second batch](second-batch-statements.md) has 108 comparison rows, including four unnumbered claims. Of these, 66 have direct counterparts, 26 require a further implication, and 15 have partial coverage. I found no matching statement of the general finite-dimensional critical large-deviation lemma. The main continuous-depth obstruction uses a different proof. For the [four approximation papers](agnostic-statements.md), 61 of 127 statements have direct counterparts and 51 require a further implication. There are nine partial results, five differences in scope and one statement for which I found no matching proof. These gaps include the polar decomposition of the independent Laplace prior, components of the deterministic quantization compiler and some dimension-sensitive empirical-process estimates.

The [conditional proof](review-2026-12-15-separate-projects.md) now includes a separate proof for arbitrary Boolean targets in the implication from learning to a small threshold circuit. The [online statements](review-2026-12-15-separate-projects.md#isotropic-online-mistakes) keep the order of the calibration prefix, width choice and scale limit. Their source inventories distinguish the proved results from numerical illustrations.

## What was compared

The starting point was commit `dd2c722d`. The [catalog](../catalog.json) now also includes the existing hardtanh online lower-bound paper. The source index follows local TeX inputs in order, records the source location and a hash of each normalized statement, and uses an ordinal within a paper rather than its printed theorem number.

| Review | Coverage |
| --- | --- |
| [Original five](review-2026-12-15-first-five.md) | Model, margin, conditioning, complexity measure, prediction convention, scale and sample quantifiers |
| [Second batch](review-2026-12-15-second-batch.md) | All ten main results, printed budgets, online protocols, continuous domains and depth obstruction |
| [Conditional and online proofs](review-2026-12-15-separate-projects.md) | The separate conditional package, both isotropic online lower-bound papers and selected partial formalizations |
| [Approximation](review-2026-12-15-approximation.md) | Four main developments and checks across the approximation manuscripts |
| [Parity and finite-width estimates](review-2026-12-15-parity.md) | Thirty conventional reviews, including counterexamples, a replacement proof of the sampling estimate and seven rational certificate checks |
| [Depth and circuit estimates](review-2026-12-15-depth.md) | Circuit simulation, prior comparisons, controls, group programs and quantitative claims in companion notes |
| [Online learning](review-2026-12-15-online.md) | Twenty-one papers on mistakes and converses, with direct energy calculations and accompanying research notes |
| [Other papers and notes](review-2026-12-15-other-papers.md) | Conventional proof checks, partial formalizations, arithmetic replays and counterexamples to auxiliary claims |

For the papers with central Lean proofs, compare the [first five statement by statement](first-five-statements.md), the [second batch](second-batch-statements.md), the [four approximation papers](agnostic-statements.md), the [conditional result](review-2026-12-15-separate-projects.md), and the existing [ReLU](../lean/review/OnlineLowerRelu-full-paper-coverage.md) and [tanh](../lean/review/OnlineLowerTanh-full-paper-coverage.md) tables. The tables distinguish direct statements from implications and related estimates. A main theorem can use a different argument and leave a particular intermediate result without a Lean proof.

The index contains 591 theorem, 868 lemma, 202 proposition and 369 corollary environments, plus two explicitly imported theorems. These 2,032 occurrences include repetitions. The index excludes prose, empirical assertions, unmarked displays and Markdown notes. The two early audit papers and the shallow-width manuscript use no indexed environment. The shallow theorem was compared directly. The review checked selected derivations and calculations outside the formalized results. It was not a line-by-line proof check of every one of the 168 papers.

## Reproducing the checks

From the NNBayes directory run the following commands.

```sh
python verification/statement_inventory.py
python verification/lean_index.py
python verify_collection.py
sha256sum --quiet -c SHA256SUMS
```

The two index scripts detect a changed manuscript statement or a moved declaration. They cannot decide mathematical equivalence. For each comparison the important checks are what the Lean definitions quantify over, which events use one common sample, how widths and limits are ordered, and which parts of the paper rely on further results.

All 168 PDF packages rebuilt in isolation. Default text extraction matched 119 published PDFs. For the other 49, clean XeLaTeX builds reproduced the published character sequences. The [PDF comparison](pdf-comparison-2026-12-15.md) explains why exact text extraction can differ across engines and records the checks on the painted characters. The collection's strict text check reports these differences even when the alternate build has matching glyphs. The verification script now supplies the tanh curvature certificate program in the clean build and excludes first-pass console logs from its final cross-reference check.

## Lean compilation

All three packages below built against the pinned Lean 4.32.0 and Mathlib sources. The [build record](lean-build-2026-12-15.json) gives the revisions, source fingerprints, checks and counts. The [module audit](audit_modules.py) rejects any local axiom and checks the transitive axioms of every local theorem, including private and generated declarations. The allowed set is `propext`, `Classical.choice` and `Quot.sound`. All three audits passed.

| Project | Modules checked | Theorem declarations |
| --- | ---: | ---: |
| [Shared library](../lean/) | 3,170 | 50,191 |
| [Conditional impossibility](../works-in-progress/conditional-nonpolynomial-learning/lean/) | 591 | 6,868 |
| [Boolean depth barriers](../works-in-progress/boolean-depth-barriers/lean/) | 10 | 351 |

The counts are Lean declarations. A single claim in a paper can require hundreds of these. The proof of the conditional result uses the complexity-class separation as a premise. The separation itself remains open.

The [original-five](../lean/NeuralGeneralization/RecheckOriginalAudit.lean), [second-batch](../lean/NeuralGeneralization/RecheckBatchAudit.lean) and [approximation](../lean/NeuralGeneralization/RecheckAgnosticAudit.lean) checks covered 117 selected theorems from this review. The standalone `Audit.lean` and all eleven `Check*.lean` files passed. They include the original five main statements, 1,775 coverage-extension results, and the separate online lower-bound checks. The build emitted linter warnings. These checks certify the Lean statements exactly as defined. The comparison to the manuscripts is a mathematical judgment.

The [November independent research modules](independent-lean-check.md) had a separate replay. Five files compiled unchanged. Twelve temporary copies used narrower Mathlib imports. Their definitions, statements and proofs were byte-identical after the import block. All 120 public theorems matched the published axiom sets, and the module audit covered 222 declarations. This replay leaves the original blanket import untested in those twelve files.

### How to reproduce the Lean checks

Install the [pinned dependencies](../lean/README.md). From the NNBayes directory, run the [check script](check_lean.sh).

```sh
bash verification/check_lean.sh
```

Its optional argument is `shared`, `conditional` or `prefix`. The script builds the unimported auxiliary modules as well as the main library. It builds the two standalone packages separately since some module names overlap. The December run used the same proof sources and package dependencies, scheduled independent files in parallel, and checked the resulting objects separately. The conditional package used an empty local build directory. Each source file was compared to the corresponding repository file before the module audit. See the [earlier verification record](../lean/VERIFICATION.md) for historical checks.
