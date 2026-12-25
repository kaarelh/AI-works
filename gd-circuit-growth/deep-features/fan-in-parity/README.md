# Parity defeats full-batch training at Gaussian fan-in initialization

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Derivative bounds](source/derivatives.tex) · [Long-time comparison](source/comparison.tex) · [Initial kernels](source/kernel.tex) · [Sign prediction](source/sign.tex)

Take any $k$ of $d$ independent fair bits and use their product as the target. Let $R=\binom d k$. For a dense tanh network of any fixed hidden depth, consider the following range.

| Quantity | Range |
| --- | --- |
| Width $m$ | $d^{100}\le m\le R^{1/4}$ |
| Sample size $n$ | $n\ge m^{3/2}$ |
| Number of updates | At most $m^{1/100}$ |

**With high probability, throughout the run the test mean squared error is $1+o(1)$ and sign accuracy is $1/2+o(1)$.** For growing $k\le d/2$ this includes order $R^{3/8}$ examples and $R^{1/400}$ updates. The sample can be much smaller than the number of parameters with at least two hidden layers.

The hidden weights have the usual independent Gaussian initialization with variance equal to reciprocal fan-in. The output averages the last neurons with trainable Gaussian coefficients. Gradient descent trains all layers on one reused sample and squared loss. The common normalized rate may vary on a predetermined schedule below a depth-dependent constant.

The proof compares training to a reference run on the population with all labels set to zero. Signed permutations of the inputs control the correlation of parity with both first and second parameter derivatives along this reference run. The Hessian estimate prevents small gradient errors from growing too fast. For signs, we also show that the small reference predictions retain enough random variation to keep approximation errors from changing many signs.

The lower bound concerns a range of large sample sizes. It leaves open what happens with fewer examples, larger widths and larger rates. It also applies to targets whose Fourier mass is sufficiently spread among levels with many subsets. The [junta result](../fan-in-juntas/) describes a shorter training horizon where the same two-layer parameterization can acquire and use new features.

A [shorter obstruction](source/energy.tex) gives a polynomial lower bound in parity size for numerical loss at any width, even with just linearly many examples and adaptively chosen bounded rates. It uses a direct bound on the Fourier energy of the trained predictor.

Rebuild with `bash build.sh`. Run `python3 verification/check.py` with NumPy and SciPy for [finite checks](verification/check.py) of the symmetry calculation, gradients, Hessian ranks, kernel mass and exponents. See the [recorded output](verification/check.txt). The proofs have no Lean formalization.
