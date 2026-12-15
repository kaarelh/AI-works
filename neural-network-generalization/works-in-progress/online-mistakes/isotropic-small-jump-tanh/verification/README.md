# Verification record

Adding any fixed positive jump `ε sign(t)` to tanh gives exponential online mistakes at every fixed hidden width in the strong-prior limit. The reviews here check the actual Gaussian posterior, including all nonlinear competitors, and the related width-limit and IID guarantees.

This paper is not Lean verified. Its mathematical statements and proofs were checked by independent AI agents, with particular attention to the relationship between the energy optimization and the actual posterior.

Here `ε` is the jump amplitude, and `γ` is the exponent in the width-dependent variance scale `σ_N² = τ² N^(−γ)`, with learner width `N` and prior prefactor `τ`.

The review covers:

- The exact affine reduction for `tanh(t)+ε sign(t)`, including all nonlinear competitors and every hidden width.
- Equality rigidity and a compact probability-measure relaxation proving a **uniform-in-width** energy gap after the first new query, when the next full covariance certificate is not yet available.
- The explicit pairwise-independent calibration, its KKT means and covariance bound, the fixed input order, and all example counts.
- The Gaussian product-box estimate, fixed-width cold limits, direct `γ > 1` width limits, and uniform small-prefactor `γ ≥ 1` quantifiers.
- The bounded-monotone compression into a majority of affine thresholds and the resulting IID confidence bound.
- The bounded teacher, Boolean circuit complexity, and the distinction between a small discontinuous perturbation and ordinary tanh.

The individual review files identify the exact source snapshots they checked. The [15 December 2026 build record](review-build-2026-12-15.json) gives the current hashes and checks. Lemma 6 now states the cardinality bound directly so that it also applies to the empty class at zero energy. Review and build success do not constitute a formal proof.

## Review and build files

- [Full manuscript review](full-paper-review.md)
- [Independent integrated review](independent-review.md)
- [Dual, posterior, and compression review](dual-and-compression-review.md)
- [Independent selector review](selector-review.md)
- [6 November 2026 publication record](publication-build.json)
- [Original isolated rebuild comparison](isolated-build.txt)

The PDF was visually checked on pages 1, 2, 5, and 10, including the title/authors/footnote, main theorem, uniform-gap argument, and compression proof.
