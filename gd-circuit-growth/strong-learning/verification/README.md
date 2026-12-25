# Proof checks for the strong learning papers

[Reading guide](../README.md) · [Rebuild results and SHA-256 digests](builds.json)

The thirteen manuscripts are mathematical research drafts. Additional AI agents reviewed the proofs. These checks do not confer human peer review or Lean verification.

## Scope of the mathematical reviews

- The [junta paper](../junta/) uses three accuracy conventions. The checks included the rare-set Fourier estimate, the qualitative low-degree argument, the finite comparison with the linearization, and the quantifiers for a single prescribed width. The width-dependent theorem is self-contained. The nonlinear extensions use the indicated theorems in [Fourier approximation](../critical-scale/).
- The [Fourier approximation](../critical-scale/) and [parity acceleration](../parity-speedup/) reviews included control of exceptional rows, uniformity over reused data, the time range of the affine prediction, the rate of arrival of parity features, and the response to perturbations in lower Fourier degrees. The comparison uses the same step and sample for the network and the linearization.
- For [one direction](../spectral/), [successive distinctions](../refinement/) and [monotone rules](../monotone/), the checks included the transfer to Gaussian reference neurons, the spectral and trigonometric criteria, recovery of Gaussian features from tanh derivatives, separation by analytic functions of the learning rates, and the analysis of the limiting error-function slopes. For [parity checks](../parity-checks/) the exact population trajectory and its finite-size consequences are distinguished.
- For the [threshold kernel](../threshold-kernel/), [symmetric rules](../symmetric/), [weak signals](../small-signals/), [Fourier tensor](../fourier-tensor/) and [direction classes](../gradient-classes/), the reviews included small-value estimates, saturation over many later updates, the distinction between common and layer-dependent rates, the reconstruction of Hamming levels and the treatment of ties. The symmetric paper uses the threshold kernel theorem. The direction paper uses the Fourier tensor theorem.
- The [local budget formula](../local-test/) was checked for strict failure events at the final iterate, infinite sets of requirements, the common schedule and the use of finite ensembles. The moment-matching argument concerns the specific bounded transforms of the parameters in that paper.

## Reproduction

In each paper directory, run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with Python 3, NumPy and SciPy. Compare the output with `verification/check.txt`. The scripts check specific finite calculations and do not establish the asymptotic bounds. The build record compares extracted PDF text after a clean rebuild, checks for unresolved references and typesetting warnings, and records the digest of the distributed PDF. Recompiled PDF bytes can differ because of embedded dates.
