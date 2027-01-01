# Learning a nonlinear function of a weak linear vote

[Paper](paper.pdf) · [Theorem and counterexample](source/paper.tex) · [Finite checks](verification/check.py)

Let $p=\mathbb E[X f(X)]$ for a Boolean rule with signed labels on independent fair bits. For the [two-hidden-layer learner](../overlap-fluctuations/) with $n=\lceil d^{3/2}\rceil$ examples, the [noisy scalar lower bound](../linear-margin/) is sharp in the weak-signal regime, after accounting for odd symmetry.

**If $\sqrt{n/d}\,\|p\|_2$ stays bounded, the asymptotic test error equals the error of the best odd function of**

$$
Z=\sqrt{n/d}\, p^\top X + N
$$

where $N$ is an independent standard Gaussian. This holds at every diverging deadline through $d^{1/100}$ and for the minimum error through that time. The input is $X$ alone. The scalar experiment describes the limiting risk.

The [one-dimensional criterion](../scalar-law/) gives an explicit threshold for the switching probability and extends the optimal error calculation to stronger signals.

## Why the sign alone can miss the answer

Start with three-bit parity. On a small fraction of inputs selected by the remaining bits, switch the label to majority of the same three bits. This gives the first three bits equal, small but nonzero linear weights. The linear vote has the wrong sign on nearly three quarters of all inputs. Yet the sum of the three bits determines parity, and a nonlinear function of the noisy vote can recover it increasingly well.

By choosing the signal-to-noise ratio to grow sufficiently slowly, this gives **vanishing test error by a polynomial deadline, with no bounded number of updates sufficient**. Exact three-bit parity has zero linear signal and remains unlearned in this regime. Requiring success at two different sample sizes also changes the answer, as the [sample-size comparison](../linear-margin/) shows.

## How the proof works

Both hidden layers have equal, sufficiently large polynomial widths. All parameters start as independent Gaussians. The network has tanh activations and no biases. All layers take the same very large step on half squared loss. The first step changes the signs in both hidden layers. A readout on these learned features then fits the data.

The proof finds readout weights that can predict nonmonotone functions of the empirical vote. It also compares the empirical and test errors by deleting two observations from the feature calculation. This addresses reuse of the training sample.

- [Gaussian representation](source/prelim.tex) · [Nonlinear functions of the vote](source/probes.tex) · [Generalization on the reused sample](source/delete.tex) · [Attainment of the optimal odd error](source/conclude.tex)

Run `bash build.sh` with pdfLaTeX to build the paper. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy to reproduce the [output](verification/check.txt). These checks illustrate the Gaussian calculations and the parity example. The mathematical proof is analytic and has no Lean formalization.
