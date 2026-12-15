# Non-Gaussian controls companion: verification

The [17-page companion](../../non-gaussian-controls.pdf) combines the previously [audited manuscript](fixed-rank-entropy-companion-independent-audit.md) with the [audited arbitrary-endpoint extension](arbitrary-endpoints-assembled-audit.md) and the [global-polar strengthening](global-polar-companion-assembled-audit.md). The global-polar assembly audit records the [source](../../source/non-gaussian-controls.tex) hash from that audit. This is conventional AI-agent mathematical checking, **not Lean verification or human peer review**.

The audits cover the fixed-rank arbitrary-entropy blocks, arbitrary Gaussian controls, bounded-entrywise-norm quadratic tanh tilts, scalar Poisson factories, continuous-coordinate projections, separate norm oracle, physical normalization and polynomial-bit completion. Arbitrary first and last row laws are additionally allowed, with the explicit overhead in Corollary 3. This does not establish a compiler for arbitrary internal conditional posterior row laws or bounds on all backward costates.

## Component audits

The [normalized ridge-difference audit](normalized-ridge-difference-tilt-compiler-audit.md) checks the additional representation theorem, weighted component entropy and squared-entropy bounds, common isometry, and physical scaling. The earlier full manuscript audit includes that assembled theorem and proof.

The [density-deletion audit](arbitrary-entropy-endpoint-deletion-independent-audit.md) independently checks the exact final-layer truncation inequality, including the zero-entropy case and the stated dependence on readout norm and margin.

The [global-polar proof audit](global-polar-normalized-ridge-compiler-independent-audit.md) checks the weighted raw component moments, global covariance isometry, scalar realizations of its adjoint and projection, and the actual-entropy budget. It removes the earlier need to sum normalized coefficient masses; a uniformly small per-layer representation bound remains required.

## Source and build records

**15 December 2026 review.** On large steps the proof retains degree ℓ ≥ 2 with probability 1/ℓ² to keep expected work uniform in the degree. The precision argument now gives the Walsh coefficient calculation and explains how to keep the same child samples throughout a Taylor subtraction. The arbitrary first-layer proof uses the cosine increment identity for tanh². The three-query example now gives the shift law, entropy, feature distances and readout norms explicitly. An isolated clean build produced 17 pages without LaTeX warnings or overfull boxes. The title, authors, author footnote, coefficient calculation and concluding example were checked visually. The [package checksums](../SHA256SUMS.json) record the revised source and PDF.

The [build manifest](build-manifest.json) and [compiler log](clean-build.log) record the earlier 16-page snapshot. The endpoint proof page was rendered and visually inspected at that time.

[Detailed derivations](../../research-notes/non-gaussian-controls/README.md) preserve the supporting proofs and explicitly marked intermediate limitations. The companion PDF is the current presentation.
