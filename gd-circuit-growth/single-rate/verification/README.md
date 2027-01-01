# Proof and reproduction notes

[Reading guide](../README.md) · [Build record and PDF digests](builds.json) · [Check script](check_collection.py)

These 54 manuscripts are mathematical research drafts. Several are closely related or supply lemmas for another manuscript. Reviews by additional AI agents checked the arguments. **There is no Lean formalization or human peer review of these drafts.** The proofs in the papers are the basis for the claims.

## What to inspect in the main characterization

[Which Boolean rules can a deep Gaussian network learn?](../plain-gaussian/paper.pdf) uses actual fan-in variances throughout. The proof has several places where a simpler independence assumption would change the answer.

- [The training dynamics](../plain-gaussian/source/reduction.tex) preserve the same Gaussian readout in the starting error, backward signal and prediction on the learned signs. The proof uses a lower Jacobian estimate from [the bottleneck paper](../raw-bottleneck/source/saturation.tex).
- [The Gaussian argument](../plain-gaussian/source/gaussian.tex) controls quadratic scores even when the two test points give nearly coincident observations. [The high-degree bound](../plain-gaussian/source/differences.tex) contracts independent copies before integrating by parts. Estimating each bit separately would lose the cancellation.
- [The positive argument](../plain-gaussian/source/upper.tex) needs a single common random initial prediction in an approximation using one or two rows. The auxiliary lists are used only in the proof.
- [The frozen-layer comparison](../plain-gaussian/source/frozen.tex) retains the high-degree part of the initial prediction. [The upper width obstruction](../plain-gaussian/source/unbounded.tex) uses successive limits at fixed input dimension and deadline. Its counterexample allows superpolynomial width.
- [The finite checks](../plain-gaussian/verification/check.py) cover individual identities and a Monte Carlo calculation. They cannot establish the claimed asymptotic rates.

## Reproduction

Use a checkout containing both `gd-circuit-growth` and `neural-network-generalization`. From `gd-circuit-growth/single-rate` run any of the following.

```sh
python3 verification/check_collection.py
python3 verification/check_collection.py --rebuild
python3 verification/check_collection.py --examples
```

The default checks the paper inventory, guide entries, PDF hashes and local Markdown destinations. The build option rebuilds each PDF in isolation with its own `build.sh` and compares the text extracted by `pdftotext`. The [build record](builds.json) lists page counts, SHA-256 hashes of the saved PDFs and results of those comparisons. PDF timestamps can change even with identical text. The build checks require Bash, pdfLaTeX and Poppler. The script uses the repository's [collection utilities](../../../neural-network-generalization/verify_collection.py).

The examples option reruns the recorded calculations and compares standard output. The original checks used Python 3.12, NumPy 2.3.5, SciPy 1.17.0 and python-flint 0.9.0, with one OpenBLAS thread. Printed digits can depend on the platform. Most scripts are arithmetic or numerical spot checks. Some proofs also use certified inequalities.

- [The weighted vote](../learned-vote/verification/certify.py), [the three-layer contrast](../linear-signal/verification/certify.py) and [the odd-parity calculations](../odd-parity/) use Arb interval arithmetic.
- [The all-depth unit-gain calculation](../unit-linear/) uses [a separate script](../unit-linear/verification/verify.sh) with Python and C++17. The checks used x86-64 Linux and g++ with at least 64 significand bits in `long double`. The [quadrature argument](../unit-linear/source/quadrature.tex) explains the rounding and truncation bounds. Reproduction can take several minutes.
