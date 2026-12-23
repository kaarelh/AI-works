# A variational proof of the real linear Paulsen bound

Hugo Eberhard and Kaarel Hänni

[Read the paper](linear-paulsen-projection.pdf) · [LaTeX source](linear-paulsen-projection.tex)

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

An earlier draft received an independent review on 11 December. The estimates, constants and lower bounds have since changed. Review and Lean verification of this revision are pending.

The [Lean project](../lean/) and [audit report](../lean/final-audit.md) in this repository accompany the [earlier barrier/scaling paper](../paper/linear-paulsen.pdf). The current manuscript describes the authors’ collaboration with AI systems in the note on its first page.
