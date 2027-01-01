# Proof reviews and reproducibility

[Reading guide](../) · [Build record and PDF digests](builds.json) · [Check script](check_collection.py)

These nine papers are mathematical research drafts. Additional AI agents reviewed the proofs and the assumptions used to pass from one manuscript to another. The papers have **no Lean formalizations or human peer reviews**. The scripts check individual calculations and the document builds. They do not verify the asymptotic theorems.

## Where to check the arguments

- [Two feature updates](../feedback/source/feedback.tex) computes the effect of using a matrix first in backpropagation and then in the forward pass. [Persistence](../feedback/source/persistence.tex) uses a small-interval condition. The [hidden triples proof](../hidden-triples/source/curve.tex) verifies it for tanh, and the [two freezing experiments](../hidden-triples/source/freeze.tex) have separate arguments. The approximation step also uses the [earlier hidden triples analysis](../../single-rate/fan-in-gates/).
- [The Gaussian comparison](../overlap-fluctuations/source/test.tex) retains random fluctuations when both layers change on the same step. In the [one-dimensional criterion](../scalar-law/), check the [covariance cancellation](../scalar-law/source/covariance.tex), [Gaussian interpolation](../scalar-law/source/scores.tex), [approximation by a readout](../scalar-law/source/approximation.tex) and [extension of the deadline](../scalar-law/source/longer.tex). Two inputs to this proof are [the noisy scalar lower bound](../linear-margin/source/noise.tex) and [the estimate for reusing data](../weak-vote/source/delete.tex).
- [Direct training of fan-in weights](../direct-weights/) first treats tanh at shorter times. [Escape from the zero predictor](../direct-weights/source/escape.tex) and [weak signals](../direct-weights/source/small.tex) are needed to extend the result to all targets at polynomial elapsed times. The [last section](../direct-weights/source/wide.tex) explains which estimates change when the width approaches the input dimension.
- [The Fourier cutoff with small middle weights](../joint-cutoff/) uses a [matrix product](../joint-cutoff/source/product.tex) to describe the transition time. [The version at fan-in variance](../sine-cutoff/) uses [a different speed estimate](../sine-cutoff/source/flow.tex) and controls [fluctuations in the activation derivatives](../sine-cutoff/source/masks.tex).

## Reproducing the checks

Use a checkout of AI-works containing both `gd-circuit-growth` and `neural-network-generalization`. From `gd-circuit-growth/comparable-width` run

```sh
python3 verification/check_collection.py --rebuild --examples
```

The default check verifies the inventory, links from the guides and SHA-256 hashes of the PDFs. With `--rebuild` the script runs each `build.sh` in isolation using the [repository utilities](../../../neural-network-generalization/verify_collection.py), then compares extracted PDF text. Each build script checks the final LaTeX log for warnings, including unresolved references and overfull boxes. The build requires Bash, pdfLaTeX and Poppler. PDF timestamps may change across builds.

The `--examples` option reruns all recorded Python calculations with a single OpenBLAS thread. They include finite differences, Gaussian moment and kernel calculations, an integer enclosure of the tanh constants, agreement of spectral formulas with direct iteration and checks on small Boolean examples. The scripts use NumPy 2.3.5 and SciPy 1.17.0 where needed. Floating-point output can differ across environments.
