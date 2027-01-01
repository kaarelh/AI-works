# Which degrees does a wide tanh layer learn with a trained linear head?

[Paper](paper.pdf) · [Theorems](source/intro.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

A single tanh hidden layer can learn parity of any fixed odd number of independent fair bits. The required width in this result rises quickly with the number of bits. **Theorem 1** describes exactly which Boolean rules are learned in mean square in each of the following regimes.

| Width, polynomially separated from both endpoints | Test prediction approached during training |
| --- | --- |
| Between $d$ and $d^3$ | Linear part of the target |
| Between $d^3$ and $d^5$ | Linear and cubic parts |
| Between $d^k$ and $d^{k+2}$ for odd $k$ | All odd Fourier levels through $k$ |

Here $d$ is the input dimension. For example, the cubic part is the sum of the projections on products of three distinct input bits. Vanishing test error is equivalent to vanishing Fourier mass outside the levels in the table.

## Training

The theorem covers a tanh hidden layer with a linear readout, and also networks that insert any fixed number of additional **linear** hidden layers between them. All hidden widths equal $m$. Every weight receives independent Gaussian fan-in initialization and is trained directly on one sample using full-batch gradient descent, squared loss and a single constant step size.

For fixed $0<\delta<1$ take $d^{k+\delta}\le m\le d^{k+2-\delta}$, sample size $n\ge m d^\delta$ and step size $0<\eta\le m^{-5}$. The sample size and reciprocal step size must be polynomial in $d$. The test prediction result holds from any diverging elapsed time within the window through the deadline. Here elapsed time means the number of updates times the step size. The deadline is a small power of $d$ through three hidden layers, and a power of $\log d$ at larger fixed depths.

## What the layers learn

**Theorem 2** shows that each inserted linear layer makes a detectable contribution on the scale of a parity task. Compare two runs with opposite labels on a fixed size-$k$ parity, with the same initialization and sample inputs. Applying either matrix to the same hidden features gives a difference whose parity correlation has length approaching $2/H$ on a specified early interval, where $H$ is the number of hidden layers. On a longer time scale the matrices move by order one to suppress components of the initial random function.

The change in the tanh layer itself tends to zero in Frobenius norm. The degree cutoff describes this training window. The [first nonlinear feature theorem](../first-feature/) gives a different criterion for a single hidden layer trained much longer. For [parity](../sample-size/), this can reduce the necessary width compared to fitting a linear combination of random features.

## Reproduction

Run `bash build.sh` with pdfLaTeX to rebuild the paper. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy to reproduce the checks. The script verifies small exact Fourier identities and tests the upper-layer derivatives, conservation laws and projection formulas. It does not verify the asymptotic arguments.
