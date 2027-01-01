# What a deep network learns at a bottleneck

[Paper](paper.pdf) · [Statement and training rule](source/paper.tex) · [Kernel formulas](source/kernel.tex) · [Upper dynamics](source/upper.tex) · [Bottleneck dynamics](source/saturation.tex) · [Visible labels](source/visible.tex) · [The fluctuation regime](source/invisible.tex) · [Juntas and parity of majorities](source/examples.tex)

Consider a fully connected tanh network with independent Gaussian fan-in initialization. Train its physical matrices, biases and readout directly, all at the same fixed learning rate on one sample and one squared loss. On independent fair bits, **two conditions characterize vanishing test mean squared error in polynomial time** for the widths and normalization below.

1. Some product of boundedly many bits, possibly the empty product, has at least inverse-polynomial correlation with the label.
2. Functions of polynomial norm in a specified kernel approximate the label to vanishing test RMS error. There is also an exact spectral test for each fixed polynomial deadline.

The kernel depends on the target. The first gradient update of the matrices leading into the narrow layer creates a representation there. The [score formula](source/paper.tex) describes its random sign features using label correlations with two Gaussian processes. The kernel governing subsequent training can then be calculated directly, without simulating later gradient steps.

## Examples

- Every signed Boolean function of a fixed number of unknown bits is learned with polynomial resources.
- Take a fixed number $k\ge 2$ of hidden, disjoint, equally large majorities and output their product. For fixed or growing odd block size, the network learns in $d^\tau$ updates exactly when $\tau>1/2$. The initial linearization has test MSE at least $1-o(1)$ through the same deadline when $\tau<k$. One bit per block gives ordinary parity. The blocks may also account for the entire input. The sample and width exponents may depend on $k$.
- A parity on a growing number of input bits fails the first condition. Above any proposed polynomial thresholds there are polynomial choices of resources where all predictions through the deadline have vanishing correlation with the label.

The same kernel gives sharp training deadlines for [Boolean gates on hidden majorities](../raw-gates/), [balanced symmetric rules](../raw-symmetric/) and [perturbed majorities](../raw-bias-transition/). There are also structural characterizations for [monotone rules with equal influences](../raw-majority/) and [labels encoded as zero and one](../raw-diffuse/).

## Scope

The network has any fixed number $H\ge4$ of hidden layers. Only layer $H-2$ has width $p$. All other hidden layers have common width $M$. For fixed $0<\epsilon\le 1/32$, the readout divides a sum by $M^{1/2+\epsilon}$ and the physical learning rate is a sufficiently small constant times $M^{-1+2\epsilon}$.

For input dimension $d$ and sample size $n$, the guarantee holds uniformly for $n\ge d^P$, $p\ge(dn)^P$ and $M\ge p^{8/\epsilon}$, for some sufficiently large $P$. The large width gaps allow the narrow layer to develop saturated features while the output training stays controlled. Equal widths and multiple large changes of the representation remain open here. The theorem also covers bounded real labels whose second moment stays bounded away from zero.

Run `bash build.sh` to rebuild the PDF. With NumPy, run `python3 verification/check.py` to reproduce the [finite checks](verification/check.txt) of gradient steps, Jacobian products, block projections and Gaussian moment equations. There is no Lean formalization.
