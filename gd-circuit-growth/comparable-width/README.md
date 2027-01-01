# What can a network learn when the hidden layers have equal width?

[Hidden voting circuits](hidden-triples/paper.pdf) · [A test for any Boolean rule](scalar-law/paper.pdf) · [Ordinary fan-in weights](direct-weights/paper.pdf) · [Proof checks and reproduction](verification/)

Each paper studies a fully connected network on independent fair bits, with a single signed label for each input. Independent Gaussians initialize all parameters. Full-batch gradient descent trains every layer simultaneously on one sample with squared loss, using **one fixed learning rate for all entries and all steps**. All hidden widths are equal within each network.

Strong learning means vanishing mean squared error on fresh inputs, in probability over training. Correct classification can come much earlier. What the network learns depends on the output scale, the trained coordinates and the time available. The papers give different answers for different choices of these parameters.

## Two successive feature updates can both be necessary

Take $r$ unknown disjoint triples of bits. Multiply the bits in each triple and use the majority of those $r$ products as the label. The learner sees none of the intermediate products.

A [three-hidden-layer tanh network](hidden-triples/) gets the sign right on a $1-o(1)$ fraction of test points after **three steps**. At this point its mean squared error is still at least $9/16-o(1)$. More steps bring that error to zero. **Freeze either the second or the third hidden matrix at initialization**, training every other weight in the same way, and the test MSE stays at least $1-o(1)$ through $r^{1/10000}$ steps.

The first update creates thresholds of the individual inputs. Dependence between the threshold coefficients within each triple carries information about the products. The next update amplifies this signal in the top hidden layer. Both layers change by order one on typical inputs. The proof does not require the learner to reconstruct the wiring or to assign a separate neuron to each triple.

[Which hidden votes are learned?](hidden-triples/paper.pdf) Suppose any final Boolean rule combines the products, each of which has the same absolute correlation with the label, of order $1/\sqrt r$. Orient the products to give positive correlations and let $u$ be their sum divided by $\sqrt r$. Strong learning in $r^{o(1)}$ steps is equivalent to approximation in mean square by odd polynomials in $u$ of degree $o(\log r)$. Majority passes. Majority of three group majorities fails.

The result uses Gaussian fan-in variance in every array, a small output multiplier and a large common step. It assumes $d\ge r^{32}$, $n\ge d^{10000}$ examples and width $m\ge n^{10^7}$, with all resources polynomial in dimension $d$. These are existence bounds. The [general analysis](feedback/) gives a test for arbitrary labels by Gaussian integrals and a matrix power, with a scaled arctangent in the last hidden layer. The all-tanh application verifies an extra condition in that proof.

## A test that uses only the distribution of a linear vote

The [one-dimensional criterion](scalar-law/) applies to **every Boolean rule** in a different, two-hidden-layer tanh regime. A very large first step saturates both layers. Use $n=\lceil d^{3/2}\rceil$ and a diverging deadline $T\le d^{1/100}$. Write $p=\mathbb E[Xf(X)]$ and let

$$
R=\sqrt{n/d}\,f(X)p^\top X .
$$

Strong learning through the deadline is equivalent to two tests.

1. Given a single draw, one can distinguish $R+N$ from $-R+N$ with vanishing error, where $N$ is independent standard Gaussian noise.
2. Whenever $\mathbb E[R^2]$ is at least a fixed positive multiple of $\log T$, the vote has the right strict sign with probability tending to one. This must hold on every such subsequence.

The [same tests apply](scalar-law/source/window.tex) to any fixed sample exponent strictly between one and two, with a corresponding change in the deadline.

For instance, switch from three-bit parity to majority of the same bits on a fraction $2B\sqrt{d/n}$ of inputs selected by the remaining bits. If $1\ll B\ll\sqrt{n/d}$, the learner succeeds exactly when $B^2=o(\log T)$. Even in the successful range, the linear vote has the wrong sign on nearly three quarters of inputs. **Increasing the sample size to $d^2$ with the same target, width, step and deadline raises test MSE from nearly zero to $3/4$.** Unmodified three-bit parity has no linear signal and fails at both sizes.

Three companion papers develop the proof.

- [What survives a large gradient step?](overlap-fluctuations/) gives an error calculation at any fixed depth of at least two hidden layers and any polynomial deadline. It retains the random fluctuations of overlaps that vanish in the ordinary infinite-width limit.
- [A linear margin test across sample sizes](linear-margin/) shows that success at both endpoint sample sizes already forces success at step two throughout the interval.
- [Learning a nonlinear function of a weak linear vote](weak-vote/) identifies the optimal error when the linear signal is as weak as the sampling noise. It gives a proof of generalization when the same data determine the features and the readout.

## Joint growth of several weight matrices

Substantial feature learning can also take place through many small changes. In these examples the changes in individual neurons can be small even when the matrices change by a large amount in operator norm.

| Paper | What the network learns | Distinguishing assumptions |
|---|---|---|
| [Learning at equal width by changing two hidden matrices](direct-weights/) | At diverging elapsed times in a polynomial window the output approaches the best linear predictor for every Boolean rule. Strong learning is equivalent to agreement with a signed input bit except on a vanishing fraction. | Two tanh layers or other smooth bounded odd increasing activations. Direct fan-in weights and unscaled dot product. The width is $\lceil d^b\rceil$ for any fixed $0<b<1$. There can be more weights than examples. |
| [A Fourier cutoff in three tanh layers](joint-cutoff/) | At a specified polynomial deadline the output approaches the full projection through a chosen odd degree $k$. The top two degrees appear in a sharp transition. | Smaller Gaussian initialization in the middle layer. Upper activations remain close to linear. |
| [Joint learning at Gaussian fan-in initialization](sine-cutoff/) | The same degree cutoff holds with order-one upper preactivations. | A first sine layer with frequency growing as $\sqrt{\log d}$, then two tanh layers. Fan-in variance in every array. |

In both degree-cutoff results, choosing some fixed cutoff allows strong learning precisely for targets agreeing up to vanishing error with a function of a bounded number of bits. The choice affects the learner and its resource budget. For a parity at that cutoff, freezing either upper hidden matrix or the readout prevents even a constant improvement over predicting zero by the same deadline. Training the initial linearization also fails.

## Widths larger than the input dimension

The [wide fan-in results](../wide-fanin/) characterize learning for arbitrary labels with a direct unscaled readout and tanh layers of width $m=\lceil d^{1+\beta}\rceil$ for a sufficiently small fixed $\beta>0$. Every hidden layer can keep improving the prediction at late times. The gains appear in smaller terms of the test error, and the leading prediction stays linear over the stated window. When this network can discover nonlinear target structure at longer times remains open. See also the [single-rate papers](../single-rate/) for unequal widths and other scalings.

These are mathematical research drafts. The [verification record](verification/) describes the proof reviews and reproducible checks. There is no Lean formalization of these papers.
