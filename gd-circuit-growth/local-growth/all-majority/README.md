# The learning curve of a hidden majority vote

[Paper](paper.pdf) · [LaTeX source](source/paper.tex) · [Proof certificate](verification/check.py) · [Recorded output](verification/check.txt)

Choose any odd number `k` of input bits from five to the full dimension `d`, change any of their signs and take the majority. One wide tanh network trained on squared loss learns the values of this vote. The best linear predictor already gets every sign right, but its squared error stays above a constant. Training removes this error when a hidden neuron specializes in the vote.

The network has one hidden layer of width $d^{2+\alpha}$ rounded up, with $0<\alpha\le 0.01$, Gaussian fan-in initialization, and all entries trained at the same small step size. It reuses one sample of at least $d^{3+\epsilon}$ independent uniform inputs. The neuron moves a fixed distance from its initialization at elapsed time of order $d^2/\log^2 d$. After another $t$ units of time, the test mean squared error has order

$$\min(t^{-1/3},\, k/t)$$

uniformly for sufficiently large constant $t$ through $t=\log\log d$. The faster decay for smaller votes begins when the neuron can distinguish the smallest positive vote margin. The initial tangent span cannot fit the fifth-degree component of the vote.

The [first-feature theorem](../first-feature/paper.pdf) reduces the network to a one-neuron problem with a Gaussian coordinate and a continually updated linear fit. The proof here controls the [response to a shift](source/profile.tex), [Gaussian variance](source/barrier.tex), [global convergence](source/convergence.tex) and [late rate](source/rate.tex). It covers growing votes and the limiting Gaussian flow with uniform constants.

## Reproduction

Run `bash build.sh` with pdfLaTeX. To reproduce the computer-assisted part of the proof, run the following in this directory with Python 3.10 or later and `python-flint==0.8.0` installed.

```sh
python3 verification/check.py
```

The check takes a few minutes on one CPU. It verifies scalar inequalities on continuous regions by enclosing the Gaussian moments and their derivatives with Arb balls. The [appendix](source/interval.tex) explains the analytic bounds, grid and subdivision procedure implemented in [grid.py](verification/grid.py) and [heat.py](verification/heat.py). It also proves the estimates beyond the finite grid. This is a computer-assisted mathematical proof with no Lean formalization.
