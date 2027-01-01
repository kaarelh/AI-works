# When does a deep tanh network learn a monotone Boolean function on its first time scale?

[Paper](paper.pdf) · [Main results](source/intro.tex) · [Why a good projection must recover a threshold](source/shift.tex) · [Arbitrary labels](source/arbitrary.tex) · [Finite checks](verification/check.txt)

**Among monotone rules with small individual influences, the network learns precisely those that agree with a regular halfspace on almost all inputs.** Inputs are independent fair bits. The learner does not have to know the influence of each bit or even which direction it votes in. The result allows arbitrary coordinate sign flips and has a version allowing arbitrary changes on a vanishing fraction of the examples in the input cube.

The deadline gives rules with weaker initial correlations longer to learn, down to an explicit cutoff. The statement concerns test mean squared error on the values $-1,+1$. It leaves open what happens on much longer polynomial runs.

## The time and the criterion

Use the [three-layer voting model](../three-layer-votes/). The three hidden tanh layers have the same width $m$. Initialize all entries independently at Gaussian fan-in scales. Every update trains all four arrays at rate one on the same sample average of half squared loss. The readout dot product has a fixed multiplier $1/(RL\sqrt m)$, with $R$ proportional to $d^{1/4}$ and $L$ growing at most as fast as $\log\log(d+20)$. Sample size and width are arbitrary above independent polynomial thresholds.

Let $q$ be the norm of the vector of label correlations with the bits. A regular halfspace takes the sign of a linear projection with unit norm and maximum coefficient tending to zero.

- The initial amplification time used in the analysis is about $1.836 R^3 L/q$ updates. We allow another $R^2 L^b$ updates for any fixed $b>2$. For small $q$ we cap the deadline at the transition time for $q=0.64$. The deadline can use a sample estimate of $q$.
- For monotone targets with maximum influence $\delta$ satisfying $\delta L^{100b}\to0$, vanishing test MSE by that deadline is equivalent to $q^2\to2/\pi$, and to agreement with a regular halfspace except on probability tending to zero. The same criterion holds for MSE at the deadline. For $q\ge0.63$ the deadline can also be uncapped.
- The influence condition covers all polynomially small maximum influences with $L=\log\log(d+20)$. It covers any vanishing maximum influence by taking $L$ to diverge sufficiently slowly.

## What limits learning?

Even without monotonicity, the prediction throughout the first transition is approximated by a smooth function of a **single moving linear projection**, provided $q\ge0.68$, or $q\ge0.635$ with vanishing maximum absolute bit correlation. The direction can [change substantially during training](../turning-votes/). On monotone rules with small influences, fitting the labels that way forces the rule to be close to a threshold. No permutation symmetry of the target is required.

For arbitrary Boolean targets with vanishing maximum absolute bit correlation, the same halfspace characterization holds at the capped deadline if we require a [readout norm within any fixed factor of its minimum necessary scale](source/norm.tex) at some successful iterate. For every fixed $C\ge1$ we can take the best MSE among iterates with readout norm at most $C RL$. Ordinary gradient descent is unchanged.

## Does learning speed distinguish other rules?

[The final theorem](source/rates.tex) covers arbitrary Boolean rules whose maximum influence is at most $d^{-\tau}$ for some fixed $\tau>0$. Allow $u R^2 L^2$ updates after the amplification time, up to the same capped deadline. There is no readout norm constraint.

- If $q^2\to2/\pi$, the best test MSE so far tends to $e^{-2u}$ at each fixed $u\ge1$.
- If $q$ stays below $\sqrt{2/\pi}$ by a constant, the best MSE is at least a constant times $1/\log(2+u)$ with high probability, simultaneously for $1\le u\le L^{b-2}$.

The lower bound uses analytic continuation of the individual smoothed tanh profiles. It leaves open whether the slower rules can reach vanishing error at some rate in this time window.

## Proof and reproduction

The comparisons use [How three tanh layers learn a vote](../three-layer-votes/) and [the transitive case](../transitive-votes/). The paper gives the moving-direction analysis, the threshold obstruction, and the extensions beyond monotone labels.

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with NumPy. The checks verify the numerical growth inequalities by rational arithmetic, test the monotone projection and shift estimates on a finite cube, and check the balance and energy identities of the moving-direction equation. The theorem has no Lean formalization.
