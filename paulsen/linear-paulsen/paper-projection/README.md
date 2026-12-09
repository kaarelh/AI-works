# A variational proof of the linear Paulsen bound

Current draft: 9 December 2026. The self-contained [LaTeX source](linear-paulsen-projection.tex) and [paper PDF](linear-paulsen-projection.pdf) are the matching manuscript snapshot published on that date.

Hugo Eberhard, Kaarel Hänni, Astra, Claude.

The manuscript gives a variational proof of the sharp `O(epsilon d)` squared Frobenius distance bound for the Paulsen problem. Section 1 states the main theorem and discusses previous work. Section 2 recalls the standard reductions to orthogonal projections. Section 3 states the projection bound and gives a complete proof outline through four named claims. Section 4 proves these claims: diagonal positivity, the first- and second-derivative bounds, and the averaging estimate for random plane rotations. Section 5 gives a matching lower bound, and Section 6 treats extensions. Appendix A supplies the standard reduction calculations; Appendix B gives optional motivation for the objective function.

The proof minimizes `(H/H_0)^(1/4) + lambda J(P,P_0)/sqrt(d H_0)`, where the displacement cost `J` is half the squared Frobenius distance. After proving positivity of the diagonal at a minimizer, the sampling argument chooses coordinates with weights `p_i(w_i)_+` and `p_i(w_i)_-`. Their normalizers satisfy `T_+-T_-=H/2`; a linear estimate and a weighted Cauchy–Schwarz calculation control the actual second derivative even at arbitrarily small positive diagonal entries. The averaging proof is organized into three claims: bounds on the sampling normalizers, the linear term, and the overlap term. The main theorem records the conservative explicit constant `C = 13000`, without including the numerical bookkeeping.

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

An independent agent review on 9 December checked the then-current full draft, including the main proof, reductions, sharpness example, extensions, citations, and the explicit constant, and reported no mathematical errors or missing hypotheses. Later changes to the presentation and sampling argument have not received a separate full-paper review. The revised sampling argument has author-side algebraic and numerical checks recorded in the separate sampling research worktree. This review is not a formal verification; compilation and local draft commits do not certify mathematical correctness.

The current manuscript acknowledges sustained collaboration between the human authors and AI systems without assigning particular ideas to individuals. It credits Bodmann and Casazza and Cahill and Casazza for the standard reductions, distinguishes Ramachandran's restricted optimal-order theorem from the later unrestricted-bound announcement, and makes no first-proof or historical-priority claim.
