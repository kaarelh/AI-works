# Which Boolean functions can a wide network learn from one learned score?

[Paper](paper.pdf) · [Model and examples](source/paper.tex) · [Approximation argument](source/analysis.tex) · [Finite training](source/training.tex)

A residual network has one linear unit whose value goes both to the output and to every hidden tanh neuron. The neurons also see the original inputs. Initialize the shared unit at zero and the other parameters as independent Gaussians. Take one gradient step on all parameters, then train the readout by gradient descent. On uniform bits, the first step learns a linear score

$$
s(x)=\sum_j \mathbb E[f(X)X_j]x_j.
$$

## What can the rest of the network do with this score?

At inverse-polynomial accuracy, the answer is **bounded-degree polynomials in the original bits with coefficients that can vary with the learned score**. More precisely, the approximants are sums of terms

$$
h_S(s(x))\prod_{j\in S}x_j .
$$

The magnitudes and Lipschitz constants of the coefficient functions have to be polynomially bounded. For arbitrary tolerance $\varepsilon$, the paper specifies the degree cost as $2^k\binom{d}{k}$ for $k=|S|$ and allows polynomial budgets in $(d+1)/\varepsilon$. The test is necessary and sufficient for polynomial learning under either squared error or squared hinge loss, with approximation measured by the corresponding loss.

## Two targets with the same score

Take odd $d$ and $Z=\sum_j x_j$. On $|Z|=1$ use the sign of $Z$. Elsewhere use parity on an even set of coordinates. Every such target gives the same score, a small positive multiple of $Z$.

- If the set omits just one bit, the answer away from the center is that bit times a function of $Z$. Degree one suffices. Even a perfect observation of $Z$ alone gives barely better than chance accuracy.
- If the set has size near $d/2$, the limiting learner needs exponential resources for small constant loss. Weighting examples by $(Z^2-1)/(d-1)$ removes the central levels. By symmetry and Parseval, every low-degree term with a bounded coefficient function of $Z$ has exponentially small correlation with the remaining parity.

The result uses the shared scalar and a tunable gain. The [ordinary two-layer tanh model](../tanh-class/) learns different directions in different neurons and has a different criterion.

Run `bash build.sh` for the PDF and `python3 verification/check.py` to reproduce the [exact checks](verification/check.txt). The proof has no Lean formalization.
