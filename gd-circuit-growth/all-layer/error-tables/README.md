# Which Boolean targets can gradient descent learn? A test using one driven neuron

[Paper](paper.pdf) · [Statements](source/paper.tex) · [Separation proof](source/lds.tex) · [Integral test](source/volume.tex) · [Finite cutoff](source/cut.tex)

Consider a two-layer tanh network with independent Gaussian initialization. Both layers take polynomially many squared-loss gradient steps on one sample of uniform bits. We want small test error at every sufficiently large width and sample size. The paper gives two necessary and sufficient conditions on the target. Both are implicit. They can involve very high-dimensional integrals.

## What to test

Fix the training inputs. Propose an arbitrary table of errors, one number per example and step. Feed these numbers to a single Gaussian neuron as if they were the residuals used for its gradient updates. Record the neuron's outputs at every step. This experiment can be defined before specifying the training labels.

For the proposed errors to be real, averaging the response tables across neurons must give the labels minus the proposed errors. The same neuron contributes to every column. Treating the steps as independent would discard this constraint.

## Two meanings of high confidence

1. **Exponential confidence in width on typical samples.** Allow width to be at least the sample size times a polynomial in dimension and inverse accuracy. For every table ending in a poor fit, ask how much one must change the Gaussian initialization law to match the required average response. The cost is relative entropy. Learning succeeds exactly when this minimum cost is at least inverse polynomial on typical training samples, uniformly over bad tables. Equivalently a linear statistic separates every bad table from the set of low-cost averages. The proof gives a finite-width estimate and a converse by changing measure.
2. **Joint confidence over initialization and sample.** Require width and sample size to exceed polynomial thresholds independently, with logarithmic dependence inside the polynomial on inverse failure probability. Here the criterion integrates a transform of the single-neuron responses over tables ending in a poor fit. A triangular change of variables recovers the actual probabilities, up to accuracy slack and a small tail. The paper also gives a version for raw sign error using independent validation inputs.

Both tests retain a time coordinate for each update. They apply without an assumed bound on how much training amplifies perturbations. The two confidence requirements have different quantifiers, and the paper does not establish their equivalence.

Run `bash build.sh` with pdfLaTeX. Run `python3 verification/check.py` with NumPy for [finite checks](verification/check.py) of the response identity, Jacobian, entropy dual and characteristic functions. See the [recorded results](verification/check.txt).
