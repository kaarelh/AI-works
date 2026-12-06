# A linear bound for the Paulsen problem

Hugo Eberhard, Kaarel Hänni, Astra, Claude.

Start with the current [short projection proof](paper-projection/linear-paulsen-projection.pdf) ([LaTeX](paper-projection/linear-paulsen-projection.tex)), revised 6 December 2026. It proves the real linear Paulsen bound by a variational argument directly on projections. **This new proof is not formalized in Lean.**

The [older barrier/scaling paper](paper/linear-paulsen.pdf) and its matching Lean development remain intact. The formalization claims and build instructions below refer to that older proof. See [revision notes](paper-projection/README.md) for review status and provenance.

- **paper-projection/**: current variational paper, source and revision notes.
- **paper/**: PDF, complete LaTeX sources and build instructions.
- **lean/**: complete Lean 4 project, pinned dependency manifest, build instructions, audit file and verification report.

The older paper proves that every real ε-nearly equal-norm Parseval frame of n vectors in ℝᵈ is within squared Frobenius distance Cεd of an equal-norm Parseval frame, where C is universal. It also proves the equivalent projection form, with bound Cnβ. The proof has four parts:

- **Static balancing.** A box-constrained log-determinant minimisation corrects the diagonal. It is controlled by the barrier constant (half-set hitting time) of the squared-Gram graph; a trace identity bounds the squared correction cost by half the total diagonal error.
- **Drifted moderate-row seed.** A Gaussian tangent perturbation with ordinary resolvent covariance `ρ(ρI+Ω)⁻¹` and a deterministic drift, used when d ≳ log n.
- **Many-row seed.** A row-tangent Gaussian with row renormalisation and a centred remainder estimate, used when n ≳ d².
- **Bounded rank.** The Hamilton–Moitra argument, used when d is bounded.

The Lean development formalises the paper statement by statement, with exactly the paper's constants. The principal results are `Paulsen.Paper.thm_main : Paulsen.SharpPaulsenBound` and `Paulsen.Paper.thm_projection : Paulsen.SharpProjectionBound`, both in [Assembly.lean](lean/Paulsen/Paper/Assembly.lean). The [audit report](lean/final-audit.md) records the build and the checks of statements, axioms and proof dependencies.

## Reproduce the older paper

From `paper/`, with a standard TeX Live installation:

```sh
pdflatex -interaction=nonstopmode -halt-on-error linear-paulsen.tex
pdflatex -interaction=nonstopmode -halt-on-error linear-paulsen.tex
pdflatex -interaction=nonstopmode -halt-on-error linear-paulsen.tex
```

## Reproduce the formalisation

Install Lean through elan, then run from `lean/`:

```sh
lake exe cache get
lake build
```

The project pins Lean 4.32.0 and mathlib v4.32.0. The first command downloads the dependency caches; they are not included in this folder.
