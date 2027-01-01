# How a wide tanh network learns a hidden weighted vote

[Paper](paper.pdf) · [LaTeX source](source/paper.tex) · [Finite checks](verification/check.py) · [Recorded output](verification/check.txt)

A network with two tanh hidden layers learns the sign of an unknown weighted sum of independent uniform bits. The weight vector has Euclidean norm one and each entry is at most `d^(−γ)` in magnitude for fixed `γ>0`. For example, the vote may be a majority on an unknown subset of polynomially many bits, with arbitrary signs.

## Guarantee

Choose any `ε>0` and `0<β≤min(γ,ε)/200`. Widths are `m=⌈d^(1+β)⌉` and **one**. The output is `a tanh(vᵀ tanh(Wx))`. There are no biases. Every parameter starts as an independent centered Gaussian with variance one over fan-in. Full-batch gradient descent trains all entries on one sample, at the same constant step size.

* **Near-linear samples.** At least `d^(1+ε)` examples suffice for vanishing test mean squared error. For small ε this is far fewer than the number of parameters.
* **Label noise.** Independently flipping training labels at a fixed rate `q<1/2` gives vanishing test squared error relative to the conditional mean, which is the clean vote times `1−2q`. The sign error on clean labels tends to zero.
* **Feature learning.** Every predictor in the affine linearization at initialization has test mean squared error at least `1−2/π−o(1)` against the clean vote, with high probability.

Theorem 1 uses a very small inverse polynomial step and holds uniformly from any diverging elapsed time through `m/d`, where elapsed time is the update count times the step size.

## Why the architecture matters

The last hidden neuron receives a linear form and a higher-degree component. The linear direction moves quickly and aligns with the vote. On each fixed time interval, the random higher-degree component behaves like Gaussian noise with a changing amplitude. The proof controls its influence even when the neuron saturates, then excludes every approximately stationary state with positive excess error.

The result depends on the width-one bottleneck. A linear classifier alone would suffice for the sign of this target. Vanishing squared error requires matching the magnitude too.

Run `./build.sh` with pdfLaTeX to rebuild. Run `python3 verification/check.py` with NumPy to reproduce the checks of gradient identities, influence and power bounds. They are finite examples. The proof has no Lean verification.
