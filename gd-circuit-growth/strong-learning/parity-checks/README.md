# Which functions of parity checks can wide tanh networks learn?

[Paper](paper.pdf) · [Population statements](source/paper.tex) · [Finite training theorem](source/statement.tex)

Consider a three-bit XOR. Reverse its answer when two additional parity checks are both negative. A wide network can learn the XOR signal yet never discover the exceptions. The best prediction it reaches in the settings below is half the signed XOR. This gives **mean squared error 3/4 and sign error 1/4**. An explicit shallow network of polynomial size can approximate all the labels.

The input bits are independent uniform signs. The learner uses a single hidden layer, independent Gaussian initialization, the same squared-loss sample at every step and a common gradient descent rate for both layers and the biases. With width `m` its score is the sum of the neurons divided by `mλ`. The divisor `λ` stays fixed throughout training.

## Which targets can be learned?

**Separated parity checks.** Suppose the label is a parity times an arbitrary Boolean function of additional parity checks. The checks may overlap, provided every nonempty product of them uses a growing number of bits. With the paper's small-step schedules, vanishing test MSE in polynomially many updates at every width and sample size above polynomial thresholds is possible **if and only if** the target approaches a signed parity on a bounded number of bits. The positive direction uses a growing divisor. The obstruction includes ordinary averaging with `λ = 1`.

In the exact population model, which averages over both initial rows and data, ordinary averaging also suffices for the positive direction. If a short parity has correlation `ρ` with the target, the best achievable MSE is `1 − ρ²` up to any requested inverse polynomial. The [population proof](source/training.tex) follows the actual weights as their nonlinear features change. The [transfer argument](source/finite.tex) rules out guarantees required to hold at **all** sufficiently large widths and sample sizes. That argument allows the sizes witnessing failure to exceed every polynomial.

**A finite training schedule.** A second theorem tracks the prediction throughout a particular polynomial schedule at each width at least the input dimension plus one and each sample size above an explicit polynomial. It only checks finitely many low Fourier levels. It requires one dominant parity and a positive lower bound on its correlation after reweighting by the square of any linear combination of the remaining bits. The latter condition holds automatically when the parity nearly agrees with the target. For this schedule the XOR example above works even if the two extra checks use just four disjoint bits each. Other schedules can behave differently.

## Proof and checks

- [Symmetry and Fourier separation](source/projection.tex) and [the geometry of a single row](source/geometry.tex) underlie the population result.
- For the finite theorem, [Gaussian derivative estimates](source/polynomial.tex) explain why typical rows [choose signed majority features](source/escape.tex). The [readout comparison](source/interaction.tex) shows how their average recovers a parity.
- `bash build.sh` rebuilds the paper with pdfLaTeX. `python3 verification/check.py` runs [finite checks](verification/check.py) of the binomial identities, majority mixture and a small overlapping example. [Recorded output](verification/check.txt).

This is a mathematical manuscript. The finite checks cover examples and identities only. There is no Lean formalization.
