# A variational proof of the linear Paulsen bound

Hugo Eberhard and Kaarel Hänni

[Read the paper](linear-paulsen-projection.pdf) · [LaTeX source](linear-paulsen-projection.tex) · [Lean 4 statements and verification](../lean37/README.md)

This revision was published on 30 December 2026. The title page is dated 24 December 2026.

## Results

The paper proves that every real or complex $\varepsilon$-nearly equal-norm, $\varepsilon$-nearly Parseval frame of $n$ vectors in dimension $d<n$ lies within squared Frobenius distance $39\varepsilon d$ of an equal-norm Parseval frame. For fixed $d<n$ with $\gcd(d,n)>1$, the paper gives examples requiring at least $\varepsilon d/6$ for all sufficiently small $\varepsilon>0$.

For prescribed squared row norms $0\le a_i<1$ summing to $d$, the upper bound is $(16/\eta+7)\varepsilon d$, where $\eta=1-\max_i a_i$. The lower bound is linear in $\varepsilon$ for small $\varepsilon$ whenever a subset of the targets sums to an integer strictly between $0$ and $d$.

## Guide to the proof

Section 1 states the results. Section 2 reduces the frame problem to one about orthogonal projections. Section 3 minimizes an objective balancing diagonal error against displacement from the input projection. If the diagonal error were positive at a minimizer, a random plane rotation would have negative expected second derivative. Section 4 proves the two averaging estimates behind that contradiction. Section 5 constructs the lower bounds, Section 6 treats complex frames, and Appendix A gives the standard reduction arguments.

## Build

The bibliography is included in the source. With TeX Live installed, run the following commands in this directory.

```sh
pdflatex -interaction=nonstopmode -halt-on-error linear-paulsen-projection.tex
pdflatex -interaction=nonstopmode -halt-on-error linear-paulsen-projection.tex
```

## Review and formalization

The [Lean 4 formalization](../lean37/README.md), produced using OpenAI Codex, covers the [23 December manuscript](https://github.com/kaarelh/AI-works/blob/4b03ad8f1e30b4734fc8ed2d409de3aeb0b52d8f/paulsen/linear-paulsen/paper-projection/linear-paulsen-projection.pdf). Its sharper normalization estimate gives upper bounds of $37\varepsilon d$ and $(16/\eta+5)\varepsilon d$. The current manuscript uses a simpler estimate in Claim 2.3.

In Theorem 1.3 the current manuscript also allows subsets whose prescribed squared row norms sum to $0$ or $d$. It gives a separate equal-norm example for $d=1$ with squared distance at least $\varepsilon^2/6$ for $0<\varepsilon\le1$. The linked Lean release treats subsets with sum strictly between $0$ and $d$ and the equal-norm examples for $d\ge2$.

See the [real signatures](../lean37/Paulsen/Dec23/StatementCheck.lean#L20-L108), [complex signatures](../lean37/Paulsen/Dec23/StatementCheck.lean#L117-L202), [theorem map](../lean37/CORRESPONDENCE.md) and [audit results](../lean37/verification/results.txt). The proof handles the full-rank and zero-target endpoints explicitly. The [integer-mass corollary](../lean37/Paulsen/Dec23/Sharpness.lean#L69-L80) assumes sufficiently small positive error.

Lean checks the encoded results. Comparing them with the paper and reviewing the exposition are separate tasks.

The [Lean project](../lean/) and [audit report](../lean/final-audit.md) in this repository accompany the [earlier barrier/scaling paper](../paper/linear-paulsen.pdf). The current manuscript describes the authors’ collaboration with AI systems in the note on its first page.
