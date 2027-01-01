# What Taylor expansions of a random tanh network can learn

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

Can we explain a trained network's decisions by combining features and derivatives that were already available at initialization? For the [hidden five-bit vote](../clean-vote/), even the best combination of all first and second derivatives and all initial features makes **16.75% errors** asymptotically. Third derivatives suffice for vanishing error. Ordinary gradient descent on the actual network also reaches vanishing error. For a [vote over a hidden graph](../ballots/) the corresponding first and second order error is **9.75%**.

## What determines the error?

Take a one-hidden-layer tanh network with Gaussian fan-in initialization, width $m=d^{\alpha+o(1)}$, and $d$ independent uniform sign inputs. The target label is the sign of an odd, variance-one score $Z$ that aggregates many bounded-size rules. Individual influences in the vote vanish. The rules can use disjoint blocks, or they can be parity terms with bounded occurrences of each bit. Choose the targets independently of initialization.

Away from critical exponents the best classification error tends to the angle formula

$$
\frac{1}{\pi}\arccos \|P_{<k} Z\|_2 .
$$

Here $P_{<k}$ retains Fourier degrees below the cutoff. The formula uses the **real score before taking its sign**. The comparison allows coefficients chosen with complete knowledge of the target and arbitrarily small margins.

* In the linear span of frozen neurons and network derivatives through order $t$, the cutoff is $\alpha+t$.
* For the actual network with each hidden row moving by at most $d^{-\beta}$, $0<\beta\le 1/2$, and a balanced vote of $d^{\gamma+o(1)}$ rules, it is $\max(\alpha+1-2\beta,(\alpha-\gamma)/(2\beta))$. This holds both for frozen and freely chosen readouts.
* Above $\beta=1/2$ the cutoff is $\alpha+1-2\beta$ with frozen readouts and $\alpha$ with free readouts.

For example, at width $d^2$ and radius $d^{-1/6}$ the sign of a sum of $d^\gamma$ disjoint five-bit parities has best error tending to zero for $0<\gamma<1/3$ and to 50% for $1/3<\gamma<1$. The individual voters all have the same Fourier degree. The number of voters changes how far the network must move. At this same width and radius, even knowing every coefficient of a random homogeneous quintic with independent standard Gaussian coefficients yields only 50% accuracy asymptotically for predicting its sign.

The paper also determines squared approximation error in several regimes, including the additional cost of holding the readout scale fixed. Against any single parity on a growing set of bits, classification error is $1/2+o(1)$ at all polynomial widths for every fixed Taylor order and even for actual networks within any inverse-polynomial hidden-row radius.

These are population approximation results. The two gradient descent comparisons use separate training theorems for the linked votes. The radius constructions allow unrestricted choice of displacements and make no guarantee that a training algorithm will find them.

## Reproduce

Run `./build.sh` with pdfLaTeX to rebuild the paper and `python3 verification/check.py` with Python 3.9 or later to check the five-bit identities, sample derivative matrices, interpolation identities and exponents. These finite calculations supplement the asymptotic proofs.
