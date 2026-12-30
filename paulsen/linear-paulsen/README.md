# A linear bound for the Paulsen problem

Start with [A variational proof of the linear Paulsen bound](paper-projection/linear-paulsen-projection.pdf) by Hugo Eberhard and Kaarel Hänni ([LaTeX](paper-projection/linear-paulsen-projection.tex), [revision notes](paper-projection/README.md)). The paper gives a squared distance bound of $39\varepsilon d$ for real and complex frames, extends the argument to prescribed row norms and proves lower bounds.

**[Lean 4 verification of the variational proof](lean37/README.md)** · [Real statements](lean37/Paulsen/Dec23/StatementCheck.lean#L20-L108) · [Complex statements](lean37/Paulsen/Dec23/StatementCheck.lean#L117-L202) · [Theorem map](lean37/CORRESPONDENCE.md) · [Audit](lean37/verification/audit.txt)

The Lean development covers the five theorems of the [23 December 2026 manuscript](https://github.com/kaarelh/AI-works/blob/4b03ad8f1e30b4734fc8ed2d409de3aeb0b52d8f/paulsen/linear-paulsen/paper-projection/linear-paulsen-projection.pdf). It uses a sharper normalization estimate and gives $37\varepsilon d$. The [revision notes](paper-projection/README.md#review-and-formalization) explain which lower bounds the current manuscript adds.

## Earlier barrier/scaling proof

The [earlier barrier/scaling paper](paper/linear-paulsen.pdf) by Astra, Claude, Hugo Eberhard and Kaarel Hänni remains available with its matching Lean development. The formalization claims and build instructions below refer to that earlier proof.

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

## Reproduce the older formalisation

Install Lean through elan, then run from `lean/`:

```sh
lake exe cache get
lake build
```

The project pins Lean 4.32.0 and mathlib v4.32.0. The first command downloads the dependency caches; they are not included in this folder.
