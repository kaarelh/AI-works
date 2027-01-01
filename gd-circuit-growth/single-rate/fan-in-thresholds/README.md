# Sample and step thresholds for deep networks with one learning rate

[Paper](paper.pdf) · [Main theorems](source/paper.tex) · [Learning curves](source/curves.tex) · [Spectrum](source/spectrum.tex) · [Finite network](source/network.tex) · [Sample and time thresholds](source/criterion.tex) · [Leave-one-out estimates](source/loo.tex) · [Initial randomness](source/gaussian.tex) · [Other accuracy requirements](source/accuracy.tex)

Train a fully connected network with any fixed number of hidden layers at least two on independent fair signs. All hidden layers have width $m$. Every weight and bias takes the same gradient step of size $\alpha/m$ on a single reused sample with squared loss, for a sufficiently small fixed $\alpha$. Use ordinary Gaussian fan-in initialization for the weight matrices. The activation may be tanh, ReLU or GELU.

**Changing just the variance of the Gaussian readout can change which targets are learnable.** At standard deviation $1/\sqrt m$, part of the initial random function survives every fixed polynomial budget of updates in the dimension $d$. Test mean squared error stays bounded away from zero even on constant labels. For Boolean targets even the best sign error along the trajectory cannot tend to zero. The lower bounds apply for every sample size once the width exceeds a polynomial in the dimension and deadline.

Reduce the initial readout standard deviation to $1/m$, leaving training unchanged. A Boolean rule can now be learned to vanishing test mean squared error in polynomial time **exactly when it agrees on all but a vanishing fraction of inputs with a rule on boundedly many bits**. The learner does not know which bits.

## How much data and how many updates?

Let $k$ be the real multilinear degree of the approximating rule. Both the number of examples and the number of updates must exceed the following scale by a factor tending to infinity. Arbitrarily slowly diverging factors suffice.

| Activation | Unit-variance biases | Biases with the variance of their incoming weights |
| --- | --- | --- |
| ReLU or GELU | $d^k$ | $d^k$ |
| tanh | $d^k$ | $d^k$ for odd $k$, $d^{k+1}$ for even $k$ |

For example, two-bit XOR takes more than order $d^3$ examples and updates with tanh and fan-in biases. Theorem 2 gives the corresponding Fourier criterion for bounded real labels. Theorem 3 describes how the predictions change over time between these sample scales.

## Which meaning of high accuracy?

The error floors hold for any **one fixed polynomial** in dimension. If its degree can increase with a desired fixed tolerance, both initializations can reach every fixed tolerance on targets approximable in test RMS by bounded-degree polynomials, with degree allowed to depend on tolerance. At small initialization, asking instead for one polynomial in dimension and inverse tolerance requires exponentially small disagreement with a bounded junta. These results concern sufficiently wide networks where the initial linearization remains accurate. They leave open other learning rates and regimes with substantial feature changes.

Run `bash build.sh` to regenerate the paper and `python3 verification/check.py` with NumPy for the [finite checks](verification/check.py) and [recorded output](verification/check.txt). The checks cover the gradient normalization, augmented-input spectrum, leave-one-out recurrence, projection bounds and remaining random variance in a finite ReLU example. There is no Lean formalization.
