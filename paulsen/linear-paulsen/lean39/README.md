# The linear Paulsen bound in Lean 4

This directory contains the Lean proofs of all five theorems in [*A variational proof of the linear Paulsen bound*](../paper-projection/linear-paulsen-projection.pdf) by Hugo Eberhard and Kaarel Hänni. The [proof map](CORRESPONDENCE.md) follows the argument section by section, including all eleven claims.

## Theorem statements

Each link opens the hypotheses and conclusion in Lean. The two parts of Theorem 1.3 have separate statements.

| Theorem | Result | Lean statements |
| --- | --- | --- |
| 1.1 | Equal norms, $39\varepsilon d$ | [Real](Paulsen/Dec23/Printed.lean#L19-L27) · [Complex](Paulsen/Dec23/Printed.lean#L89-L97) |
| 1.2 | Prescribed squared row norms, $(16/\eta+7)\varepsilon d$ | [Real](Paulsen/Dec23/Printed.lean#L37-L46) · [Complex](Paulsen/Dec23/Printed.lean#L106-L115) |
| 1.3 | Lower bound for prescribed squared row norms | [Real](Paulsen/Dec23/StatementCheck.lean#L57-L68) · [Complex](Paulsen/Dec23/StatementCheck.lean#L158-L169) |
| 1.3 | Equal-norm lower bounds, including $d=1$ | [Real](Paulsen/Dec23/Printed.lean#L56-L63) · [Complex](Paulsen/Dec23/Printed.lean#L124-L131) |
| 2.1 | From projections to frames, $(2C+5)\varepsilon d$ | [Real](Paulsen/Dec23/Printed.lean#L68-L78) · [Complex](Paulsen/Dec23/Printed.lean#L136-L146) |
| 3.1 | Prescribed diagonal, $(16/\eta)\sqrt{dH(P_0)}$ | [Real](Paulsen/Dec23/StatementCheck.lean#L107-L114) · [Complex](Paulsen/Dec23/StatementCheck.lean#L207-L214) |

The bounds are on **squared Frobenius distance**. Here $\eta=1-\max_i a_i$. For the [integer-sum corollary of Theorem 1.3](Paulsen/Dec23/Sharpness.lean#L131-L147), the proof gives the range $0<\varepsilon\le\eta$.

Appendix A proves [Claim 2.3](Paulsen/Dec23/PrintedReduction.lean#L121-L126) on Parseval normalization and [Claim 2.4](Paulsen/Dec23/PrintedReduction.lean#L131-L137) on the two minima. Both statements use `RCLike` for a single proof over $\mathbb R$ and $\mathbb C$. The [appendix proof map](CORRESPONDENCE.md#section-2-and-appendix-a) links to the individual calculations.

## Verification

With [elan](https://github.com/leanprover/elan) installed, run these commands from this directory.

```sh
lake exe cache get
lake build
```

The [recorded build](verification/serial-build.txt) used [Lean 4.32.0](lean-toolchain) with its standard kernel and [mathlib v4.32.0](lake-manifest.json). The [audit](verification/results.txt) checks the statements, the proof dependencies and the axioms used. The only axiom dependencies are `propext`, `Classical.choice` and `Quot.sound`.

<details>
<summary>Reproduce the audit with a single worker</summary>

After `lake exe cache get`, run the following in Bash with Python 3 on macOS or Linux.

```bash
set -eo pipefail
paper=../paper-projection/linear-paulsen-projection.tex
shasum -a 256 -c verification/SHA256SUMS
python3 verification/preflight.py --cache-root . --source "$paper"
python3 verification/check_serial.py --build --build-dir .lake/recheck 2>&1 | tee .lake/recheck.log
python3 verification/check_results.py --source "$paper" .lake/recheck.log
```

If the macOS memory check pauses the build, rerun the build command with `--resume` and `tee -a`, then run the last command. The check uses Lean’s standard kernel and the compiled dependencies from the mathlib cache.

</details>

OpenAI Codex produced the formalization. The software in this directory is licensed under [Apache 2.0](LICENSE).
