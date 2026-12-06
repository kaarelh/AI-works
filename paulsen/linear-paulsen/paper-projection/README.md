# A variational proof of the linear Paulsen bound

Current draft: 6 December 2026. Read the [paper PDF](linear-paulsen-projection.pdf) or its self-contained [LaTeX source](linear-paulsen-projection.tex). The PDF is compiled from the source in this revision.

Hugo Eberhard, Kaarel Hänni, Astra, Claude.

The manuscript gives a variational proof of the sharp `O(epsilon d)` squared Frobenius distance bound for the Paulsen problem. Section 1 states the main frame theorem and discusses previous work. Section 2 recalls the standard reductions to orthogonal projections. Section 3 states the projection bound and gives a complete proof outline, followed by an optional justification of the potential. Sections 4 and 5 give the derivative tests and the averaging estimate for random plane rotations. Section 6 completes the proof and gives a matching lower bound; Section 7 treats extensions. Appendix A supplies the standard reduction calculations.

The proof minimizes `(H/H_0)^(1/4) + lambda dist(P,P_0)/sqrt(d H_0)`, where `dist` is half the squared Frobenius distance. The sampling estimate uses the direct Laplacian bound and an elementary variance inequality. The diagonal floor `p_i >= d/(25n)` is retained. The separate candidate argument removing that floor is not part of this manuscript.

The complex extension and prescribed-norm targets bounded away from one are included. For targets at most `1-delta`, the constant may depend on delta; no uniform bound for all targets approaching one is claimed. Turning the proof into a practical algorithm with an explicit distance guarantee remains a follow-up question; no convergence or runtime guarantee is asserted here.

## Build

With a standard TeX Live installation, run twice in this directory:

```sh
pdflatex -interaction=nonstopmode -halt-on-error linear-paulsen-projection.tex
pdflatex -interaction=nonstopmode -halt-on-error linear-paulsen-projection.tex
```

The bibliography is included in the source.

## Review status and provenance

The new variational proof is **not formalized in Lean**. The [older barrier/scaling paper](../paper/linear-paulsen.pdf), its detailed contributions and acknowledgements, and its matching [Lean project](../lean/) remain available. The [October audit](../lean/final-audit.md) concerns that older proof.

An independent mathematical review on 7 November found no gap in the baseline proof and the separate balanced-sampling/whole-product proposal. That review predates the current integrated presentation. The extensions have been checked algebraically, but this manuscript has not received a new independent full-paper review. Compilation and local draft commits do not certify mathematical correctness.

The current manuscript acknowledges sustained collaboration between the human authors and AI systems without assigning particular ideas to individuals. It credits Bodmann and Casazza and Cahill and Casazza for the standard reductions, distinguishes Ramachandran's restricted optimal-order theorem from the later unrestricted-bound announcement, and makes no first-proof or historical-priority claim.
