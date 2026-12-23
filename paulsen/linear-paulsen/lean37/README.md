# The linear Paulsen bound in Lean 4

**[Real statements](Paulsen/Dec23/StatementCheck.lean#L20-L108) · [Complex statements](Paulsen/Dec23/StatementCheck.lean#L117-L202) · [Theorem and proof map](CORRESPONDENCE.md) · [Types printed by Lean](verification/audit.txt#L2-L117) · [Paper](https://github.com/kaarelh/AI-works/blob/4b03ad8f1e30b4734fc8ed2d409de3aeb0b52d8f/paulsen/linear-paulsen/paper-projection/linear-paulsen-projection.pdf)**

[Theorem 1.1 over the reals](Paulsen/Dec23/StatementCheck.lean#L20-L28) and [over the complex numbers](Paulsen/Dec23/StatementCheck.lean#L117-L125) give the bound **$37\varepsilon d$**. For every $1\le d\le n$ and $\varepsilon>0$, an $\varepsilon$-nearly Parseval, $\varepsilon$-nearly equal-norm frame $X$ admits an equal-norm Parseval frame $W$ with

$$
F(X)\le \lVert W-X\rVert_F^2\le 37\varepsilon d.
$$

Here $F(X)$ is the minimum over all such exact frames. The distance is the **full, unnormalized squared Frobenius distance**.

## Where to check the statements

Each link highlights a signature that compiled, including its hypotheses and conclusion. All names are in `Paulsen.Dec23`. Theorem 1.3 has separate prescribed and equal-norm statements in each field.

| Paper | Result | Real signature | Complex signature |
| --- | --- | --- | --- |
| 1.1 | Equal-norm upper bound | [`real_theorem_1_1`](Paulsen/Dec23/StatementCheck.lean#L20-L28) | [`complex_theorem_1_1`](Paulsen/Dec23/StatementCheck.lean#L117-L125) |
| 1.2 | Prescribed squared row lengths | [`real_theorem_1_2`](Paulsen/Dec23/StatementCheck.lean#L38-L47) | [`complex_theorem_1_2`](Paulsen/Dec23/StatementCheck.lean#L134-L143) |
| 1.3 | Lower bound for every admissible subset | [`real_theorem_1_3`](Paulsen/Dec23/StatementCheck.lean#L57-L66) | [`complex_theorem_1_3`](Paulsen/Dec23/StatementCheck.lean#L152-L161) |
| 1.3 | Equal-norm lower bounds, both gcd cases | [`real_theorem_1_3_equal`](Paulsen/Dec23/StatementCheck.lean#L71-L77) | [`complex_theorem_1_3_equal`](Paulsen/Dec23/StatementCheck.lean#L166-L172) |
| 2.1 | Conditional reduction from projections to frames | [`real_theorem_2_1`](Paulsen/Dec23/StatementCheck.lean#L82-L93) | [`complex_theorem_2_1`](Paulsen/Dec23/StatementCheck.lean#L177-L188) |
| 3.1 | Variational bound for arbitrary projections | [`real_theorem_3_1`](Paulsen/Dec23/StatementCheck.lean#L101-L108) | [`complex_theorem_3_1`](Paulsen/Dec23/StatementCheck.lean#L195-L202) |

In the input-frame signatures, `X.rank = d` expresses spanning. The two positive semidefinite differences say $(1-\varepsilon)I\preceq X^*X\preceq(1+\varepsilon)I$. Nearness to target $a$ means $(1-\varepsilon)a_i\le\lVert X_{i,\bullet}\rVert^2\le(1+\varepsilon)a_i$ for each row, with $a_i=d/n$ in the equal-norm case. The real signatures use transpose and squares. The complex ones use adjoints and absolute squares. [The minima](Paulsen/Dec23/Minima.lean#L16-L29) $F_a,G_a$ are over exact Parseval frames and rank-$d$ orthogonal projections with the prescribed squared row lengths and diagonal respectively. [Both minima are attained](Paulsen/Dec23/Reduction.lean#L45-L52).

### Prescribed targets and the projection argument

* **1.2.** For $1\le d\le n$, $\varepsilon>0$, $0\le a_i<1$ and $\sum_i a_i=d$, put $\eta=1-\max_i a_i$. An input frame satisfying the two nearness conditions admits a Parseval $W$ of exact squared row lengths $a_i$ with $F_a(X)\le\lVert W-X\rVert_F^2\le(16/\eta+5)\varepsilon d$. Zero targets are included.
* **2.1.** The target range here is $[0,1]$, including one. Fix $1\le d\le n$, $\sum_i a_i=d$ and $C>0$. Suppose $G_a(P)\le C\delta d$ for every $\delta>0$ and every rank-$d$ orthogonal projection with $(1-\delta)a_i\le P_{ii}\le(1+\delta)a_i$. Then $F_a(X)\le(2C+3)\varepsilon d$ for every $\varepsilon>0$ and input frame satisfying the two nearness conditions.
* **3.1.** For $n>0$, $0\le a_i<1$ of sum $d$ and any rank-$d$ orthogonal projection $P$, there is a rank-$d$ orthogonal projection $R$ with diagonal $a$ and $G_a(P)\le\lVert R-P\rVert_F^2\le (16/\eta)\sqrt{dH(P)}$, where $H(P)=\sum_i(\sqrt{P_{ii}}-\sqrt{a_i})^2$. No closeness assumption on $P$ is required.

### The two ranges in Theorem 1.3

For **$0<\varepsilon\le1$**, choose $0\le a_i<1$ of sum $d$ and a subset $S$ with $0<z=\sum_{i\in S}a_i<d$. Set $b=z-\lfloor z\rfloor$ and

$$
t=\min\left\{\varepsilon(d-z),\ \sum_{i\in S}\min\{\varepsilon a_i,1-a_i\}\right\}.
$$

There exists a Parseval $U$ near $a$ with $F_a(U)\ge(\sqrt{b+t}-\sqrt b)^2/2\ge t^2/(8(b+t))$. In the equal-norm case $2\le d<n$, the same error range gives examples with $F(U)\ge\min(\varepsilon d,n-d)/6$ when $\gcd(d,n)>1$, and $F(U)\ge\min(n\varepsilon^2d,\varepsilon d,n-d)/96$ when $\gcd(d,n)=1$.

**The integer-mass corollary requires sufficiently small error.** If $z$ is an integer, [`integer_lower`](Paulsen/Dec23/Sharpness.lean#L69-L83) gives a threshold $\delta>0$ such that for every $0<\varepsilon\le\delta$ there is a witness with $F_a(U)\ge(\varepsilon/2)\min(z,d-z)$. The proof takes $\delta=\eta$, which suffices for [`transfer_small`](Paulsen/Dec23/Sharpness.lean#L59-L67) to give $t=\varepsilon\min(z,d-z)$. See also the [fixed-dimension corollaries](Paulsen/Dec23/Corollaries.lean#L22-L47) and the [common real and complex witness](Paulsen/Dec23/RealWitness.lean#L26-L35).

## Which proof was checked?

The reference is the **23 December 2026** snapshot of *A variational proof of the real linear Paulsen bound* by Hugo Eberhard and Kaarel Hänni. The title page says 13 December. These links pin the exact inputs even if the manuscript branch moves.

| Input | Git object |
| --- | --- |
| [Public manuscript commit](https://github.com/kaarelh/AI-works/commit/4b03ad8f1e30b4734fc8ed2d409de3aeb0b52d8f) | `4b03ad8f1e30b4734fc8ed2d409de3aeb0b52d8f` |
| [TeX](https://github.com/kaarelh/AI-works/blob/4b03ad8f1e30b4734fc8ed2d409de3aeb0b52d8f/paulsen/linear-paulsen/paper-projection/linear-paulsen-projection.tex) | `260917bc63bf0773aa75845ad44f770f6803fcdf` |
| [16-page PDF](https://github.com/kaarelh/AI-works/blob/4b03ad8f1e30b4734fc8ed2d409de3aeb0b52d8f/paulsen/linear-paulsen/paper-projection/linear-paulsen-projection.pdf) | `1f3e8836bc758f225fd0910c5643084733ea1145` |

The [proof map](CORRESPONDENCE.md) covers the five theorems, eleven numbered claims, Appendix A and the finite-dimensional family variants. The upper bound follows the fourth-root tangent, plane rotations, gradient and sampling bounds, pairwise linear estimate, three-term overlap estimate and strict second-derivative contradiction. The lower bound uses the block rotations in Section 5.

Three details matter when comparing Lean with the frozen manuscript. The [formal proof of Claim 2.5](Paulsen/Dec23/RankReduction.lean#L79) handles $d=n$ before rescaling by $n-d$. The [deduction in Section 3.1](Paulsen/Dec23/Prescribed.lean#L50-L89) treats zero target entries before cancellation and separates $\delta\ge2$. In [Section 4.1](Paulsen/Dec23/SamplingMoments.lean#L64-L97) the deficit coefficient vanishes outside its support, including at a unit diagonal entry. These choices leave the numerical bounds unchanged.

OpenAI Codex produced the Lean formalization, verification scripts and this correspondence with the paper. Some lemmas were adapted from an earlier variational formalization and rechecked here. The [source comparison](verification/provenance.tsv) records matching filenames and reference hashes, including 14 modules changed only by namespace substitution. The separate [barrier/scaling project](../lean/) supplies no imports to this proof.

## Compiler, kernel and libraries

| Component | Used for this verification |
| --- | --- |
| Lean | [Lean 4.32.0](lean-toolchain), release build for `arm64-apple-darwin24.6.0`, commit [`8c9756b28d64dab099da31a4c09229a9e6a2ef35`](https://github.com/leanprover/lean4/commit/8c9756b28d64dab099da31a4c09229a9e6a2ef35) |
| Kernel | The standard [Lean 4 kernel](https://github.com/leanprover/lean4/tree/8c9756b28d64dab099da31a4c09229a9e6a2ef35/src/kernel) in that executable checked the local declarations during compilation. The serial driver invoked `lean -j 1 -DElab.async=false -o …` with `LEAN_NUM_THREADS=1`. |
| Libraries | Lean's bundled libraries and [mathlib v4.32.0](https://github.com/leanprover-community/mathlib4/commit/81a5d257c8e410db227a6665ed08f64fea08e997) at `81a5d257c8e410db227a6665ed08f64fea08e997`. [lake-manifest.json](lake-manifest.json) pins mathlib, Batteries, Qq, aesop, ProofWidgets, importGraph, LeanSearchClient, plausible and Cli. [Preflight output](verification/preflight.txt) lists the exact revisions and direct imports. |
| Build | The toolchain includes Lake `5.0.0-src+8c9756b`. The [recorded run](verification/serial-build.txt) used the [Python serial driver](verification/check_serial.py) with prebuilt third-party dependencies and an empty directory for local objects. |

[Dec23Audit.lean](Dec23Audit.lean) checks the imported project modules. The [results](verification/results.txt) and [full audit output](verification/audit.txt) record the following checks.

* **64 files compiled**, comprising 63 project modules and the audit driver. The sources contain 368 explicit theorems. Lean reported 806 local declarations, including 652 theorems when generated lemmas are counted.
* `Lean.collectAxioms` checked all 806 declarations. The only axiom dependencies were `propext`, `Classical.choice` and `Quot.sound`. There were no local axioms or dependencies on `sorryAx`. [Preflight](verification/preflight.py) also scans the source for `sorry`, `admit`, `native_decide` and other bypasses.
* The audit prints 12 matrix theorem types and 47 named axiom reports. It rejects imports from other Paulsen projects. Traversing the local types and proof terms found all 186 required dependencies across the twelve signatures.

**Trust scope.** The check trusts the Lean distribution and imported dependency objects. It uses the standard kernel during compilation, without a separate kernel implementation or a rebuild of all dependency sources. The package checks the dependency revisions and tracked files. Matching the formal statements to the mathematical prose is a manual review. The audit makes no claim about later paper revisions, the historical references, the proposed algorithm or its running time.

## Reproduce the verification

Start with Git, Bash, Python 3 and [elan](https://github.com/leanprover/elan) on macOS or Linux. The following commands select the commit that first added this package to the publication branch. This keeps the original manuscript beside the code even if a later commit changes it.

```bash
git clone --sparse --filter=blob:none --single-branch --branch codex/paulsen-manuscript-2026-12-06 \
  https://github.com/kaarelh/AI-works.git
cd AI-works
release=$(git log --first-parent --diff-filter=A --format=%H -- \
  paulsen/linear-paulsen/lean37/Dec23Audit.lean | tail -n 1)
git switch --detach "$release"
git sparse-checkout set paulsen/linear-paulsen/lean37 paulsen/linear-paulsen/paper-projection
cd paulsen/linear-paulsen/lean37
```

First verify the [checksums](verification/SHA256SUMS), the two manuscript blobs and the stored results. On systems with `sha256sum`, `sha256sum -c verification/SHA256SUMS` also works.

```bash
shasum -a 256 -c verification/SHA256SUMS
python3 verification/preflight.py
python3 verification/check_results.py
```

For a fresh build, let elan select the version in `lean-toolchain` and Lake obtain the pinned packages and mathlib cache. Then run the same single-worker check as the recorded run. The build directory below should be new.

```bash
set -e -o pipefail
lean --version
lake exe cache get
python3 verification/preflight.py --cache-root .
python3 verification/check_serial.py --build --cache-root . \
  --build-dir .lake/serial 2>&1 | tee .lake/serial.log
python3 verification/check_results.py .lake/serial.log
```

The recorded build resumed after a macOS memory pause. Each module has exactly one successful check in the log. The last command checks the new log. Success ends with `All modules and the axiom audit passed.` in the build log. If the macOS memory guard pauses a run, add `--resume` to the build command and use `tee -a` to append to that log. The driver validates the completed module stamps and reruns the audit. For an existing installation of these dependencies, `preflight.py` and `check_serial.py` accept `--cache-root` pointing to the project containing `.lake/packages`.

## Licence

The software in `paulsen/linear-paulsen/lean37/` is released under the [Apache License, Version 2.0](LICENSE) (SPDX `Apache-2.0`). This licence applies only to this directory. The manuscript, the earlier proof project and the rest of the repository retain their existing terms.
