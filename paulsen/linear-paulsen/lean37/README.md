# The linear Paulsen bound in Lean 4

**[Real statements](Paulsen/Dec23/Printed.lean#L19-L79) · [Complex statements](Paulsen/Dec23/Printed.lean#L89-L147) · [Theorem and proof map](CORRESPONDENCE.md) · [Types printed by Lean](verification/audit.txt#L2-L195) · [Revision checked](#which-proof-was-checked)**

For $0<d<n$ and $\varepsilon>0$, every $\varepsilon$-nearly Parseval, $\varepsilon$-nearly equal-norm frame $X$ over $\mathbb R$ or $\mathbb C$ admits an equal-norm Parseval frame $W$ with

$$
F(X)\le\lVert W-X\rVert_F^2\le39\varepsilon d.
$$

This is [Theorem 1.1 in the paper](../paper-projection/linear-paulsen-projection.pdf). The distance is the full, unnormalized squared Frobenius distance.

## Where to check the statements

The links below give each theorem's hypotheses and conclusion. The prescribed part of Theorem 1.3 and all of Theorem 3.1 are in `StatementCheck.lean`. The remaining statements are in `Printed.lean`.

| Theorem | Statement in the paper | Real signature | Complex signature |
| --- | --- | --- | --- |
| 1.1 | Equal norms, $39\varepsilon d$ | [`real_theorem_1_1`](Paulsen/Dec23/Printed.lean#L19-L27) | [`complex_theorem_1_1`](Paulsen/Dec23/Printed.lean#L89-L97) |
| 1.2 | Prescribed targets, $(16/\eta+7)\varepsilon d$ | [`real_theorem_1_2`](Paulsen/Dec23/Printed.lean#L37-L46) | [`complex_theorem_1_2`](Paulsen/Dec23/Printed.lean#L106-L115) |
| 1.3 | Prescribed lower bound, including integral sums | [`real_theorem_1_3`](Paulsen/Dec23/StatementCheck.lean#L57-L68) | [`complex_theorem_1_3`](Paulsen/Dec23/StatementCheck.lean#L158-L169) |
| 1.3 | Equal-norm lower bound, including $d=1$ | [`real_theorem_1_3_equal`](Paulsen/Dec23/Printed.lean#L56-L63) | [`complex_theorem_1_3_equal`](Paulsen/Dec23/Printed.lean#L124-L131) |
| 2.1 | Projection reduction, $(2C+5)\varepsilon d$ | [`real_theorem_2_1`](Paulsen/Dec23/Printed.lean#L68-L78) | [`complex_theorem_2_1`](Paulsen/Dec23/Printed.lean#L136-L146) |
| 3.1 | Arbitrary projection, $(16/\eta)\sqrt{dH}$ | [`real_theorem_3_1`](Paulsen/Dec23/StatementCheck.lean#L107-L114) | [`complex_theorem_3_1`](Paulsen/Dec23/StatementCheck.lean#L207-L214) |

In the input-frame signatures, `X.rank = d` expresses spanning. The two positive semidefinite differences say $(1-\varepsilon)I\preceq X^*X\preceq(1+\varepsilon)I$. Nearness to target $a$ means $(1-\varepsilon)a_i\le\lVert X_{i,\bullet}\rVert^2\le(1+\varepsilon)a_i$ for each row, with $a_i=d/n$ in the equal-norm case. The real signatures use transpose and squares. The complex ones use adjoints and absolute squares. [The minima](Paulsen/Dec23/Minima.lean#L16-L29) $F_a,G_a$ are over exact Parseval frames and rank-$d$ orthogonal projections with the prescribed squared row lengths and diagonal respectively. [Both minima are attained](Paulsen/Dec23/Reduction.lean#L45-L52).

### Prescribed targets and the projection argument

* **1.2.** For $0<d<n$, $\varepsilon>0$, $0\le a_i<1$ and $\sum_i a_i=d$, put $\eta=1-\max_i a_i$. An input frame satisfying the two nearness conditions admits a Parseval $W$ of exact squared row lengths $a_i$ with $F_a(X)\le\lVert W-X\rVert_F^2\le(16/\eta+7)\varepsilon d$. Zero targets are included.
* **2.1.** The target range is $[0,1)$. Fix $0<d<n$, $\sum_i a_i=d$ and $C>0$. Suppose $G_a(P)\le C\delta d$ for every $\delta>0$ and every rank-$d$ orthogonal projection with $(1-\delta)a_i\le P_{ii}\le(1+\delta)a_i$. Then $F_a(X)\le(2C+5)\varepsilon d$ for every $\varepsilon>0$ and input frame satisfying the two nearness conditions.
* **3.1.** For $0<d<n$, $0\le a_i<1$ of sum $d$ and any rank-$d$ orthogonal projection $P$, there is a rank-$d$ orthogonal projection $R$ with diagonal $a$ and $G_a(P)\le\lVert R-P\rVert_F^2\le (16/\eta)\sqrt{dH(P)}$, where $H(P)=\sum_i(\sqrt{P_{ii}}-\sqrt{a_i})^2$. No closeness assumption on $P$ is required.

### Theorem 1.3 and the small-error qualification

For $0<d<n$ and **$0<\varepsilon\le1$**, choose $0\le a_i<1$ of sum $d$. Take $S$ to be the first $n_1$ rows for any $1\le n_1<n$, or [any subset of that size](Paulsen/Dec23/Sharpness.lean#L93-L104). Put $z=\sum_{i\in S}a_i$ and $r=z-\lfloor z\rfloor$. Define

$$
\Delta=\min\left\{\sum_{i\notin S}\varepsilon a_i,\ \sum_{i\in S}\min\{\varepsilon a_i,1-a_i\}\right\}.
$$

There exists a Parseval $U$ near $a$ with $F_a(U)\ge(\sqrt{r+\Delta}-\sqrt r)^2/2$. For integral $z$ this gives $F_a(U)\ge\Delta/2$ throughout the stated error range. [Both endpoints](Paulsen/Dec23/Sharpness.lean#L107-L119) $z=0,d$ have $r=\Delta=0$.

For equal norms, a nearly equal-norm Parseval example exists with the following lower bound for every $0<\varepsilon\le1$.

| Case | Lower bound on $F(U)$ |
| --- | --- |
| $\gcd(d,n)>1$ | $\min(\varepsilon d,n-d)/6$ |
| $\gcd(d,n)=1$ and $d\ge2$ | $\min(n\varepsilon^2d,\varepsilon d,n-d)/96$ |
| $d=1$ and $n>1$ | $\varepsilon^2/6$ |

The [one-column construction](Paulsen/Dec23/OneColumn.lean#L62-L164) has $\lfloor n/2\rfloor$ entries of each size $\sqrt{(1+\varepsilon)/n}$ and $\sqrt{(1-\varepsilon)/n}$, plus $1/\sqrt n$ when $n$ is odd. [`oneColumn_exact`](Paulsen/Dec23/OneColumn.lean#L129-L137) computes the minimum over all real signs or complex phases.

**The uncapped integer-sum corollary requires sufficiently small error.** If $z$ is an integer, [`integer_lower`](Paulsen/Dec23/Sharpness.lean#L131-L149) gives a threshold $\delta>0$ such that for every $0<\varepsilon\le\delta$ there is a witness with $F_a(U)\ge(\varepsilon/2)\min(z,d-z)$. The proof takes $\delta=\eta$, which suffices for [`transfer_small`](Paulsen/Dec23/Sharpness.lean#L121-L129) to give $\Delta=\varepsilon\min(z,d-z)$. See also the [fixed-dimension corollaries](Paulsen/Dec23/Corollaries.lean#L22-L47) and the [common real and complex witness](Paulsen/Dec23/RealWitness.lean#L26-L35).

## Which proof was checked?

This release accompanies Hugo Eberhard and Kaarel Hänni's [*A variational proof of the linear Paulsen bound*](../paper-projection/linear-paulsen-projection.pdf), dated December 24, 2026. The [December 30 source](../paper-projection/linear-paulsen-projection.tex) contains five theorems and eleven numbered claims. The [theorem map](CORRESPONDENCE.md) describes their proofs, the sampling estimates and the finite-dimensional Hilbert space versions.

In Appendix A the paper chooses right singular coordinates. Lean carries out the same change of basis and returns the resulting Parseval frame to the original coordinates. The [comparison for Claims 2.3 and 2.4](CORRESPONDENCE.md#section-2-the-appendix-and-the-frame-deductions) explains the distance estimates in both bases.

| Step | Lean proof | Bound |
| --- | --- | --- |
| Claim 2.3 | [`normalize_three`](Paulsen/Dec23/Polar.lean#L94) | $3\varepsilon d$ |
| Theorem 2.1 | [`Printed.projections_to_frames`](Paulsen/Dec23/PrintedReduction.lean#L70) | $(2C+5)\varepsilon d$ |
| Theorem 1.2 | [`Printed.prescribed_frame_bound`](Paulsen/Dec23/PrintedReduction.lean#L111) | $(16/\eta+7)\varepsilon d$ |
| Theorem 1.1 | [`Printed.frame_bound`](Paulsen/Dec23/PrintedReduction.lean#L84) | $39\varepsilon d$ |

OpenAI Codex produced the Lean formalization, verification scripts and this correspondence with the paper. Some lemmas were adapted from an earlier variational formalization and rechecked here. The [source comparison](verification/provenance.tsv) records matching filenames and reference hashes, including 14 modules changed only by namespace substitution. The separate [barrier/scaling project](../lean/) supplies no imports to this proof.

## Compiler, kernel and libraries

| Component | Used for this verification |
| --- | --- |
| Lean | [Lean 4.32.0](lean-toolchain), release build for `arm64-apple-darwin24.6.0`, commit [`8c9756b28d64dab099da31a4c09229a9e6a2ef35`](https://github.com/leanprover/lean4/commit/8c9756b28d64dab099da31a4c09229a9e6a2ef35) |
| Kernel | The standard [Lean 4 kernel](https://github.com/leanprover/lean4/tree/8c9756b28d64dab099da31a4c09229a9e6a2ef35/src/kernel) in that executable checked the local declarations during compilation. The serial driver invoked `lean -j 1 -DElab.async=false -o …` with `LEAN_NUM_THREADS=1`. |
| Libraries | Lean's bundled libraries and [mathlib v4.32.0](https://github.com/leanprover-community/mathlib4/commit/81a5d257c8e410db227a6665ed08f64fea08e997) at `81a5d257c8e410db227a6665ed08f64fea08e997`. [lake-manifest.json](lake-manifest.json) pins mathlib, Batteries, Qq, aesop, ProofWidgets, importGraph, LeanSearchClient, plausible and Cli. [Preflight output](verification/preflight.txt) lists the exact revisions and direct imports. |
| Build | The toolchain includes Lake `5.0.0-src+8c9756b`. The [recorded run](verification/serial-build.txt) used the [Python serial driver](verification/check_serial.py) with prebuilt third-party dependencies and an empty directory for local objects. |

[Dec23Audit.lean](Dec23Audit.lean) imports the full contents of all 68 local modules, including private proof terms, and uses the public interfaces of third-party libraries. This keeps memory use down during inspection. The [results](verification/results.txt) and [full audit output](verification/audit.txt) record the following checks.

* **69 files compiled**, comprising 68 project modules and the audit driver. The sources contain 425 explicit theorems. Lean reported 884 local declarations, including 735 theorems when generated lemmas are counted.
* `Lean.collectAxioms` checked every local declaration in the imported modules. The only axiom dependencies were `propext`, `Classical.choice` and `Quot.sound`. Preflight checks for placeholders, local axioms, `native_decide` and other bypasses.
* The audit prints 20 matrix theorem types and 94 named axiom reports. It checks 642 required dependencies across the entry points. In particular, the upper bounds in the paper must use the normalization estimate in Claim 2.3 and the revised projection argument.

**Trust scope.** The check trusts the Lean distribution and imported dependency objects. It uses the standard kernel during compilation, without a separate kernel implementation or a rebuild of all dependency sources. The package checks the dependency revisions and tracked files. Matching the formal statements to the mathematical prose is a manual review. The audit makes no claim about later paper revisions, the historical references, the proposed algorithm or its running time.

## Reproduce the verification

Start in `lean37` with Git, Python 3, Bash and elan on macOS or Linux. The scripts read the two TeX files from Git by their exact blob IDs, recorded in [the verification log](verification/preflight.txt).

```bash
shasum -a 256 -c verification/SHA256SUMS
python3 verification/preflight.py --compare
python3 verification/check_results.py --compare
```

For a download without Git history, replace `--compare` in both commands with `--source ../paper-projection/linear-paulsen-projection.tex`. To compare the two versions, also pass `--previous-source /path/to/dec25.tex` with the [December 25 source](https://github.com/kaarelh/AI-works/blob/8320abef6a513f8a94c2871a0c52b5f60c23cea5/paulsen/linear-paulsen/paper-projection/linear-paulsen-projection.tex). The scripts verify the file contents in either mode. The Lean build itself needs no manuscript files.

For a fresh check use an empty build directory. The repository pins the Lean version in [lean-toolchain](lean-toolchain). Lake can populate the mathlib cache. With prebuilt dependencies you can skip that step and point `--cache-root` to the directory containing `.lake/packages`.

```bash
set -e -o pipefail
lean --version
lake exe cache get
python3 verification/preflight.py --cache-root . --compare
python3 verification/check_serial.py --build --cache-root . \
  --build-dir .lake/recheck 2>&1 | tee .lake/recheck.log
python3 verification/check_results.py --source ../paper-projection/linear-paulsen-projection.tex .lake/recheck.log
```

The driver uses a single worker. If the macOS memory guard pauses a run, add `--resume` to the build command and use `tee -a` to append to the same log. The driver validates source, import, manifest and toolchain stamps for completed modules and reruns the audit. The [serial log](verification/serial-build.txt) ends with `All modules and the axiom audit passed.`

## Licence

The software in `paulsen/linear-paulsen/lean37/` is released under the [Apache License, Version 2.0](LICENSE) (SPDX `Apache-2.0`). This licence applies only to this directory. The manuscript, the earlier proof project and the rest of the repository retain their existing terms.
