# What determines the next feature?

[Reading guide](README.md) · [General theorem](general-discoveries/paper.pdf) · [Three possible delays](second-clock/paper.pdf) · [How much of the optimum?](phase-distance/paper.pdf) · [Changing degrees](degree-return/paper.pdf) · [Optimal local gain](late-optimum/paper.pdf) · [Verification](verification/)

Suppose one neuron in a very wide network has learned a useful rule. Can the network find another? There are several questions here. **Can training still improve? When? Which feature will it learn? How good a choice is that?** They have different answers.

## A test for further improvement

Take independent uniform sign inputs in dimension $d$. The network predicts

$$
F(x)=\sum_{i=1}^m a_i \tanh(w_i^\top x)
$$

with no biases. The initial entries are independent Gaussians with variance $1/d$ in the hidden layer and $1/m$ at the readout. We train every parameter simultaneously by full-batch gradient descent on half the mean squared error. Each update uses the same set of $n$ independent labeled examples.

Fix an odd $k\ge3$. The main regime has $m=\lceil d^{k-1+\alpha}\rceil$ for $0<\alpha\le0.01$, $n\ge d^{k+\epsilon}$ for fixed $\epsilon>0$, and one shared step size $0<\eta\le d^{-200k}$. The sample size and reciprocal step size must be polynomially bounded. Taking $\epsilon<\alpha$ and $n$ near its lower bound gives more parameters than examples. The exponents are impractical. All elapsed times below count updates times step size.

After the fast initial fit the ordinary neurons collectively account for the odd Fourier levels below $k$. Later a few neurons move much farther and specialize. When these neurons have settled, write $\Psi$ for their joint prediction and $f$ for the conditional mean label. The other neurons fit the lower levels of $f-\Psi$. Let $A$ be the remaining odd residual, including all levels from $k$ up. Form the polynomial

$$
 Q(u)=\frac{1}{k!}\mathbb E\left[A(X)(u^\top X)^k\right],
 \qquad \lambda=\max_{\lVert u\rVert_2=1}|Q(u)|.
$$

Its coefficients on products of $k$ distinct inputs are exactly the residual Walsh coefficients. The overall sign used to orient a neuron can vary between papers and is immaterial for this test.

Under the [general recursion theorem](general-discoveries/), with probability tending to one as $d$ grows, these three statements are equivalent after **each** of any fixed number of completed fits.

1. The limiting residual polynomial is nonzero.
2. An optimizer with access to the distribution can lower test mean squared error by a constant by moving every hidden row at most $m^{-1/(2k)}$ from its **current** position and adjusting readouts freely.
3. Continuing gradient descent lowers test mean squared error by a constant in a further $O((d/\log m)^{k-1})$ time.

Here a constant can depend on the fixed task. The local optimizer and gradient descent use different resources. The optimizer can coordinate all the neurons using full information. Training sees examples and can move one neuron much farther. The radius comes from the size of the first useful Taylor term. If shifts of size $r$ produce correlations of order $r^k$ per neuron, their combined effect at bounded readout norm can be of order $\sqrt m\,r^k$.

### What needs to be checked to repeat the test?

The theorem allows a fixed number of distinguished bits and dense weighted sums of the remaining bits. To use it one checks two properties of a population problem whose dimension stays fixed as the network grows.

1. **Directions.** At each critical point of $Q$ on the unit sphere where its value is nonzero, the spherical Hessian must be invertible. If both $Q$ and its gradient vanish in a direction, all the earlier polynomials on that branch must vanish there too. There are separate proofs for some exceptions, including [orthogonal tanh rules](aggregate-directions/).
2. **Joint fitting.** For each candidate direction, let the new neuron and all previous ones adjust together by gradient flow, after projecting out the lower degrees. An extra independent Gaussian coordinate represents the new neuron's initial weights outside the signal variables. The flow must converge to a stationary point with a positive definite Hessian. At this stable fit all weights on the extra coordinate must vanish. To predict just the next gain one can omit this check for the arriving neuron. To iterate the test one needs the new fit.

The theorem derives the order and a lower bound on the time between successive discoveries from the target and the initial weights.

### Can the local test miss a real opportunity?

For [arbitrary bounded labels](unrestricted-directions/), the equivalence still holds at a regular observation if every remaining hidden row has moved by at most a constant times $\sqrt{\log m/d}$ from initialization. A neuron that almost won an earlier competition can exceed this scale. The fixed signal model above allows such movements.

The distinction matters for targets that change with dimension. In a [Boolean example](weak-trigger/) on $O(\log\log m)$ bits, take a residual cubic of strength $(\log m)^{-1/4}$ after the first fit. At radius $m^{-1/6}$ the best possible local improvement in test mean squared error is $\Theta(1/\sqrt{\log m})$. Yet gradient descent gets a constant improvement in a vanishing fraction of the time it took to learn the first feature. The runner-up has already moved far enough for this weak cubic to carry it to a strong degree-five signal.

## Can the number of discoveries grow?

Yes, for a [Boolean vote](clean-vote/) built from $q$ unknown disjoint groups of five bits, with $q\to\infty$ and $q\le(\log d)^{1/100}$. Each group contributes a fixed score. The only label is the sign of their sum. Ordinary training learns one group at a time. Here each gain vanishes, so a test for constant improvement would miss the individual discoveries.

At each stage with at least one group left, the next discovery decreases test mean squared error by about $2/(\pi q)$. The [local optimization calculation](stage-optimum/source/examples.tex) gives a gain of order $1/q$ at radius $m^{-1/6}$ throughout those stages, falling to $o(1/q)$ after the last one. While the number of remaining groups tends to infinity, the comparison becomes precise. For a fixed $u\ge 1$ the ratio

$$
\frac{\text{best gain with per-row radius }u m^{-1/6}}
     {\text{gain from the next completed discovery}}
\ \longrightarrow\ c u^6,
\qquad c\approx 0.288409.
$$

Thus a radius of about $1.23\,m^{-1/6}$, using $u=c^{-1/6}$, matches the next gain to leading order. This compares values. Training can move one row much farther, and the optimizer can spread its changes across many groups. The numerical factor is specific to this vote.

## Why the residual does not determine the next winner

Before the first neuron grows large, other neurons move too. Some narrowly lose the race. Their input weights still point partly toward the first feature even when the corresponding label correlations have disappeared. One must keep these starting positions for the next competition.

For example, there are real-valued learning problems with [the same limiting residual and the same optimal local gain](ordered-discoveries/) in which one can prescribe **any order** of the remaining rules by choosing which feature is learned first. For Boolean labels the construction matches any fixed number of low Fourier levels. Even the probabilities can be controlled. [Changing only signs in earlier rules](history-bias/) can make either of two remaining features win with probability above 99%.

The population calculation has two steps. Between fits, to leading order, a small candidate at scaled position $y$ follows a velocity proportional to $Q(y)\nabla Q(y)$. A correction accounts for the lower degrees the network is continually fitting. Once one row has moved far enough, a joint gradient flow for that neuron and the earlier ones describes the fit. The older neurons are free to change. Recompute $Q$ and continue with the surviving positions. The [main theorem](general-discoveries/source/main.tex) specifies when this procedure follows training. The [competition equation](general-discoveries/source/equation.tex) gives the corrections, which can affect the winner.

## How long does a second discovery take?

After a stable first fit with nondegenerate first maxima, the [second discovery theorem](second-clock/) needs no regularity assumption on the second residual polynomial $B$. Put $L=\log m$. Evaluate $B$ at the directions maximizing the first polynomial, identifying simultaneous sign reversals.

| Test | Additional time relative to the first discovery scale |
|---|---|
| $B$ is nonzero at some first peak | Order $1/L$ |
| $B$ vanishes at all first peaks and has nonzero gradient at one | Order $(\log L)/L$ |
| $B$ and its gradient vanish there, and $B$ is nonzero elsewhere | Constant order |
| $B$ is identically zero | No constant improvement in any fixed multiple of this scale |

In the first case an earlier near miss is already moving along a useful direction. In the second, training amplifies a small angular deviation. In the third, even the most advanced candidates can remain effectively stationary. The fastest remaining trajectory can then be found by optimizing over the positions reachable at the first fit. The paper gives limiting laws for the three delays.

## Can the next degree go down?

Yes. A [Boolean example](degree-return/) gives three successive constant gains with the same training set and step size.

| What the next neuron learns | Critical distance per hidden row | Time to the next gain, up to factors of constant order |
|---|---|---|
| A tanh rule on one block | $m^{-1/6}$ | $(d/\log d)^2$ |
| A signal starting at degree five on a second block | $m^{-1/10}$ | $(d/\log d)^4$ |
| The cubic error introduced by fitting that signal | $m^{-1/6}$ | $(d/\log d)^2/\sqrt{\log d}$ |

The last neuron is the runner-up from the degree-five competition with probability tending to one. The last delay has a random leading factor. The example works for every fixed pair of odd degrees $3\le k<l$ in the order $k,l,k$. It proves three improvements and leaves open the eventual accuracy on the whole truth table.

**Why does the return to degree three save a factor of $\sqrt{\log m}$?** Consider a neuron growing along a maximizing direction. Write $r$ for its signal length divided by $\sqrt{2\log m/d}$. In the leading equation for degree $j$, the remaining time is proportional to $r^{-(2j-2)}$ in that degree's time units. At the first degree-five arrival the runner-up would need only about $1/\log m$ more of the degree-five time unit to arrive. So $r^{-8}$ is of order $1/\log m$. Switch to the cubic equation in the same direction and its remaining time in cubic units is proportional to

$$
r^{-4}=\sqrt{r^{-8}},
$$

which explains the speedup. The [proof for the network](degree-return/source/race.tex) also controls the directions, the other candidates and the time taken by the intervening fit.

One can see how slowly this asymptotic can set in even in a scalar model. Start $m$ independent candidates at radii $|G_i|/\sqrt{2\log m}$ with standard Gaussian $G_i$. Normalize the degree-five and cubic times to be exactly $r^{-8}$ and $r^{-4}$. If $T_1,T_2$ are the two smallest degree-five times, the normalized return delay is $\sqrt{(\log m)(T_2-T_1)}$. In the limit it has the law of $2\sqrt E$ for a unit exponential $E$.

To see this, transform each $|G_i|$ to its upper-tail probability. The two smallest such probabilities $U_1<U_2$ are the first two order statistics of independent uniforms, so $U_1/U_2$ is uniform and $mU_2$ stays of constant order in probability. Expanding the Gaussian tail at these two points gives $(\log m)(T_2-T_1)=4\log(U_2/U_1)+o(1)$ in probability. Taking the square root gives the limit.

The [numerically calculated median](verification/scalar_delay.txt) of the normalized delay is 2.37 at a million candidates and 1.67 in the limit. The [calculation](verification/scalar_delay.py) integrates the Gaussian order statistics. It illustrates the scale of the effect without simulating network training.

The [recursion with changing degrees](degree-return/source/tree.tex) gives a broader test. At each fit and each odd $i$ from $k$ through $l$, ask whether **any** residual level from $k$ through $i$ is nonzero. This is equivalent to a constant local improvement at radius $m^{-1/(2i)}$ and to a constant gain from training in additional time $O((d/\log m)^{i-1})$. Here each readout may also change by the stated radius. The example allows free readouts. The theorem requires cancellations among lower coefficients as well as conditions on the directions and joint fits. It uses $n\ge d^{l+\epsilon}$ examples, **more than the parameter count**.

An [increase in degree](changing-degrees/) can change the role of the first near misses. Even a [singular zero](singular-reuse/) can give a logarithmic speedup, with every fixed losing rank having a positive limiting chance to win next. The second field grows faster with radius at the higher degree, which can outweigh the small angular error left after the first competition. At the [boundary](singular-boundary/) a large near miss and a new candidate can both have a chance to win on the same time scale.

## How good a choice does gradient descent make?

Compare the training trajectory with the best move from the previous fit, including movement during the wait. Take the Euclidean distance moved by each neuron, including its readout, and combine these distances across neurons with the $\ell^p$ norm. The [whole-phase comparison](phase-distance/) works for

$$
 2(k-1+\alpha)\le p\le 2k.
$$

At small radius $s$ the best gain has leading term $\kappa\lambda^2s^{2k}$ for an activation constant $\kappa$. If the next neuron arrives along $e$, training attains the fraction

$$
 \frac{|Q(e)|^2}{\lambda^2}
$$

to leading order, on the training set and on fresh data. Take large dimension first, then small radius. This is one for [orthogonal dense teachers](aggregate-directions/). It can be arbitrarily small for [three weakly correlated teachers](correlated-rules/), even when training eventually learns all three.

The metric and order of limits matter. In total Euclidean distance, motion of the other neurons during a long wait can use the whole budget [before a feature emerges](stage-tangent/). At [radii comparable to a typical initial projection across the network](critical-distance/), coordinated moves can outperform even a neuron moving in the best direction. And a separate radius on each row gives a [different optimization problem](stage-optimum/).

For a separate radius $r=u m^{-1/(2l)}$ per row, the [optimal local gain](late-optimum/) depends on which lower odd levels of the random prediction can be canceled. At level $t<l$ compare $mr^2$ to $d^{t-1}$. A polynomial excess lets a small reserve of neurons cancel that level. A polynomial deficit leaves an unavoidable cost. At equality one trades off signal and cancellation. For bounded labels, $n/(mdr^2)\to\infty$ suffices for empirical near-minimizers to have near-optimal test loss under the paper's assumptions. At initialization this threshold is [sharp for a guarantee covering every empirical near-minimizer](late-optimum/source/sharp.tex) across all bounded label laws. It is a guarantee about an optimizer restricted to this neighborhood, separate from how many examples ordinary gradient descent needs.

## What still needs explaining?

The strongest recursion needs stable fits. A [counterexample to automatic loss of initial noise](retained-noise/) shows how fitting can complicate the story. An initially diffuse noise direction can [concentrate on a single input bit](bit-selection/) even though that bit has vanishing individual influence on the label. In [one explicit example](noise-feature/) the next neuron helps correct an error involving that bit. A comparison based only on the original signal variables would miss it.

Even when initial noise disappears, a third neuron can [point back toward the first rule](repeated-rule/). In a [degree-five example](return-barrier/) the three-neuron population flow used in the fitting test cannot recover the missing teacher without an increase in loss. The actual wide network still has other neurons available for later discoveries.

The results concern particular training windows and mostly a single hidden layer. They do not give a general distribution on circuits ordered by size, a guarantee for all small circuits, or a characterization at practical step sizes. A central open problem is to replace the conditions on each joint fitting flow by a direct test on the label function.
