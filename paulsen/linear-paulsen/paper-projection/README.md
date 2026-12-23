# A variational proof of the real linear Paulsen bound

Hugo Eberhard and Kaarel Hänni

[Read the paper](linear-paulsen-projection.pdf) · [LaTeX source](linear-paulsen-projection.tex) · [Lean 4 statements and verification](../lean37/README.md)

This snapshot was published on 23 December 2026. The title page is dated 13 December 2026.

## Results

The paper proves that every real or complex $\varepsilon$-nearly equal-norm, $\varepsilon$-nearly Parseval frame in dimension $d$ lies within squared Frobenius distance $37\varepsilon d$ of an equal-norm Parseval frame. For fixed $d<n$ with $\gcd(d,n)>1$, the paper gives examples requiring at least $\varepsilon d/6$ for all sufficiently small $\varepsilon>0$.

For prescribed squared row norms $0\le a_i<1$ summing to $d$, the upper bound is $(16/\eta+5)\varepsilon d$, where $\eta=1-\max_i a_i$. The lower bound is linear in $\varepsilon$ for small $\varepsilon$ whenever a subset of the targets sums to an integer strictly between $0$ and $d$.

## Guide to the proof

Section 1 states the results. Section 2 reduces the frame problem to one about orthogonal projections. Section 3 minimizes an objective balancing diagonal error against displacement from the input projection. If the diagonal error were positive at a minimizer, a random plane rotation would have negative expected second derivative. Section 4 proves the two averaging estimates behind that contradiction. Section 5 constructs the lower bounds, Section 6 treats complex frames, and Appendix A gives the standard reduction arguments.

## Build

The bibliography is included in the source. With TeX Live installed, run the following commands in this directory.

```sh
pdflatex -interaction=nonstopmode -halt-on-error linear-paulsen-projection.tex
pdflatex -interaction=nonstopmode -halt-on-error linear-paulsen-projection.tex
```

## Review and formalization

The [Lean 4 formalization](../lean37/README.md) of this 23 December snapshot was produced using OpenAI Codex. See the [real signatures](../lean37/Paulsen/Dec23/StatementCheck.lean#L20-L108), [complex signatures](../lean37/Paulsen/Dec23/StatementCheck.lean#L117-L202), [theorem map](../lean37/CORRESPONDENCE.md) and [audit results](../lean37/verification/results.txt). The proof handles the full-rank and zero-target endpoints explicitly. The [integer-mass corollary](../lean37/Paulsen/Dec23/Sharpness.lean#L69-L80) assumes sufficiently small positive error.

Lean checks the encoded results. Comparing them with the paper and reviewing the exposition are separate tasks.

The [Lean project](../lean/) and [audit report](../lean/final-audit.md) in this repository accompany the [earlier barrier/scaling paper](../paper/linear-paulsen.pdf). The current manuscript describes the authors’ collaboration with AI systems in the note on its first page.
