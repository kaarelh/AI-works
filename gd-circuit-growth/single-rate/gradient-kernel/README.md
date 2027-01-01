# The kernel learned in one step by a deep neural network

[Paper](paper.pdf) · [Theorem and learning rule](source/paper.tex) · [Kernel formulas](source/kernel.tex) · [Upper layers](source/upper.tex) · [First update](source/saturation.tex) · [Visible targets](source/visible.tex) · [Fluctuations](source/invisible.tex) · [Juntas and parity](source/examples.tex)

Which Boolean functions on independent fair bits can a wide, fully connected tanh network learn? At one choice of widths and parameterization, vanishing test mean squared error with polynomial resources is equivalent to **both** of these conditions.

1. Some product of boundedly many bits, possibly the empty product, has an inverse-polynomial correlation with the label.
2. The label can be approximated to vanishing RMS error with polynomial norm in a particular kernel. This kernel is computed directly from the target and the Gaussian initialization law. At a given polynomial deadline the equivalent test measures how much of the label lies at eigenvalues of order the reciprocal deadline or smaller.

The kernel describes what a large first update does to the input representation. Each first-layer unit becomes approximately the sign of a random affine function. The affine coefficients are label correlations with masked initial gradients. Average the resulting sign products over initialization, then apply the tangent kernel of the upper layers. Only bounded Fourier levels of the label are needed to approximate this kernel to any fixed inverse-polynomial accuracy.

The proof covers the actual output of the network. It uses one sample, squared loss and a single learning rate on every parameter at every update. When the first condition fails, fluctuations in the sample can dominate the population gradients. [Section 5](source/invisible.tex) treats this case separately.

## Examples

- Every rule on a bounded number of unknown bits is learned with polynomial resources, including nonzero rules using labels zero and one.
- For signed parity on a fixed number $k\ge 2$ of unknown bits, any deadline $d^\tau$ with fixed $\tau>0$ suffices. The first-order Taylor model at initialization has test MSE at least $1-o(1)$ throughout the same training run if $\tau<k-1$.
- For parity on a growing number of bits the first condition fails. Above any proposed polynomial thresholds there are polynomial resources where even the best iterate through the deadline gives vanishing correlation.

For targets that combine a fixed number of growing blocks by majority votes, the kernel criterion gives a [rank test on the final Boolean gate](../majority-gates/). Training the upper layers in physical fan-in coordinates leads to a [different kernel](../raw-bottleneck/) at a different width profile.

## Scope

The network may have any fixed number of hidden layers from two upwards. For dimension $d$, first width $m$ and sample size $n$, the other hidden widths all equal $M$. The guarantee is uniform over $m,n\ge d^P$ and $M\ge(dmn)^P$ for some sufficiently large constant $P$. This requires a substantial width gap.

The output sums the final activations with independent standard normal initial readout coefficients and divides by $M^{1-\alpha}$ for fixed $0<\alpha<1/2$. The physical step size is a small constant times $M^{1-2\alpha}$. The matrices above the first are divided by the square root of their input width in the forward pass. The first matrix is trained directly in its variance-$1/d$ coordinates.

The theorem also applies to bounded real labels with second moment bounded below. The spectral test itself may involve exponentially large matrices. Training at the thresholds takes polynomially many operations.

Run `bash build.sh` to regenerate the PDF. With NumPy, run `python3 verification/check.py` to reproduce the [finite checks](verification/check.txt) of gradient normalizations, Jacobians, interpolation, kernel recursions and empirical score covariances. There is no Lean formalization.
