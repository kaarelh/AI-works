# Proof reviews and reproduction

[Reading guide](../) · [PDF digests and builds](builds.json) · [Check script](check_collection.py)

The seven manuscripts are mathematical research drafts. Separate AI agents checked the arguments, including the dependencies between papers. There is no Lean formalization or human peer review. The finite calculations below check specific identities and examples. They cannot certify an asymptotic theorem.

## What to check in the proofs

- The [matrix comparison](../projection/) is used by the four papers on tanh training with many examples. One proof review caught a gap in an earlier derivative estimate. A perturbation of a lower layer can propagate to many different neurons, so a bound on the sum of squared row norms alone did not give the required factor of the largest readout coordinate. The [replacement proof](../projection/source/masks.tex) retains the shared coordinates in a tensor, bounds the means by a two-input Gaussian recursion, and uses the cube Poincaré inequality for fluctuations. The reviewers checked the revised proof and its uses in [transporting derivatives](../projection/source/derivatives.tex). The [finite check](../projection/verification/check.py) expands the shared derivative on all 64 inputs of a six-bit example.
- For [arbitrary fixed depth](../all-depths/) the key estimates are the [inductive subtraction of earlier costs](../all-depths/source/induct.tex), [leading constants](../all-depths/source/sharp.tex) and [comparison to a mixed checkpoint with an optimized readout](../all-depths/source/conclude.tex). The checks cover differentiated identities at several depths. The [three-layer calculation](../continued-growth/source/unit.tex) separates the two slower clocks explicitly, and [its numerical example](../continued-growth/verification/check.txt) checks the successive coefficients. The [two-layer comparison](../two-layers/source/frozen.tex) analyzes training with a matrix frozen from the start.
- The [instability calculation](../stability/source/pulse.tex) needs second-order terms to determine whether every unstable direction recovers. The [integer enclosures](../stability/verification/constants.py) certify the tanh inequalities used in the subsequent argument. [Training the initial linearization](../stability/source/tangent.tex) is analyzed on both the same sample and the population.
- The [small-sample theorem](../too-few/source/paper.tex) uses a high Hermite component of the initial activation and a bound uniform over a ball of parameters. The [quadratic activation theorem](../quadratic/source/basin.tex) uses a gradient lower bound that allows exceptional rows. Both arguments are independent of the tanh trajectory comparison.

## Reproducing the checks

From `gd-circuit-growth/wide-fanin` in a checkout of AI-works, run

```sh
python3 verification/check_collection.py --examples --rebuild
```

The default checks cover the paper inventory, PDF hashes and local Markdown links. The `--examples` option reruns each Python check with a single OpenBLAS thread and compares its output to the recorded file. The `--rebuild` option uses the [repository build utilities](../../../neural-network-generalization/verify_collection.py) to build each paper in isolation and compare extracted PDF text. The build scripts check the final LaTeX log for unresolved references and typesetting warnings.

The builds use Bash, pdfLaTeX and Poppler. Numerical checks use NumPy and SciPy where needed. PDF timestamps and floating-point output can vary across environments.
