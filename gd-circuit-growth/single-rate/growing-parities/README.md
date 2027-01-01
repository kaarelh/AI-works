# Learning a growing circuit of hidden parity gates at a single learning rate

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [First update](source/fields.tex) · [Later updates](source/training.tex) · [Freezing a matrix](source/frozen.tex) · [Parity calculation](source/gates.tex)

**Three simultaneous gradient steps learn a majority of a growing number of hidden parity gates.** Each gate multiplies a disjoint group of $k$ independent fair signs, for fixed odd $k\ge3$. The groups and gate orientations are unknown. The number $r$ of gates is odd, tends to infinity and can be as large as $d^{1/(24k)}$. Training sees the original bits and one final Boolean label per example.

With high probability the test mean squared error tends to zero from step three through any prescribed polynomial number of steps. Keeping either hidden matrix at initialization instead leaves test MSE at $1+o(1)$ through $d^{1/2000}$ steps.

## What the network learns

Consider any Boolean rule $G$ of the same gate outputs $Y_j$, with label $f=G(Y)$. Suppose the correlations $\mathbb E[fY_j]$ all have the same absolute value $p\ge1/r$. Orient each gate so its correlation is positive, let $C$ be their majority and put $\rho=\mathbb E[fC]$. The test predictions follow the curve below up to vanishing root mean square error.

| Updates | Prediction |
| --- | --- |
| 0 or 1 | $0$ |
| 2 | $\sqrt{2/\pi}\,C$ |
| 3 through $d^{1/2000}$ | $\rho C$ |

Thus the best test MSE is $1-\rho^2+o(1)$. Strong learning in this interval is equivalent to agreement with the oriented vote outside a vanishing fraction of inputs. For example, a majority of three equal-sized group majorities incurs a constant error.

The first layer learns random halfspaces on the relevant bits. The second combines their label correlations into a vote. No single neuron needs to compute a parity gate. The paper also gives a criterion for more general targets using a random directional derivative of their lowest nonzero odd Fourier level.

## Scaling and scope

Use two bias-free tanh layers of widths $m,M$ with output $a^\top h_2/M$. The actual entries of the two weight matrices and the readout are independent centered Gaussians of variances $1/d$, $1/\sqrt{mM}$ and $1$, respectively. Every array takes the same step $M$ on half the mean squared loss. The sample is reused.

For fixed $N\ge k+1$, take $d^{k+1}\le n\le d^N$ examples and $d^{1/2}\le m\le d^{3/4}$. The second width is polynomial with a very large exponent. The proof uses $M\ge m\,d^{4(k+2)(N+10)}$ and an arbitrary fixed polynomial upper bound on $M$. The large width ratio and the geometric mean of fan-in and fan-out variances allow a large first-layer update while the upper activations initially remain small.

Rebuild with `bash build.sh`. Run `python3 verification/check.py` with NumPy and SciPy for [finite checks](verification/check.py) of the parity identities, Fourier integrals, gradients and exponent inequalities. See the [recorded output](verification/check.txt). The proof has no Lean formalization.
