# When a wide tanh network fits every example and fails even on a single bit

[Paper](paper.pdf) · [Proof](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

There is a regime where full-batch squared-loss training converges to zero training error and **no iterate has vanishing test mean squared error**, even for a signed bit. The result holds for any fixed number of tanh hidden layers, any deterministic signed Boolean rule on independent fair bits, and every number of updates.

For fixed $\rho>0$ and $B>1+\rho$ take

$$
d^{1+\rho}\le m\le d^B,\qquad n\le d^{-\rho}\sqrt{md},\qquad 0<\eta\le m^{-2}.
$$

All hidden widths are $m$. The readout and hidden weights are independent Gaussians at fan-in variance, and all entries are trained with step $\eta$ on one sample of size $n$. With high probability training error decays geometrically, while test error stays above a positive constant depending only on depth and $B$.

The hidden features can fit the sample after very little movement. A component of the original random function survives every parameter change in a ball containing the entire trajectory. The proof isolates this component using high Hermite degrees of the last hidden layer.

The result leaves open the exact sample threshold, the effect of larger steps and the behavior of classification error. In particular it gives no sign error lower bound.

Run `bash build.sh` to build the PDF and `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy to check the nonlinear remainder, Gaussian regression and fourth moment identities in finite examples.
