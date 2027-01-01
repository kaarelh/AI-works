# How an extra linear layer speeds up parity learning

[Paper](paper.pdf) · [LaTeX source](source/paper.tex) · [Finite checks](verification/check.py) · [Recorded output](verification/check.txt)

Two networks represent the same functions but learn an unknown product of three bits at very different speeds.

* The first network has a linear hidden layer and a tanh hidden layer. Its prediction is `aᵀ tanh(VWx)`.
* The second network has one tanh hidden layer. Its prediction is `aᵀ tanh(Ux)`.

Each hidden layer has width `m = ⌈d^(13/8)⌉`. Both networks start from independent centered Gaussians of variance one over fan-in. All parameters train by full-batch gradient descent at the same small step size, on half the mean squared error of a single large polynomial sample of uniform sign vectors. A sufficiently large fixed exponent in both the sample size and inverse step size suffices.

## The transition

Let `M = m/d`. Measure elapsed time in steps times step size. Theorem 1 specifies a positive constant `c₀` such that the factored network has a transition at

```
t* = c₀ d² / (M log² m).
```

Before any fixed fraction below this time the best test mean squared error is one up to a vanishing term. By any fixed fraction above this time the error tends to zero. For the network with a single hidden layer the best error stays near one through any fixed fraction below `M t*`. In either model even the best predictor in the initial affine linearization has error at least one up to a vanishing term.

## Why the speed changes

For the factored network, to leading order, the effective hidden weights `U = VW` move at a rate `M` times higher relative to the readout. The proof controls the smaller corrections under training. One neuron wins an initial competition among random features, then its activation saturates and approximates the majority vote of the three relevant bits. The remaining neurons supply the linear correction needed to turn this majority into parity.

The extra layer is linear. The argument uses the closed equations for the product of two trained matrices. The comparison holds at equal numerical step size and leaves open the effect of separately tuned rates. The sample requirement here is much higher than the number of examples needed to fit cubic polynomials.

## Reproduction

Run `./build.sh` with pdfLaTeX to rebuild the paper. Run `python3 verification/check.py` with NumPy to check the gradients, scaled least-squares system, several exponent inequalities and the majority formulas on finite examples. These checks cover algebraic steps only. The proof is mathematical and has no Lean verification.
