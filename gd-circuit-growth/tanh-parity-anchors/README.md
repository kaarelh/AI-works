# Gradient descent learns parity from two informative examples in the input law

[Paper](paper.pdf) · [LaTeX source](source/paper.tex) · [Parity theorem](source/direct.tex) · [Proof for unencoded bits](source/directproof.tex) · [Families of labels](source/profiles.tex)

Take an odd number $k$ of bits. With probability $1-1/k$ draw a uniform input. Otherwise choose one of the two unanimous inputs with equal probabilities. In both cases the label is the product of the bits. This training law is within $1/k$ of uniform in total variation.

Full-batch gradient descent on a two-layer tanh network learns this parity with polynomially many samples and steps. Its test error is small even on uniform inputs. The network has independent Gaussian initialization, mean-field output normalization, and a single constant learning rate for both layers throughout training. The loss is hinge loss. The learning rate is deliberately large.

## What the proof gives

- **Theorem 1** gives sufficient width of order $k\log k$ and sample size of order $k^8\log k$ for fixed accuracy and confidence. The sample bound holds at every larger width. It also covers parity on an unknown half of the coordinates with four special patterns, at larger polynomial cost.
- **Theorems 2 and 3** treat a redundant Boolean encoding. This version permits the same initial variance for each physical hidden weight and bias.
- **Theorem 7** gives exponentially many in $\sqrt{k}$ well-separated symmetric targets on the same input law as the first example. A periodic family also gives a stretched-exponential lower bound on the displacement needed by the initial linearization.

The first gradient creates saturated thresholds on the number of positive bits. Enough of them persist for the readout to fit every training margin. The proof controls the entire network's weighted displacement, its sensitivity to hidden preactivation perturbations, and its population hinge loss. In the parity example every initial affine Taylor predictor with only polynomial displacement has hinge loss bounded away from zero, even with access to the population.

The result relies on informative inputs, the parameterization and the step size. It leaves open what happens under training on uniform bits alone. The lower bound concerns hinge loss and permits no inference about signs at arbitrarily small margin.

## Reproduction

Run `./build.sh` with pdfLaTeX to rebuild the PDF. Run `python3 verification/check.py` for finite checks of the geometry, threshold identities and Fourier estimates. These checks complement the mathematical argument. This paper has no Lean formalization.
