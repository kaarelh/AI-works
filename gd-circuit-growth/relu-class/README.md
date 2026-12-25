# Which Boolean functions can one hidden gradient step learn?

[Paper](paper.pdf) · [Model and results](source/paper.tex) · [Population and finite-width equivalence](source/population.tex) · [Proof of the characterizations](source/profiles.tex)

Use uniform training and test bits. Initialize a two-layer ReLU network with independent Gaussian directions, biases and readout. Take one full-batch hinge step on the input weights, freeze the hidden layer and fit the readout by least-squares gradient descent on the **same examples**. The results characterize when this algorithm can reach small squared test loss with polynomial resources at all sufficiently large widths and sample sizes. The first step can change the features by order one.

## The feature that matters

Write $c_f=\mathbb E[f(X)X]$. It contains the correlations of the label with the individual bits. With small initial input weights, efficient learning is equivalent to approximation by polynomially Lipschitz functions of the single score $c_f^\top x$.

At standard Gaussian fan-in, the relevant correlations are taken after multiplying the target by a random halfspace indicator. Given a random direction $g$ and bias $b$, put

$$
u(x)=g^\top x/\sqrt d+b,\qquad v(x)=x^\top\mathbb E\left[f(X)X\,\mathbf 1_{\lbrace u(X)>0\rbrace}\right].
$$

The exact class consists of targets approximable by averages of certain two-variable functions of $u$ and $v$. Theorem 1 gives geometric conditions on the allowed functions. Theorem 2 gives a simpler one-variable criterion if the hidden update includes weight decay cancelling the initial input weights. At fixed polynomial accuracy, [only bounded Fourier degrees](source/fourier.tex) of the target are needed to determine the features to polynomial precision. The conditions give mathematical characterizations. Testing them can still be difficult.

## Two examples that separate the models

- [Parity in the middle](source/separation.tex). Choose any unknown set of $k$ bits, with $k$ odd. Use their parity near the central Hamming levels and a constant label outside. At standard fan-in, with no weight decay, one hidden step and readout training learn this rule when $d$ is at least a sufficiently large multiple of $k^5$. Some neurons learn to cancel their initial random projection. The initial Taylor model requires exponential displacement for small squared loss.
- [Pure parity](source/sign.tex). Parity of a growing number of bits is outside the efficiently learnable class. For the stated random initial readout at ordinary fan-in there is even a sign obstruction. Above any proposed polynomial width and sample thresholds there are polynomial widths and sample sizes where the expected accuracy tends to one half. That result uses nonzero finite-width fluctuations. It does not cover all sample-to-width ratios or an exactly infinite population network.

The main equivalence uses prescribed polynomial gains and running times that stay bounded as width and sample size increase at fixed dimension and accuracy. It leaves repeated hidden updates, other input distributions and tiny-margin sign prediction open in general.

Run `bash build.sh` with pdfLaTeX. Run `python3 verification/check.py` to reproduce the [finite checks](verification/check.txt). These checks complement the mathematical proofs. There is no Lean formalization.
