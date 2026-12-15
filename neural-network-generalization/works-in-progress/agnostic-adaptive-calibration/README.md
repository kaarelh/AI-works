# Bayesian neural networks adapt to approximation error

[Paper](paper.pdf) · [LaTeX source](source/paper.tex) · [Build script](build.sh) · [Verification files](verification/)

One fixed Gaussian Bayesian network can compare its squared test loss with smaller approximating networks without knowing their width, coefficient bound, or risk. The observation variance is selected from empirical free energy. Prediction uses one ordinary posterior mean of the raw real output; there is no prior over architectures or mixture of predictors.

For a comparison network of risk `R` and implementation cost `A`, the main stronger-scale oracle is

`R + ~O(A R^(1−1/r) n^(−1/r) + A^r/n)`.

Here `r` is hidden depth for tanh with at least two hidden layers, and total affine depth for every globally Lipschitz activation, including ReLU, GELU, sigmoid and softplus. It applies to every finite learner width and every canonical Gaussian exponent `gamma >= 2`; one hidden layer permits every `gamma >= 1`. Shallow tanh has the sharper remainder `~O(sqrt(A R/n) + A/n)`.

A separate proof covers every `gamma >= 1` and every fixed globally Lipschitz activation, with a dimensional cost:

`R + ~O(A R^(1−1/r) n^(−2/[r(d+2)]) + A^r n^(−2/(d+2)))`.

The generic exponent is total affine depth, and tanh has a refinement stated in the paper. If both certificates apply, the learner selects the smaller one and still returns a single posterior. The parameter prior remains unchanged.

For a shallow ReLU teacher of path variation `P` on the unit ball, the original Gaussian prior gives the sharper sample count `~O((P^2+d+1)(R/epsilon^2+1/epsilon))` at every learner width above the teacher width and every `gamma >= 1`.

The comparison classes otherwise include coefficient bounds. The input law and bounded label noise are arbitrary. A separate appendix extends the raw-output Gaussian bounds to labels with a known sub-Gaussian tail scale, including Gaussian noise around a bounded conditional mean, with only logarithmic changes. It retains the original weight prior and observations and makes the likelihood normalization explicit. These are statistical guarantees for exact Bayesian integration; computational efficiency and polynomial dependence on unrestricted depth are not claimed.

## Verification

Lean proofs cover the tanh and ReLU cases of Theorem 5.1, the every-exponent oracle in Theorem 11.2 and the oracle for globally Lipschitz activations. For the last of these, the formal proof uses a different explicit comparison cost with the same powers of the teacher resources up to logarithms. The [13 December audit](../../lean/review/main-theorem-audit-2026-12-13.md#adaptive-calibration) also covers both variance-hyperprior obstructions for the network posterior.

For Theorem B.1 the formalization separates the normalized network oracles, the sub-Gaussian transfer and the event identifying the two posteriors. The [transfer statement](../../lean/NeuralGeneralization/AgnosticAdaptiveSubgaussian.lean) now passes the observed labels divided by the normalization scale directly to the selector. The earlier version clipped them first. These samples agree on the event used in the proof. The [December 15 check](../../lean/NeuralGeneralization/RecheckAgnosticAudit.lean) covers this change and [continuity of the selected root](../../lean/NeuralGeneralization/RecheckRoot.lean) for continuous networks on the cube.

See the [proof correspondence](../../lean/review/agnostic-adaptive-free-energy-components.md) for the individual arguments and the [source provenance](verification/source-provenance.json) for the independently reviewed modules. Run `bash build.sh` to rebuild the PDF.
