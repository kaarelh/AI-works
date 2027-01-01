# Can one tanh neuron finish learning parity?

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Numerical checks](verification/check.py) · [Output](verification/check.txt)

A tanh neuron sees the sum of an odd number $k$ of independent fair signs and an independent Gaussian noise term. The target is parity. At every step the predictor may also use the best polynomial correction of total degree at most $k-2$ in the bits and the noise.

Theorem 1 proves that gradient flow drives test mean squared error to zero in the following cases.

- **Three bits.** Any initial fit that beats the zero predictor works, at any positive relative training rates. Here the correction is just linear regression.
- **Every fixed odd number of bits.** The same holds for sufficiently small initial hidden weights and sufficiently small hidden training rate relative to the readout. One way to satisfy both conditions is to use a fixed small slope inside tanh.

## Why the noise matters

With no noise, the corrected neuron has only one possible output direction, parity itself. With noise present, a predictor can have a large parity coefficient and still perform poorly. The [three-bit proof](source/three.tex) shows that the ratio of residual noise variance to squared parity coefficient increases strictly with the amount of noise. The [flow argument](source/escape.tex) also rules out escape to infinity at positive limiting loss.

This is a result about the reduced flow. The polynomial correction is always optimal and the signal weights are symmetric. Deriving this system from training a full network requires separate arguments.

## Reproduction

Run `bash build.sh` for the PDF and `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy for the finite checks. They test derivative identities, the divided-difference formula and bounds used to prove the covariance inequality. They do not verify convergence of a training trajectory.
