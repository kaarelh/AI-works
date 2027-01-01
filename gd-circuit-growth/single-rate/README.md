# What do deep networks learn at a single learning rate?

Start with [**Which Boolean rules can a deep Gaussian network learn?**](plain-gaussian/paper.pdf) · [Theorem guide](plain-gaussian/) · [Proof and reproduction notes](verification/)

Take independent fair input bits and an unknown Boolean rule. Initialize a fully connected tanh network with independent Gaussian weights of variance reciprocal to fan-in, **including the readout**. Train every layer on the same sample by ordinary gradient descent on squared loss. For one family of unequal widths, the following is an exact characterization at every fixed depth of at least three hidden layers.

> **Vanishing test mean squared error with one polynomial budget is possible exactly when the target agrees on all but a vanishing fraction of inputs with a function of a bounded number of bits.** Neither those bits nor the function need be known.

If each fixed tolerance can have its own polynomial, the test is instead whether bounded-degree polynomials in the bits can approximate the target to each such tolerance. Majority on a growing number of bits passes the second test and fails the first. Growing parity fails both.

The network learns a new representation in the first update. If the layers through the penultimate one are frozen, **even a constant target has a positive error floor**. A high-degree component of the random initial prediction survives. With all layers training, the new features allow the network to remove that prediction and learn the low-degree part of the label.

The widths matter. The penultimate width $p$ is a chosen power of input dimension $d$. The sample is much larger than $p$. The last width $M$ is much larger again, and earlier widths are $\lceil M^{11/10}\rceil$. The learning rate is $\beta/M$ on the actual entries, fixed throughout training. All resources can be polynomial with large exponents. The [last proposition](plain-gaussian/source/unbounded.tex) explains why the theorem cannot simply allow every larger $p$ at the same deadline.

## Three other answers worth comparing

| Question | Where to start | What changes |
| --- | --- | --- |
| Can a wide network learn a genuinely growing circuit? | [A circuit test](fourier-bank/paper.pdf) · [Guide](fourier-bank/) | A smaller initial output and a narrower layer earlier in the network lead to a different class of rules. A test using random polynomial threshold gates characterizes every signed target and each polynomial update deadline. |
| Can two different hidden layers acquire useful features? | [Hidden triples](fan-in-gates/paper.pdf) · [Guide](fan-in-gates/) | Two successive updates in a two-hidden-layer network with an averaged readout create a predictor from unknown disjoint three-bit parities. The network learns their majority even when they use the whole input. |
| What happens at equal widths? | [Sample and step thresholds](fan-in-thresholds/paper.pdf) · [Guide](fan-in-thresholds/) | At sufficiently high equal width and a small rate proportional to reciprocal width, standard fan-in initialization leaves an error floor for every Boolean target. Shrinking just the initial readout gives a sharp Fourier criterion. [Other normalizations](three-layer-votes/) allow several hidden matrices to learn together. |

All these results use a common rate for the displayed trainable parameters. The rate can depend on the sizes. **Parameterization matters.** Training a weight matrix directly and training an array divided by the square root of its input width can have identical initial functions and different updates. Each paper specifies the forward factors, initial variances, time window and width requirements. Unless a paper explicitly studies signs, success concerns the numerical label values.

The rest of this guide groups the manuscripts by the question they answer. They are research drafts. Several develop special cases or proofs used in other papers. The [checks](verification/) cover the builds and selected calculations. None of these proofs has a Lean formalization.

## From low-degree correlations to circuits

**[What a deep network learns at a bottleneck](raw-bottleneck/)** gives the kernel theorem underlying the [circuit test](fourier-bank/). All hidden matrices are trained directly at one rate. For $H\ge4$ hidden layers the narrow one is layer $H-2$. The readout has a fixed multiplier $M^{-1/2-\epsilon}$ on a dot product with standard Gaussian coefficients.

The circuit test measures correlations with products of boundedly many bits. These numbers determine a distribution over threshold gates of bounded polynomial degree. Ask whether a polynomial-size sample of those gates admits a linear fit with polynomial norm and vanishing error. This is equivalent to learning by some polynomial deadline. A penalty on the readout norm gives the deadline exponent. Two rounds of statistical queries suffice. [An explicit family](fourier-bank/source/rounds.tex) is learned by the network but needs exponentially many nonadaptive queries even for a fixed classification advantage.

| Target or question | More explicit criterion |
| --- | --- |
| [Gates on hidden majorities](raw-gates/) | Parity of a fixed number of hidden majorities succeeds for update exponents strictly above $1/2$. Majority of three growing majorities fails at every fixed exponent. A rank calculation distinguishes the two. |
| [One hidden count](raw-symmetric/) and [several counts](raw-blocks/) | Low-degree correlations and a Fourier cutoff determine the deadline under the stated rank conditions. Reversing parity at two central counts can change failure into success. |
| [Zero-one and biased labels](raw-diffuse/) | The bounded-junta criterion holds for all zero-one rules, signed labels with mean bounded away from zero and some balanced targets with many weak directions. |
| [Monotone rules with equal influences](raw-majority/) | Among odd rules of this kind, the learner succeeds precisely on those approaching majority. [A small asymmetry](raw-resonance/) can reveal periodic features of a second block count. |
| [Perturbed majority](raw-bias-transition/) | For arbitrary changes on a vanishing fraction of inputs, the size of the new mean label determines success, with a threshold at the inverse fourth root of dimension up to subpolynomial factors. |

A different [learned kernel](gradient-kernel/) arises when the first hidden layer is the narrow one and later matrices have explicit fan-in factors. The corresponding [circuit test](affine-bank/) uses products of affine thresholds. There is a sharp [rank test on the final gate](majority-gates/) when the hidden gates are majorities.

## Two feature changes and a growing number of hidden gates

[Two kernels learned by gradient descent](two-kernels/) gives a test for any signed labels using the labeled sample, Gaussian averages and a matrix exponential. Both hidden matrices have fan-in initialization. A large first update learns signs of linear forms. A second update trains on these new features. The readout then fits the resulting kernel. The three stages occur under the same learning rule.

- [Three-bit products](fan-in-gates/) with equally strong correlations give a scalar test in the sum of the oriented products. In the stated window the network learns ordinary majority and fails on a majority of three group majorities. The [population calculation](population-triples/) treats the limiting kernel separately.
- [Unequal correlations](cubed-vote/) produce weights proportional to the **cubes** of the individual gate correlations. This can prevent accurate prediction of a weighted majority.
- [Five-bit products](five-gates/) and [all fixed odd sizes at least five](odd-vote-time/) behave differently. A linear vote emerges with weights proportional to the corresponding odd power. For regular correlations, every fixed polynomial effective deadline has a positive MSE floor when the sample is sufficiently large for that deadline. Even vanishing sign error can coexist with this floor.
- [Changing the hidden variance](growing-parities/) to the geometric mean of fan-in and fan-out variances allows a majority of a growing number of parity gates of any fixed odd size at least three to be learned in three updates. This theorem uses a smaller range of gate counts.

## How long does information take to emerge?

The papers here track training in equal-width networks with additional output scaling. A characterization of the first transition leaves room for later changes.

| Training regime | Result |
| --- | --- |
| [A weak signal](small-correlations/) | In a model with an averaged readout, a bounded-degree correlation of inverse-polynomial size is necessary and sufficient for an inverse-polynomial MSE improvement under the stated choice of resources and rate. A small circuit can pass this test and still have sign accuracy close to chance. |
| [Odd rules](critical-odd/) and [three-bit XOR](tanh-xor/) | A trainable hidden matrix can accelerate learning substantially relative to the initial linearization. The two papers use different upper activations. |
| [Two hidden tanh layers](tanh-escape/) | Among rules with small individual bit correlations the fastest class approaches regular halfspaces. |
| [Three hidden tanh layers](affine-blowup/) and [the prediction curve](affine-curve/) | The product of three trainable arrays amplifies a small linear signal. The first strong successes at this scale approach signed bits. |
| [Learning the threshold](three-layer-votes/) | With another output multiplier, the same number of layers learns growing majorities. [Transitive rules](transitive-votes/) give a contrast with majority of majorities. |
| [Changing the vote](turning-votes/) and [a monotone criterion](moving-ridge/) | The direction of a linear score can change during training. For monotone rules with small influences there is a halfspace test on this time scale. |

## Repeated feature learning and the effect of depth

[Two rounds of bit correlations](saturation/) analyzes a split by the initial affine predictor followed by a split using conditional moments inside the groups. [Successive feature learning](successive-gates/) reaches the stable partition after any required fixed number of splits. The latter paper uses smaller input initialization and either a clipped activation or a modified Gaussian scale for tanh. Its positive result holds at polynomial sizes. Its converse uses a guarantee uniform over arbitrarily large upper widths and sample sizes.

Other papers start from the **lowest Fourier level** carrying signal on a bounded set of unknown input bits. The first gradient can encode the direction of a linear projection specified by this level. What gets through to the output depends on which layers saturate.

- The [first Fourier level](first-spectrum/) and [its deep version](deep-spectrum/) give criteria for which input patterns remain distinguishable in a regime with unequal widths.
- At equal widths the [first projection](first-projection/) and [finite direction test](finite-directions/) classify the groups that remain distinguishable after later updates. [Zero projections](zero-rays/), [balanced groups](ray-cancellation/) and [cancellation at greater depth](deep-cancellation/) require separate analyses. [Small changes in input units](input-gains/) simplify the test.
- [Adding a layer](depth-collapse/) can destroy a feature, and [the loss can persist](all-depth-collapse/) at every greater fixed depth. [An overly large step](overshoot/) can erase the signal even when a different parity with one more bit is learned.
- [Three hidden majorities](three-gates/) and [fixed odd parities](odd-parity/) give positive results at every fixed depth at suitable Gaussian scales. [Longer training](long-window/) gives cumulative error bounds and distinguishes sign accuracy from accurate values.
- For first-degree signals see [the linear test](linear-signal/), [learning a weighted vote](learned-vote/) and [unit Gaussian gain at all fixed depths](unit-linear/). The last includes majorities on unknown odd subsets of up to $d^{1-\xi}$ bits for every fixed $\xi>0$.

## General descriptions of the dynamics

[Uniform compression](compression/) places the functions reached under polynomial movement budgets in the class approximable by polynomial-size constant-depth majority circuits. The converse is about representation under those budgets. It leaves open which parameters gradient descent will reach.

The [Gaussian recursion](gaussian-recursion/) gives quantitative width requirements for tracking trajectories. For longer runs, [scalar probes](probe-dynamics/) give an implicit criterion under an exponential confidence requirement, and [a response integral](response-integral/) treats ordinary high probability above independent polynomial thresholds. These descriptions can be very expensive to evaluate.

The [equal-width papers](../comparable-width/) give criteria in several regimes, including a [hidden voting circuit](../comparable-width/hidden-triples/) for which two successive feature updates are necessary and a [test based on the distribution of a signed linear vote](../comparable-width/scalar-law/). A simple structural criterion for conventional scales with hidden layers much wider than the input and sustained feature learning in several layers remains open.
