# Verification record

The manuscript and supporting analytic notes received conventional mathematical reviews. They are not a Lean verification of the full statistical results.

- [Resource-padding audit](padded-resource-depth-barriers-independent-audit.md): extends the conditional separation to subexponential teacher resources without padding the Bayesian learner.
- [Why the lower bound would imply a circuit separation](canonical-lower-bound-is-a-circuit-separation.md): an actual implication of the upper theorem, including the same-depth and narrow-learner cases. The [fresh stress test](boolean-depth-barriers-fresh-stress-test-2026-10-26.md) checks scope, confidence thresholds, and possible loopholes.
- [Polynomial-bit coefficient and quantitative-depth audit](polynomial-bit-weight-depth-barrier-independent-audit.md): saturation-aware finite precision, exponentially large coefficients, and the conditional threshold-depth lower bound. The original bounded-weight admissibility theorem is unchanged.
- [Fresh resumed audit](resume-main-audit.md): canonical invariants and evaluators, nearcritical block covers, actual finite-width extraction, posterior mixtures, and complexity quantifiers. Its recorded hash identifies the main source before the constant-width appendix and editorial constant split.
- [Earlier independent adversarial audit](fresh-barrier-independent-audit.md): structural and statistical proof mechanisms, imported inputs, and limits of the claimed conclusions.
- [Uniform block-cover audit](root-uniform-block-audit.md): the replacement for the invalid earlier per-layer branching argument; no withdrawn argument is used in the paper.
- [Analog compiler audit](analog-register-audit.md) and [adversarial compiler audit](analog-base4-adversarial-audit.md): fixed register schedule, all sixteen Boolean gates, constants, global error bootstrap, width and coefficient accounting, and finite precision. The resulting construction is included in Appendix A.

The publication combines the audited proofs, separates the uniform-ceiling constants, adds exact dependency references, and states the formalization boundary. The PDF build is checked separately from mathematical validity. The source hashes in individual audit records describe the versions reviewed at those times; they should not be read as hashes of a later typeset revision.

The [Lean directory](../lean/README.md) contains ten checked analytic modules and their build record. Its scope ends before the finite-bit circuit compiler and the posterior theorems. The overall unrestricted Boolean-depth question remains open.

[Publication checks](publication-check.json) record the clean PDF builds, a fresh check of all ten Lean sources using the portable script, source-hash equality, and relative-link/dependency checks. [SHA256SUMS.json](SHA256SUMS.json) identifies the curated files.

The [26 October release check](polynomial-bit-release-check.json) records the sharpened source/PDF hashes, unchanged Lean files, clean build, and isolated rebuild with identical extracted text and rendered pages.

**Author-order revision, 6 November 2026.** The author declarations, alphabetical-order footnotes, and PDF author metadata were updated without changing the document bodies. [Current hashes and clean rebuild checks](../../../verification/author-order-2026-11-06.md) supersede the earlier manuscript hashes in the linked records; the dated mathematical reviews remain records of their original snapshots.

**15 December 2026 review.** The finite-width proof now includes extraction slack when bounding the transfer gain and readout, makes the radius rounding explicit in the Lipschitz budget, and explains how to choose a common consistency event across scales and widths. The main manuscript rebuilt in isolation to 46 pages with no unresolved references or overfull boxes. I checked its title page and footnote. The [package checksums](SHA256SUMS.json) identify this revision. The companion and Lean sources are unchanged.
