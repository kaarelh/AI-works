# Collection verification

This directory records how the NNBayes manuscripts, PDFs, catalog, and packaged computations were checked. It links source rebuilds, mathematical reviews, attribution corrections, and Lean verification so that each claim can be traced to the evidence that supports it.

Use the [catalog](../catalog.json) for the current manuscript inventory and the [Lean overview](../lean/README.md) for current formal coverage. The dated records below describe their own publication snapshots: their file counts, hashes, and then-open proof gaps are historical. Mathematical review, matching PDF rebuilds, computational replay, and Lean proofs answer different questions; one does not extend the scope of another.

See the [statement review](correspondence-2026-12-15.md) for the current corrections. To check the [source index](paper-statements.tsv), run `python verification/statement_inventory.py` from the collection root. The index locates statements in the source and detects changes. It does not determine whether any statement has a Lean proof.

For the three main Lean packages, [the check script](check_lean.sh) builds the project modules, checks the transitive axiom set of every local theorem and runs the standalone statement checks. From this directory’s parent run `bash verification/check_lean.sh`, optionally with `shared`, `conditional` or `prefix`. See the [separate November replay](independent-lean-check.md) for the independent research components.

The [initialization and internal-margin review](initialization-depth.md) covers the three later NNBayes papers and three gradient-descent papers. The dated audits describe the manuscripts available at the time of each audit.

## Run the collection checks

From the collection root, check the catalog, PDF checksums, and local Markdown links:

```sh
python verify_collection.py
```

To rebuild every paper in an isolated temporary directory as well:

```sh
python verify_collection.py --rebuild --jobs 4
```

The rebuild check uses the engines selected by the package scripts. Install `pdflatex` and Tectonic, along with Poppler for `pdftotext`. To use an already populated Tectonic cache offline, set `TECTONIC_OFFLINE=1`. The rebuild check leaves the published PDFs in place. To check the separate published-file checksum inventory, run:

```sh
sha256sum -c SHA256SUMS
```

The checksum inventory excludes itself and ignored build output. A historical build record identifies the files checked at its date; it does not by itself establish that a later revision has the same hashes.

## Find the relevant evidence

| Evidence | What it records |
| --- | --- |
| [Lean overview](../lean/README.md) and [verification procedure](../lean/VERIFICATION.md) | Exact formal statements, model and quantifier conventions, compiler/axiom checks, and reproduction instructions |
| [Completed sixteen-paper coverage review](../lean/review/coverage-completion-2026-11-15.txt) | Current disposition of the main statements and important mathematical gaps in that audit, including the literal improved-support learning budget |
| [3 December mathematical error audit](collection-error-audit-2026-12-03.md) | Collection-wide dependency scan, repairs to nine approximation manuscripts, and fresh Lean checks for selected theorems. |
| [README review, 17 November](readme-review-2026-11-17.md) | Editorial review of all 197 folder READMEs, with per-file scope and validation records |
| [19 October mathematical review](review-2026-10-19.md) | Collection-wide review of the Lean statements and unformalized mathematics at that date |
| [29 October standalone review](standalone-writing-2026-10-29.md) and [remaining-paper review](remaining-papers-2026-10-29.md) | Manuscript revisions, review limits, source identities, and isolated PDF rebuilds |
| [SLT comparison review](slt-bounds-comparison-2026-10-19.md) | Primary-source comparisons, targeted checks of Claude's reports, and finite-sample counterexamples; also links the [standard fan-in theorem review](../works-in-progress/slt-finite-sample/verification/README.md) |
| [Author-order record](author-order-2026-11-06.md) and [folder policy](../AGENTS.md) | Attribution checks and the alphabetical author-order convention |
| Each paper's `verification/` folder | Detailed mathematical reviews, local rebuilds, and computational evidence for that paper |

The mathematical reviews identified as AI-agent reviews are not human peer review. Computational certificate and model-replay records state which archived inputs were rerun. The Lean records separately identify the statements certified by the kernel.

## Publication history

The entries below are ordered by publication date. Earlier records remain available even when later checks supersede their hashes or coverage descriptions.

### Publication checks, 16 October 2026

- All 30 papers rebuilt successfully from the copied source dependencies using two LaTeX passes. No unresolved references or LaTeX warnings were reported.
- Extracted PDF text matched the copied canonical PDF for 29 papers. The earlier positive-subcritical standalone draft had unresolved references in its old one-pass PDF. Its unchanged source was rebuilt to resolve those references; a fresh isolated rebuild now matches the published PDF text. No mathematical source edits were made.
- The four main-result descriptions and the complete 30-paper catalog received separate scope reviews against the manuscripts.
- Both computational certificate ZIPs passed archive-integrity checks. Their original scripts and exact data are preserved; the long certificate enumerations were not rerun for this packaging task.
- Local Markdown links, PDF checksums, and the final Git diff were checked before publication.

[Detailed build results](build-results.json) · [Excluded duplicates and external references](excluded-duplicates-and-references.json)

To verify all published file checksums, run `sha256sum -c SHA256SUMS` from the collection root. The checksum file excludes itself and ignored build output.

### Publication checks, 18 October 2026

- This publication snapshot contains **37 papers and notes: five main results, 25 side results, and seven works in progress**. The recent unrestricted-depth research remains a work in progress.
- All 37 papers rebuilt in isolated temporary directories. Extracted PDF text matched the published PDFs, with no unresolved references or LaTeX warnings. [Full build results](depth-publication-all-builds.json) and the [seven-paper addition check](depth-publication-builds.json) record these checks. The robustness paper was subsequently rebuilt after one editorial sentence updated its Lean verification status; a separate isolated rebuild of that revised source again matched the published text. Its [revision record](robust-publication-revision-build.json) preserves the original build evidence and revised source hashes; mathematical content was unchanged.
- The empirical package preserves 473 original files byte for byte. Of these, 470 also match the original full archive manifest; the other three are packaging records generated after the archive contents were selected. All 70 abridged model records match their original records after removal of the two explicitly declared per-example output arrays.
- Five original model checkpoints and full records are included (105, 301, 500, 504, and 505); the other 65 are omitted. The full original archive inventory is preserved, but its ZIP volumes have no public download URL. [Reproduction scope](../works-in-progress/depth-experiments/REPRODUCTION.md) states what can be replayed directly and what must be regenerated.
- The selected exact model-105 counterexample, model-500 all-domain certificate, and model-301 global certificate were replayed from the packaged inputs. Their computational checks are separate from Lean verification. [Representative replay](../works-in-progress/depth-experiments/reproducibility/representative-replay.json) · [Model-301 replay](../works-in-progress/depth-experiments/reproducibility/model301-replay.json).

The Lean theorem gate and its precise scope are recorded separately in [the Lean verification record](../lean/VERIFICATION.md). Package checks do not establish mathematical correctness or extend the scope of a formal theorem.

The [full-collection build record](depth-publication-all-builds.json) identifies the 18 October source snapshot. Subsequent [main-paper editorial builds](main-papers-editorial-revision-2026-10-18.json) and the [robust abstract clarification](robust-abstract-revision-2026-10-18.json) record revised source and PDF hashes. The [16 October build results](build-results.json) preserve the earlier snapshot.

The [Boolean-depth revision record](boolean-depth-structure-2026-10-18.json) covers the unrestricted-depth and critical-depth work at this date: structural theorems, a stronger actual parity learning lower bound, independent review, exact source hashes, and isolated rebuilds with matching PDF text. These additions were not Lean verified. The [preceding record](boolean-depth-progress-2026-10-18.json) preserves the earlier circuit-rate and finite-bottleneck snapshot. The later conditional-impossibility theorem is distinct from an unconditional exponential-depth lower bound for exact tanh.

### Main-paper editorial revision, 18 October 2026

- All five main papers now introduce their learning question, prior, prediction convention, and quantifiers before the technical proof machinery. The robust-prior paper is retitled **A polynomial-depth learning bound for NNBayes on robust networks** and collects variants and detailed experiments in appendices.
- All five published PDFs match independent clean builds of their revised source after text extraction, with no unresolved references. The [revision record](main-papers-editorial-revision-2026-10-18.json) records the hashes at this revision and per-paper checks. Earlier records describe earlier snapshots.
- Every formal theorem, lemma, proposition, corollary, definition, remark, and proof environment in the LaTeX source was compared with the preceding Git version and is unchanged. All non-entry source dependencies are byte-for-byte unchanged. Section numbering changes in the robust and mean-field papers. These comparisons establish the scope of the editorial changes, not a new correctness proof.
- The Lean sources and their verification scope are unchanged; the Lean build was not rerun for this editorial revision.

### Non-Gaussian and continuous-domain additions

The [non-Gaussian extension](../side-results/non-gaussian-priors/verification/README.md) increased the historical catalog to 38 papers after the 18 October full rebuild. Its local record includes an isolated source rebuild with identical extracted PDF text and no unresolved references or LaTeX warnings.

The [continuous-domain regression paper](../side-results/continuous-domains/verification/README.md) increased that inventory to 39. Its record covers the tolerance-regression and iterated exact-interpolation statements, independent mathematical reviews, and an isolated rebuild with matching PDF text.

Both additions were outside Lean verification when published. Their main learning statements were later included in the second formalization batch; current coverage is in the Lean overview linked above.

### Likelihood-based learning note, 19 October 2026

The [SLT-likelihood FAQ](../TECHNICAL-FAQ.md#34-do-the-polynomial-bounds-survive-the-likelihood-based-setup-used-in-singular-learning-theory) and its [supporting proof note](../works-in-progress/slt-likelihood/README.md) distinguish fixed smooth likelihoods from likelihoods scaled together with prior strength. Two agents independently developed and cross-reviewed the positive co-scaled Gaussian theorem and the raw-prior and globally margined XOR obstructions. The parent and a separate agent independently derived the finite-exponent all-width extension from the published teacher-tube and output-cover estimates; a third agent checked that transfer argument. The [positive-result review](../works-in-progress/slt-likelihood/verification/positive-review.md) checks cloning, the energy cover, concentration, and statistical quantifiers; the [counterexample review](../works-in-progress/slt-likelihood/verification/obstructions-review.md) checks the equality case and posterior mixtures.

The [finite-exponent review](../works-in-progress/slt-likelihood/verification/finite-scale-review.md) records that additional check. These are conventional mathematical arguments, not Lean-verified additions to the main results. The existing PDFs, catalog, and Lean sources are unchanged. Local Markdown links, collection checksums, and the final source diff are checked for this publication.

### Targets beyond parity, 19–20 October 2026

The [FAQ question on targets other than parity](../TECHNICAL-FAQ.md#14-for-gamma1-is-the-bad-sample-complexity-specific-to-parity) and its [supporting note](../works-in-progress/beyond-parity/README.md) were added after the collection review. The note's propositions reuse lemmas of the subcritical paper and standard learning-theory bounds. Its [check script](../works-in-progress/beyond-parity/verification/check_beyond_parity.py) recomputes the kernel spectrum, the regression identity, the example table, and a four-bit census exactly, and the [sign-GP package](../works-in-progress/beyond-parity/verification/sign-gp/README.md) contains the exploratory sampler runs. The [review record](../works-in-progress/beyond-parity/verification/review.md) describes the independent AI-agent checks. A [second note](../works-in-progress/beyond-parity/subcube-parity.md), on parity on a subcube and a target that gradient descent can climb, was added on 20 October with its own [verification package](../works-in-progress/beyond-parity/verification/subcube-parity/README.md) and [review record](../works-in-progress/beyond-parity/verification/subcube-parity/review.md). These are conventional arguments and numerical illustrations. They are not Lean verified and have not been reviewed by a human. These additions do not change any PDF, the catalog, or the Lean sources.

### Standard-scaling NNGP parity, 19 October 2026

The [standard-scaling NNGP parity paper](../side-results/standard-nngp-parity/README.md) brings the inventory to 41 papers. It proves superpolynomial parity lower bounds at the usual NNGP scaling and identifies where the subcritical exponential proof breaks; $\exp(\Omega(d))$ remains open there. Its [review record](../side-results/standard-nngp-parity/verification/review.md) describes two rounds of independent AI-agent review. Its numerics folder contains the spectrum and posterior computations. The paper builds from source with two LaTeX passes, without warnings or unresolved references. It is a conventional proof, outside the Lean verification.

### Attribution revision, 20 October 2026

Every multi-author paper and note in this revision was put in alphabetical author order, with a footnote stating the convention. AI credits name **ChatGPT-6 Astra** wherever OpenAI Codex or ChatGPT had been listed; **Claude Fable 5 and Opus 5** on the strong-prior, above-mean-field and robust-depth papers and the two depth reports; and **Claude Opus 5.5** on the standard-scaling NNGP paper and beyond-parity notes. Footnotes describing AI authors' contributions were removed. Kaarel Hänni and Dmitry Vaintrob were added as authors of the standard-scaling NNGP paper.

Internal author-naming citations were updated; external citations retain their published order. All 41 catalogued PDFs were rebuilt with changes limited to author lines, metadata and author-naming citations. This superseded the author lists and PDF hashes in the [19 October authorship record](claude-authorship-2026-10-19.json).

Explicit provenance copies retain their original attribution: the first depth report's technical-check supplements and the source copies in `works-in-progress/depth-experiments/`. The folder policy and 6 November record govern later author-order checks.

### Standard-scaling NNGP parity revision, 20 October 2026

The [standard-scaling NNGP parity paper](../side-results/standard-nngp-parity/README.md) was revised in two ways.

- **New theorem.** It adds a nearly exponential typical-sample lower bound for the learner conditioned only on training signs. The coercivity input of that bound is the Lean theorem `parity_squared_coercivity_probability`.
- **Correction.** The obstruction section is corrected: a conditional "matching upper bound" paragraph had a false premise. It is replaced by a sharper lower bound on the conditioning cost per sample.

The [revision record](../side-results/standard-nngp-parity/verification/review.md#revision-of-20-october-2026) describes the exploration, the independent AI-agent reviews and the supporting files. The revised paper builds from source in two LaTeX passes, without warnings or unresolved references. The inventory is unchanged at 41 papers.

### Improved polynomial bounds, 21 October 2026

Four [supporting papers](../works-in-progress/improved-polynomials/) were added, bringing the catalog to 45 manuscripts. They give a sixth-power width bound under the original robustness restriction for all mean-field-or-stronger scales; a quartic bound under that restriction at stronger scales; a quadratic bound with an additional neuron-averaging restriction; and a shallow-network norm bound with quadratic dependence in a specified coefficient class.

The all-scales theorem retains the original prior support, every-width quantifier, and finite mean-field endpoint. Its proof and final LaTeX sources received an [independent full mathematical audit](../works-in-progress/improved-polynomials/verification/all-scales-review.md), alongside a second derivation of its key reconstruction lemma. The other three papers have their own review records in the same folder. These are AI-agent mathematical reviews, not human peer review or Lean verification.

All four papers were rebuilt from their packaged sources and independently rebuilt in isolated temporary directories. Extracted text matches the published PDFs, without unresolved references or LaTeX warnings. The [publication record](../works-in-progress/improved-polynomials/verification/publication-build.json) records source and PDF hashes, exact build checks, and review scope. Earlier audit hashes identify their research snapshots; final attribution and PDF metadata changes are recorded separately in this publication record.

The FAQ's polynomial section, collection index, catalog, and file checksums were updated. Existing paper PDFs and Lean source files are unchanged. The degree-46 conventional envelope and sixth-power circuit-width rate do not replace the degree-10974 budget checked by the existing Lean proof. No Lean rebuild is claimed for this addition.

### Neuron-merging naturality, 21 October 2026

The [signed-merging paper and empirical study](../works-in-progress/improved-polynomials/neuron-merging-naturality/) extend the quadratic theorem to signed, unequal populations, an output-normalized count budget, and a local sufficient certificate. The source received an independent mathematical audit, including the positive-mass Boolean implementation and every-width quantifiers. This is the 46th catalogued manuscript and is not Lean verified.

The empirical package retains every outcome from 40 fresh gradient-trained networks, the full search records, and three exhaustive interval certificates. Automatic identity-partition cases and failed searches are reported separately. An independent replay checks the included saved weights and witnesses. The [publication record](../works-in-progress/improved-polynomials/neuron-merging-naturality/verification/publication-build.json) records source/PDF hashes, isolated rebuilding, and replay scope.

### Cumulative mistakes, converses, and ReLU, 21 October 2026

Three supporting manuscripts bring the catalog to 49: [total online mistakes](../works-in-progress/online-mistakes/upper/), [circuit-induction converses](../works-in-progress/online-mistakes/circuit-converse/), and [ReLU learning](../works-in-progress/relu-learning/). A separate [neural converse note](../works-in-progress/online-mistakes/nn-converse.md) distinguishes a weak original-support converse from an output-capped polynomial variant, both in the strong-prior-then-width limit.

The new statistical proofs, exact circuit priors and repair costs, ReLU norm bound and Gaussian neighborhood argument, and neural singleton construction underwent independent AI-agent mathematical reviews. Each paper includes its audit and an isolated rebuild record. Sources reproduce the published PDF text; no unresolved references remain. These are conventional mathematical checks, not Lean verification. The five main formalized statements are unchanged.

### Author-label correction, 22 October 2026

The four improved-polynomial manuscripts now use one **ChatGPT-6 Astra** author credit, following the collection's attribution convention. The duplicate **OpenAI Codex** entry was removed from the three affected author lists; the shallow paper's OpenAI credit was renamed and placed in alphabetical order. PDF metadata, the catalog, and overview descriptions were updated consistently. This corrects an attribution mistake, not a change in mathematical contributions.

All four PDFs were rebuilt and their sources checked to confirm that only author lines and PDF metadata changed. The [attribution correction record](../works-in-progress/improved-polynomials/verification/attribution-correction-2026-10-22.json) gives the hashes and isolated rebuild checks for this correction. The earlier publication record remains a historical snapshot and links to this correction. Mathematical content and Lean sources are unchanged.

### Unbounded activations and polynomial depth, 22 October 2026

Three supporting manuscripts bring the catalog to 52:

- [The unified activation theorem](../works-in-progress/unbounded-activations/) proves one fixed-depth polynomial sample bound simultaneously over every learner width above bounded-weight teacher complexity and every Gaussian scale at least as strong as mean field. It covers every fixed globally Lipschitz activation vanishing at zero, including deep ReLU and GELU at the mean-field endpoint. The original global-margin and exact-label conventions are retained. The generic proof counts auxiliary networks with neuron-specific activations; it does not claim a same-activation circuit converse.
- [Polynomial-depth ReLU/GELU learning](../works-in-progress/relu-gelu-polynomial-depth/) gives a quadratic-width bound up to logarithms, and an explicit literal quadratic envelope, under unsigned neuron-merging stability. All widths above compiled teacher width and all scales at least as strong as mean field are covered. Typical trained-network applicability is not established.
- [The polynomial-depth neural converse](../works-in-progress/online-mistakes/depth-polynomial-converse/) converts complete-domain total mistakes into bounded-weight tanh complexity, with fourth-power mistake dependence and polynomial depth. It assumes an output cap and an internal-amplification certificate, and takes the strong-prior limit before the width limit. It is not a fixed-width converse.

Several independent AI agents reviewed the mathematical arguments. The unified endpoint review found and corrected a covariance-diagonal bookkeeping issue by using layer-specific bounds; the final auxiliary atom statement also makes nonnegative coefficients explicit. The [integrated review](../works-in-progress/unbounded-activations/verification/meanfield-review.md) distinguishes the final theorem from earlier proof snapshots. A [fresh independent audit](../works-in-progress/unbounded-activations/verification/fresh-final-review.md), conducted without the other review reports, read all six final source files and found no defect requiring a mathematical correction or weaker theorem. It records the exact source hashes and checks the all-width, all-scale quantifiers. Each other paper has its own review record. These are AI mathematical reviews, not human peer review or Lean verification.

All three PDFs were independently rebuilt from their packaged sources in isolated temporary directories. Their extracted text matches the published files, with no unresolved references or LaTeX warnings. Per-paper `verification/publication-build.json` records exact source and PDF hashes. The collection catalog, local links, checksums, FAQ, and indexes were checked. Existing PDFs and all Lean sources are unchanged.

### Alternative prior restrictions and online FAQ, 22 October 2026

The FAQ now has separate prominent questions on total online mistakes and their converses, and an expanded activation explanation. The old combined-section anchor is preserved. The new [alternative-restriction notes](../works-in-progress/robustness-alternatives/) give three separately scoped results: internal-noise stability plus bounded noisy activity for ReLU/GELU at strong prior and `gamma >= 2`; a declared path-norm cap, with a quadratic ReLU formula guarantee; and severe-dropout stability for tanh at strong prior and `gamma >= 2`. These are Markdown research notes, so the PDF inventory remains 52.

Each learning argument received an independent AI-agent mathematical audit, and the parent researcher checked the derivations. The robust Boolean witnesses and operator-norm obstructions were checked separately. The [publication record](../works-in-progress/robustness-alternatives/verification/publication-check.json) maps reviewed research files to the GitHub-formatted copies and records reproduction of a twelve-checkpoint dropout diagnostic. The numerical replay uses the already published model weights; it is a small Monte Carlo study, not an exact robustness certificate or evidence that the theorem's conditions hold generally after training.

These additions are not Lean verified and do not change any existing PDF or formal theorem. The FAQ, relative links, file inventory, and collection checksums were checked before publication.

### Second formalized batch, 23 October 2026

Ten additional papers now have Lean proofs of their main learning statements, with the [exact scope and exclusions](../lean/review/BatchTwo-coverage.md) and [verification record](../lean/VERIFICATION.md) linked from the collection index. The original five main results retain their own section. The ten PDF sources were updated only to describe that formalization status; their mathematical statements are unchanged. [Direct PDF builds](second-batch-pdf-builds-2026-10-23.json) and [isolated PDF rebuilds](second-batch-isolated-pdf-builds-2026-10-23.json) pass for all ten, with matching extracted text and no unresolved references.

### Boolean depth continuation, 26 October 2026

This publication snapshot contains 65 canonical manuscripts plus separately identified companions. The original unrestricted Boolean-depth question remains open. The new [structural-circuit paper](../works-in-progress/structural-boolean-depth/) gives positive bounds for narrow cuts, small treewidth, excluded-minor graphs, and formulas with bounded Strahler rank. The updated [finite-width paper](../works-in-progress/finite-width-posterior-bounds/) adds a Boolean-circuit mean-shift bound linear in learner width at mean-field scaling; it retains width dependence. The [positive-window paper](../works-in-progress/nearcritical-positive-window/) proves learning just above the critical prefactor for Fourier-controlled targets, and the [logistic/softplus package](../works-in-progress/shallow-logistic-softplus/) treats shallow targets in cold and fixed-above-mean-field regimes.

The [barrier paper](../works-in-progress/boolean-depth-barriers/) now permits polynomial logarithms of teacher weight magnitudes in its circuit-separation implication. The [arithmetic-formula package](../works-in-progress/tanh-arithmetic-formulas/) adds a Gaussian quadratic-occupation companion and research notes on general critical paths. Its positive feature calculations and its examples blocking particular proof shortcuts do not establish the missing unrestricted posterior theorem.

These additions have conventional mathematical proofs and independent AI-agent audits, with imported results and remaining gaps identified in each package. **None of the new complete papers is Lean verified.** The two existing formalized main-result sections and their Lean sources are unchanged. Publication checks cover all 65 catalog PDF hashes and page counts, package checksum inventories, and local links in the collection README and FAQ. The curated PDFs have clean builds; package records identify the exact source snapshots and review coverage.

### Conditional polynomial-learning obstruction, 26 October 2026

The [new nine-page paper](../works-in-progress/conditional-nonpolynomial-learning/) makes the conditional negative result central: assuming nonuniform P/poly differs from TC¹, the original Gaussian tanh learner has no universal width-independent polynomial sample bound jointly in input dimension, teacher width and depth. This publication snapshot contains 66 canonical manuscripts.

The exact concrete main statement and the complete finite/complexity reduction have been formalized in 16 new Lean modules, including actual Gaussian conditioning, constructive boosting, NAND-to-tanh teachers, threshold-to-NAND simulation, circuit composition and polynomial-family bookkeeping. At this snapshot, the checked theorem still assumed the analytic posterior-circuit ceiling, so the complete main theorem was not yet formally verified. The [29 October entry](#conditional-nonpolynomial-learning-29-october-2026) records the subsequent closed proof. The [verification record](../works-in-progress/conditional-nonpolynomial-learning/verification/) contains the source-build evidence, statement and mathematical audits, and subsequent updates.

### Conditional nonpolynomial learning, 29 October 2026

The [conditional impossibility paper](../works-in-progress/conditional-nonpolynomial-learning/verification/) has a closed Lean proof of its central theorem for the actual Gaussian tanh posterior. The proof includes the scale-uniform posterior circuit ceiling, finite circuit compiler and circuit-class reduction. Its separate package preserves the original five-result and second-batch numbering; the linked record states the exact scope, source hashes and fresh-build checks.

### Standalone writing review, 29 October 2026

The [editorial review and correspondence checks](standalone-writing-2026-10-29.md) cover the sixteen papers with formalized main results and two papers with component-level coverage, including one companion note. All nineteen PDFs were rebuilt from their packaged sources. The Lean sources are unchanged; earlier formal build records remain valid for those sources. The linked revision record supplies the updated manuscript hashes and distinguishes prose clarifications from unchanged mathematical statements.

### Remaining papers: standalone and mathematical review, 29 October 2026

The [second review](remaining-papers-2026-10-29.md) covers the other 48 canonical manuscripts and six companions/supplements, with local mathematical corrections, detailed review limits, and isolated rebuilds. Together with the first pass below, it covers all 66 canonical manuscripts. The conditional-impossibility abstract was also clarified to state its prescribed width-dependent scale. No Lean sources changed. The new record supplies manuscript hashes for this revision; older records remain snapshots of their stated dates.

### FAQ and joint width–depth polynomials, 29 October 2026

The [FAQ review](faq-refresh-2026-10-29.md) makes teacher width and depth explicit in the improved sample bounds, with derivations from each paper's budgets and separate formal-coverage labels. The general pass updates the conditional depth obstruction, finite-width subcritical upper bound, confidence constants, empirical scope, and extension status. Papers and Lean sources are unchanged.

### Quadratic-width and improved-depth results, 29 October 2026

Two [new manuscripts](depth-improvements-2026-10-29.md) give a literal `dC+LC²` sample polynomial under a digital-population prior, analog variants near that rate, and sequential-quantization depth improvements under the unchanged original robust support. Their proofs have independent mathematical reviews and isolated build checks; neither is Lean formalized. The catalog contained 68 canonical manuscripts at this snapshot.

### Further depth improvement, 29 October 2026

[Further depth improvement: bounded-density and factor coding, 29 October 2026](factored-depth-2026-10-29.md) records the conventional C⁵L¹² all-scale theorem, its independent checks, and the unchanged quartic bound.

### Author-order review, 6 November 2026

The [author-order publication record](author-order-2026-11-06.md) covers 13 canonical manuscripts and five named-author companions. Their authors now follow the established alphabetical convention and footnote, with consistent PDF metadata and catalog credits. All 18 clean rebuilds reproduce the published text. Source comparison confirms the mathematical document bodies and Lean sources are unchanged. The [folder policy](../AGENTS.md) records this convention for future papers.
