# Verification record

The paper has conventional mathematical proofs and independent AI-agent reviews. It has **not** been formalized in Lean or externally peer reviewed.

- [Mathematical audit](mathematical-audit.md): records the original Gaussian absorption, finite-scale and raw-output arguments.
- [Fresh-reader review](fresh-reader-review.md): standalone presentation, theorem quantifiers, the one-hidden-layer tuning, and the finite-prior argument.
- [Build record](build-record.json): source/PDF hashes and an independent isolated rebuild with matching extracted text.

The raw-output appendix now uses the relative square-loss bound proved in Lean for the [sharp ReLU paper](../../agnostic-relu-sharp/paper.pdf). The [3 December audit](../../../verification/collection-error-audit-2026-12-03.md) records the corrected calibration. The finite-scale proof uses an explicit Gaussian entropy inequality and comparison measure.

Internal scratch paths in the mathematical audit identify working drafts. The published mathematical source is the `source/` directory one level above. Review records describe mathematical checks by AI agents, not a Lean certificate or external peer review.
