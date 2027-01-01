# When gradient descent learns nonlinear functions of a hidden vote

[Paper](paper.pdf) · [Theorem and critical time](source/paper.tex) · [Discovery of the feature](source/discovery.tex) · [Final dynamics](source/majority.tex) · [Numerical checks](verification/check.py)

A fully connected tanh network learns **majority on a hidden set of polynomially many signed input bits**, including majority on the entire input when its length is odd. Its test mean squared error drops from $1-2/\pi$ to zero at a sharp time. Every predictor in the initial tangent space still has error at least $1-2/\pi-o(1)$ with high probability.

For classification alone, a linear vote already predicts majority. The time transition concerns the additional work needed to reproduce its Boolean values under squared loss.

## Which functions of a vote does training help?

Take independent fair signs as inputs. Let $S$ be the sum of any odd number $k$ of them, each with an unknown sign, divided by $\sqrt k$. Assume $d^\gamma\le k\le d$ for a fixed $\gamma>0$. The label is $f(S)$ for any fixed odd sign-valued step function with finitely many jumps.

For a standard normal $G$, define

$$
 p=\mathbb E[Gf(G)],\qquad h_3=\mathbb E[(G^3-3G)f(G)].
$$

The best linear squared error tends to $1-p^2$. Within the training window of the theorem, the network improves on that limit by a positive constant **if and only if both $p$ and $h_3$ are nonzero** and the elapsed time exceeds the critical constant times $m/\log d$. The exact critical point is excluded. At a fixed magnitude of $p h_3$, the transition takes about $85$ times as long for positive products as for negative ones. For majority the critical constant is about $1.3421164/(4-2\epsilon)$.

## Network and training

The network has one hidden layer of width $m=\lceil d^{2-\epsilon}\rceil$ for a sufficiently small fixed $\epsilon>0$. All entries start as independent Gaussians of variance reciprocal to the fan-in. There are no biases or output factors. Full-batch gradient descent updates all weights at one small inverse polynomial step size on a single large polynomial sample. Elapsed time is step size times step count. The theorem covers any fixed positive multiple of $m/\log d$, with sample and step exponents sufficiently generous for the desired horizon.

The proof extends the mechanism from [three-bit majority](../majority/paper.pdf). Fitting the linear part amplifies a direction shared across many rows. A single neuron with an unusually large projection on that direction then grows fast enough for its own cubic response to matter. For majority the resulting limiting dynamics fit the entire remaining signal, including all higher odd degrees. For a general step profile the result guarantees a constant improvement only. The theorem leaves sample efficiency open.

## Reproduction

Run `bash build.sh` with pdfLaTeX. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy to reproduce the [diagnostics](verification/check.txt). These cover finite-cube identities, the critical times for both cubic signs and an example of the limiting flow. They do not certify the proof. There is no Lean formalization.
