# Verification record

This package records conventional mathematical review and manuscript-build checks for the ReLU baseline, relative-product compression, and fixed-architecture cold-prior theorem. It contains no Lean formalization.

The [independent end-to-end audit](independent-audit.md) checks the two-anchor baseline, determinant separation for every opposite-label pair, prototype compression, finite function counting, and fixed-architecture cold-prior theorem.

The curated manuscript incorporates the audit's scope corrections: it identifies the actual authors, explicitly restricts the hidden-pair calculation to layers after the first activation, links the circuit consequence to the companion paper, and removes an unproved finite-scale extension from the final discussion. It also includes an elementary rank-two derivation of the Schatten inequality used in the baseline proof.

The PDF builds successfully. The [publication checks](publication-check.json) and [file hashes](SHA256SUMS.json) identify the curated version. These are build and provenance checks, not formal mathematical verification. No full theorem in this paper is claimed to be Lean verified.

## Rank of the linear replacement

The replacement lemma now covers rank-deficient output anchors. Only the positive eigenvalues give nonzero squared singular values. For instance, a zero layer maps both input anchors to zero. The baseline proof uses opposite labels and global margin, which imply independent hidden anchors and hence rank two. The sample bound is unchanged. The package hashes and publication checks record this revision.

## Attribution and source provenance

**Author-order revision, 6 November 2026.** The author declarations, alphabetical-order footnotes, and PDF author metadata were updated without changing the document bodies. The [November rebuild record](../../../verification/author-order-2026-11-06.md) and dated mathematical reviews describe their original snapshots.
