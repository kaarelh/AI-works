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

The [Lean 4 formalization](../lean37/README.md), produced using OpenAI Codex, proves all five theorems over the reals and the complex numbers. The [statement table](../lean37/README.md#where-to-check-the-statements) links to the exact hypotheses and conclusions for each field.

The [theorem map](../lean37/CORRESPONDENCE.md#section-2-the-appendix-and-the-frame-deductions) explains how Lean handles the changes of basis in Appendix A and proves the $3\varepsilon d$ normalization estimate in Claim 2.3.

The formalization of Theorem 1.3 includes [subsets with total prescribed mass $0$ or $d$](../lean37/Paulsen/Dec23/Sharpness.lean#L107-L119) and all three equal-norm cases. For $d=1$ the [one-column construction](../lean37/Paulsen/Dec23/OneColumn.lean#L62-L164) gives squared distance at least $\varepsilon^2/6$ for $0<\varepsilon\le1$. The [uncapped integer-mass bound](../lean37/Paulsen/Dec23/Sharpness.lean#L131-L149) assumes sufficiently small positive error.

The [audit results](../lean37/verification/results.txt) cover the formal statements and their proofs. Matching them to the paper and reviewing the exposition are separate tasks.

The [Lean project](../lean/) and [audit report](../lean/final-audit.md) in this repository accompany the [earlier barrier/scaling paper](../paper/linear-paulsen.pdf). The current manuscript describes the authors’ collaboration with AI systems in the note on its first page.
