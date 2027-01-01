# Which five-bit rules does a wide tanh network learn first?

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Interval checks](verification/check.py) · [Recorded output](verification/check.txt)

The first nonlinear stage of gradient descent learns the threshold with weights **(1, 1, 1, 2, 2)** to vanishing mean squared error. It misses the thresholds with weights **(1, 1, 1, 1, 3)** and **(1, 1, 2, 2, 3)**, although scaling up any of the three gives a one-neuron fit. The difference comes from the starting direction chosen by the cubic label correlations. In the two failures the direction forces a symmetry incompatible with a good fit.

Theorem 1 lists **all** rules on at most five unknown bits learned to vanishing test mean squared error by this stage. It includes every odd rule on four bits, two majorities with exceptions and two modified parities. With a Gaussian hidden bias the list also tests all rules on four unknown bits. Inverse-polynomial probabilities of label corruption are allowed.

The setting is a single tanh hidden layer, independent fair input signs, Gaussian fan-in initialization and full-batch gradient descent on squared loss, updating every entry at one common small step size. Width is a small fixed power above the square of dimension, sample size at least a fixed power above its cube. The [observation rule](../first-feature/) times the first discovery from neuron movement. Additional neurons can move later. A squared-error obstruction alone leaves open the quality of the output sign.

The proof uses the [static classification](../necessary/), the [choice of direction](../selection/) and results for [symmetric rules](../symmetric/) and [four bits](../four-bits/). For four convergent flows it certifies trajectories by interval arithmetic, then proves convergence as some hidden weights diverge.

## Reproduction

Run `bash build.sh` to rebuild the PDF with pdfLaTeX. The computer-assisted parts use Python 3, NumPy, SciPy and python-flint 0.8.0.

```sh
OPENBLAS_NUM_THREADS=1 python3 -B verification/check.py
```

The program checks the Fourier formulas, bounds two signed cubics, certifies the compact-region inequalities and validates the paths into those regions. Floating-point solvers suggest approximations. Every accepted slab has a separate residual and stability check in Arb. These checks are part of the mathematical proof. The manuscript has no Lean formalization.
