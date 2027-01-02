# When does gradient descent discover a circuit?

[**Successive discoveries**](SUCCESSIVE-DISCOVERIES.md) · [**Local optimization and training**](local-gain/paper.pdf) · [**The first nonlinear feature**](wider/paper.pdf) · [**Which functions are nearby?**](local-tensors/paper.pdf) · [**A hidden Boolean circuit**](ballots/paper.pdf) · [**The order of learning**](choice/paper.pdf) · [**Two equally wide layers**](two-powers/paper.pdf) · [Checks and limitations](verification/)

Consider a fully connected network trained to predict one final answer. Can the way it learns tell us which intermediate computations it will acquire? In some cases we can predict **which gates individual neurons will learn, in which order, and how much the answer will improve after each discovery**.

The [shortest route to the main comparison](local-gain/) starts with an apparently much more powerful learner. Give it the whole truth table, let it change every readout arbitrarily, and let it move every hidden row by at most $m^{-1/(2k)}$ from Gaussian initialization. Here $m$ is the width and $k$ is the next odd degree after the lower degrees have been fitted.

**Can it improve by a constant over those lower degrees?** In the width and sample range of the theorem, ordinary gradient descent on examples can do so in its first nonlinear training window if and only if this local optimizer can. The best local correlation with the residual even determines when the improvement occurs. The two solutions can look quite different. The local construction coordinates many small moves, while training can concentrate the new rule in one neuron.

**What happens after the first discovery?** At a stable fit, recompute the correlations of the residual. Under [conditions on the directions and joint fits](general-discoveries/), the same local test works after each of any fixed number of discoveries. But [the same residual can lead to any order](ordered-discoveries/) because the remaining neurons have moved, too. The [guide to successive discoveries](SUCCESSIVE-DISCOVERIES.md) explains how to predict the time, the winner and the fraction of the optimal local gain that training achieves.

**Does training always progress to higher degrees?** A [deterministic Boolean example](degree-return/) gives gains at degrees three, five and then three again. A neuron fitted to the fifth-degree signal introduces a cubic error. That error gives the next neuron something useful to learn.

## A hidden graph

Hide some five-by-five arrays among the input bits. Every row and column votes by majority, except that unanimity reverses the answer. The label tells us whether the rows or the columns cast more positive votes in total, with a fixed rule for ties. The learner sees the bits in scrambled order and one label per example.

A [single hidden layer of tanh neurons](ballots/) learns this rule. Each array contributes ten gates. With probability tending to one, a different neuron specializes in each gate. **The learned weights reveal every group of five bits, including the signs.** Taking the sign of the ordinary network output gives vanishing test error. Reading the circuit out of the weights and applying its tie rule gives an exact algorithm on every input.

The arrays are an example of a graph with one gate at each vertex. Each input bit is shared by two gates with opposite signs. That cancels their linear correlations. The proof shows that the strongest cubic correlations identify precisely the individual vertices, even in the presence of all the overlaps.

**What does squared loss learn here?** The prediction approaches a multiple of the vote total. Its sign is usually right, but its magnitude varies. Its mean squared error against the binary label tends to $1-2/\pi$, about 0.363. Other examples below give vanishing error in the numerical values themselves.

## The experiment and its limits

The array theorem illustrates the training setup. The width and time scales below are for its cubic regime.

- Draw $d$ independent uniform signs as input. Use one sample of $n$ independent labeled inputs throughout training.
- Initialize all weights independently as centered Gaussians of variance one over fan-in. Use $F(X)=\sum_i a_i\tanh(w_i^\top X)$, with a direct linear readout and no biases. Full-batch gradient descent updates **every** entry at one fixed rate on half the mean squared loss.
- Take width $m=\lceil d^{2+\alpha}\rceil$ for fixed $0<\alpha\le0.01$ and $n\ge d^{3+\epsilon}$ for fixed $\epsilon>0$. At the lower end of that sample range with $\epsilon<\alpha$, there are polynomially more parameters than examples.
- Elapsed time is the number of updates multiplied by the step size. The proofs allow very small inverse-polynomial steps, for example $\eta=d^{-600}$ here. All resources are polynomial, with impractical exponents. For the array theorem the number $q$ of gates grows to infinity with $q\le(\log d)^{1/100}$, and an observable stopping rule ends training at time of order $q d^2/(\log m)^2$.

These are asymptotic results. Different papers specify different widths, sample sizes and deadlines. In particular, counting parameters can obscure a major limitation. When **the width itself** is polynomially larger than the sample, with $n\ge d$ and $\eta\le m^{-30}$, an [obstruction at every fixed depth](sign-floor/) rules out even vanishing sign error at **any** iterate for **any** Boolean target. This includes a single bit. Training still converges to an interpolator.

## What plays the role of a local circuit prior?

Imagine trying many small moves, fitting the easiest feature, then repeating on the remaining error. Three results make parts of that picture precise.

1. **The first direction.** At width $m=\lceil d^{k-1+\alpha}\rceil$ for a fixed odd $k\ge3$, look at correlations of the label with products of $k$ distinct bits. Form the polynomial

   $$Q(u)=\sum_{|S|=k}\mathbb E\left[Y\prod_{i\in S}X_i\right]\prod_{i\in S}u_i.$$

   Put $\lambda=\max_{\lVert u\rVert_2=1}|Q(u)|$. In the [first nonlinear transition](wider/), training beats the fit to the lower odd degrees by a constant in test mean squared error **if and only if** $\lambda$ stays bounded away from zero. This means there is a sufficiently large fixed budget in units of $(d/\log d)^{k-1}$, using the paper's stopping rule. The first row to move far points near the maximum in value. The leading time scales as $\lambda^{-2}$. The result uses $n\ge d^{k+\epsilon}$ and $\eta\le d^{-200k}$. A further one-neuron flow determines whether the error vanishes. The [local comparison](local-gain/paper.pdf) comes from the identity $\mathbb E[(Y-P(X))(u^\top X)^k]=k!Q(u)$ for the lower-degree prediction $P$. The degree-$k$ Taylor term of a small weight shift can use this correlation. Summing over $m$ neurons with a readout of norm one gives a factor of $\sqrt m$, which balances the $k$th power of the shift at radius $m^{-1/(2k)}$.

2. **Competition among many gates.** In a [Boolean vote over hidden blocks](beyond-taylor/), each block has five strong inputs and a growing group of weak inputs. Its score is a tanh of their weighted sum with the linear part subtracted, normalized to have variance one. Perturb the voting weights to $1+\xi_j/\log m$ with bounded centered offsets. The [entire order of discovery](choice/) approaches the following law in total variation. Pick a remaining gate with probability proportional to $\exp(\xi_j)$, remove it, and repeat. A difference of one in the offsets gives about a 73% chance of going first in that pair. At calibrated times when a fraction $p$ of the gates have been learned, sign error approaches $\arccos(\sqrt p)/\pi$.

3. **A previous fit can change the order.** In a [sum of hidden neurons](cascade/), weaker rules can move ahead of stronger ones when we add vanishingly small connections to the strongest rule. The neurons that came closest to learning the first rule have already increased their weights on the other inputs. Once the winner fits the first rule, the residual redirects these same runners-up. The paper gives a family in which we can obtain any order of the remaining rules this way. It also predicts the joint law of the waiting times.

These probabilities describe random initialization on a given prediction problem. They depend on the labels, the geometry of the candidate directions and the history of training. A general law assigning probabilities to circuits by size, or a sample bound for learning every small circuit, remains open. The [five-bit examples](five-bits/) already distinguish equally small implementations on the first training window.

## Which functions are near a random network?

A complementary [characterization for arbitrary real targets](local-tensors/) asks which functions can be approximated if every hidden row stays within a prescribed distance of its initial value. Consider maximum distance $d^{-1/4}$, polynomial width $m$, and $q$ proportional to $d$. In this table the ratio of $m$ to the stated threshold must go to infinity for vanishing mean squared error, and this suffices. All named bits are distinct except where a bit is reused explicitly.

| Target | Width threshold |
|---|---|
| $X_1X_2X_3$ | $d^{3/2}$ |
| $X_1\sum_j U_jV_j/\sqrt q$ | $d^2$ |
| $\sum_j U_jV_jW_j/\sqrt q$ | $d^{5/2}$ |

The last two targets have equally many terms of the same degree and magnitude. **Sharing one input across the terms saves a factor of $\sqrt d$ in width.** More generally, the criterion assigns a cost to expressing a target as a sum of products of lower-degree polynomials. Splitting a term into more factors can reduce that cost. The theorem allows arbitrary readout weights or a common rescaling of the initial readout.

For [classification by sign](margin-sign/), a fixed odd Boolean function on a fixed number of relevant bits pays for its **polynomial threshold degree** $r$, the smallest degree of a polynomial with the right signs everywhere. At the same radius, the sharp width condition is $m/d^{r/2}\to\infty$. Take the majority of three disjoint two-bit parities and multiply by a seventh bit. Its threshold degree is three, but its Fourier degree is seven. The width thresholds are $d^{3/2}$ for signs and $d^{7/2}$ for values.

This threshold also constrains training. At width proportional to $d^2$, no procedure that keeps every hidden row within $d^{-1/3-\epsilon}$ of initialization can learn three-bit parity to vanishing sign error with high probability for fixed $\epsilon>0$. The [training theorem](wider/) shows that gradient descent itself moves a row by a constant.

The description of functions near initialization also leads to a [sample bound for constrained empirical risk minimization](local-tensors/source/corollaries.tex) with clipping. It leaves open whether ordinary gradient descent finds every inexpensive representation.

## Does a linear model at initialization explain the results?

For the [growing block vote](beyond-taylor/paper.pdf), the trained sign has vanishing error, while **every fixed-order Taylor model at initialization has a positive error floor**, even with polynomially many neurons and the best possible coefficients. The comparison also permits arbitrary polynomials of fixed degree and standard deterministic neural tangent or Gaussian process kernel sections at polynomially many independent sample inputs. The error floor can depend on those fixed choices. The result concerns thresholding the score. It does not address every inference algorithm one could build with a Gaussian process.

At other scales a degree cutoff alone describes the leading prediction. With one hidden layer and $d^k\ll m\ll d^{k+2}$ for odd $k$, separated by polynomial factors, an [earlier training window](higher-powers/) gives the projection onto all odd Fourier levels through $k$. The nonlinear transition in item 1 can occur much later. The odd degrees reflect the symmetry $F(-X)=-F(X)$ in the absence of biases.

There is also an [exact comparison of two Boolean targets](spectrum/). They have identical Fourier weight at every degree, hence the same noise stability and the same expected squared error for every linear smoother invariant in law under input sign changes and permutations. Only one gets a constant improvement from gradient descent on the first discovery timescale.

## Reading by question

### Can the local optimization test be repeated?

The [guide to successive discoveries](SUCCESSIVE-DISCOVERIES.md) explains how these results fit together. The usual comparison is between training on examples and an optimizer that knows the distribution and can change each hidden row by a prescribed small distance.

| Paper | Question and result |
|---|---|
| [A criterion for successive discoveries](general-discoveries/) · [PDF](general-discoveries/paper.pdf) | At each of any fixed number of stable fits, a nonzero residual polynomial, a constant local gain and a constant gain by further training are equivalent under two angular tests and a joint fitting condition. The proof derives the gaps between arrivals. |
| [Three possible delays](second-clock/) | A nonzero correlation, a simple zero and a singular zero at earlier peaks lead to three different time scales for the second gain. No second fitting test is needed. |
| [Discoveries at different degrees](changing-degrees/) | One training run can learn at degree $k$ and later improve on a residual at a higher odd degree $l$. Exact cancellation hypotheses and a larger sample are used. |
| [When the degree goes down again](degree-return/) · [PDF](degree-return/paper.pdf) | The local comparison repeats across changes of degree under explicit tests. A deterministic Boolean example has three successive gains at degrees $k,l,k$ for every fixed odd $3\le k<l$. |
| [Higher-degree timing](singular-reuse/) and [the boundary case](singular-boundary/) | When the new correlation and its gradient vanish along the old direction, a higher degree can still give a speedup. The boundary law can have both a continuous part and a point mass. |
| [The cubic criterion](next-gain/) and [cubic recursion](regular-transitions/) | Detailed derivations for $k=3$ on fixed bits. The first treats a gain after a regular history. The second follows the joint fits, including some degenerate maxima. |
| [Every fixed odd degree](successive-degrees/) and [arbitrary directions](unrestricted-directions/) | The next gain needs no isolated next winner. The second paper allows arbitrary bounded labels under conditions on the previous movements of the remaining neurons. |
| [A weak trigger](weak-trigger/) | When the label varies with dimension, training can get a constant gain even though the local optimizer's gain tends to zero. |

### How good is the best local change?

| Paper | Question and result |
|---|---|
| [Optimal local fit](stage-optimum/) and [readout restrictions](stage-readouts/) | A variational formula for the best gain after earlier neurons have specialized, and how the available changes to the readouts affect the radius. |
| [Local gain at a higher degree](late-optimum/) | The optimal cost of a new signal depends on which random Fourier levels can be canceled at the allowed radius. At initialization the paper gives a sharp sample threshold for all empirical near-minimizers to achieve near-optimal test error. |
| [Distance from the last fit](phase-distance/) · [PDF](phase-distance/paper.pdf) | A sharp range of norms across neurons gives the fraction of the optimal gain achieved on the next discovery, including the waiting period. |
| [Euclidean movement](stage-distance/) and [first exit from a small ball](stage-tangent/) | The first gives an exact one-new-neuron optimizer in the small-radius limiting problem and compares late growth. The second measures how small movements during the wait can use up the entire budget. |
| [One neuron or the whole network?](critical-distance/) | At an intermediate radius, improving many rows together can beat even the best direction for a single neuron. |
| [Waiting for a feature](waiting-distance/) and [many simultaneous moves](dense-distance/) | How the fraction of the optimum achieved by training changes with the radius and with the exponent used to combine distances across neurons, up to a maximum per neuron. |
| [Counting stable centers](stage-centers/) | Only polynomially many possible well-conditioned old fits on independent signs under fixed parameter and curvature bounds. On Gaussian inputs the bound is dimension independent. |
| [Empirical optimization](stage-samples/) | At the cubic radius the sample threshold for uniform agreement of raw empirical and population squared errors is $d m^{2/3}$ up to logarithms. |
| [Optimal sample use](stage-learning/) and [a polynomial-time algorithm](stage-algorithm/) | Matching the population optimum to vanishing excess at initialization requires and suffices that $n/d^{k-2}$ diverge. For fixed accuracy the algorithm uses $O(d^{3/2}\log d)$ examples at $k=3$ and $O(d^{k-2})$ at fixed odd $k\ge5$. |

### How does the past affect the next feature?

| Paper | Question and result |
|---|---|
| [Identical residuals](ordered-discoveries/) and [arbitrary preferences](history-bias/) | Earlier fits can prescribe the order or the probabilities of later choices even with the same remaining target and the same limiting local gain. |
| [A weaker feature wins half the time](random-branch/) | A deterministic Boolean example. Even a unique strongest residual direction can lose with probability approaching one half. |
| [Near misses](memory-law/) and [angular fluctuations](delayed-law/) | Limiting competitions for rapid successive discoveries and for the longer delay at a simple zero. |
| [Generic cubics](generic-discoveries/), [higher odd degrees](generic-degrees/) and [Hermite corrections](hermite-discoveries/) | Regularity and order laws for candidate motions. The genericity results concern continuous families of label coefficients under the respective dimension and derivative tests. |
| [Stable fits on bits](capture-minima/) and [mixed inputs](aggregate-capture/) | Tests for nondegeneracy and loss of the initial Gaussian noise component at a local minimum. |
| [A mixed fit](retained-noise/) and [concentration on a bit](noise-localization/) | A Gaussian signal can retain noise. For actual signs a fourth-order effect breaks the symmetry between noise directions in the population flow. |
| [Selection in a trained network](bit-selection/) and [the next fit](after-bit/) | A neuron selects a random bit with negligible individual relevance to the target. The bit can then act as a new signal variable. |
| [A concrete teacher](noise-feature/) and [time to select a bit](bit-time/) | A symmetric teacher makes training select a noise bit, keep it, then use a second neuron to correct part of the resulting error. The selection time has Gumbel fluctuations. |

### When are all the teachers recovered?

| Paper | Question and result |
|---|---|
| [Diffuse rules on blocks](diffuse-degrees/) | At fixed odd degree $k$, recover all the teachers even with up to $k-3$ bits shared per pair under the stated spread condition. |
| [Shared inputs](shared-order/) and [reuse at higher degrees](reuse-degrees/) | Recovery on overlapping sets of inputs including every fixed simple regular graph of sufficiently high degree, with one bit per edge. |
| [Weighted sums of bits](aggregate-directions/) | A general comparison for a fixed number of signs and dense weighted sums, with recovery for orthogonal tanh teachers. |
| [Consistent rankings](correlated-rules/), [arbitrary positive overlaps](arbitrary-overlaps/) and [random order](random-order/) | Recover all the teachers for sufficiently weak fixed positive correlations, including ties. The more detailed order results identify when different rankings matter. |
| [Signed overlaps](signed-overlaps/) | With shrinking correlations of either sign a winner can come from far back in the initial ranking. Even the third winner can have a power-law rank with any positive exponent. |
| [Transition between learning orders](crossover-order/) | The limiting competition when overlaps shrink on the scale $(\log m)^{-1/(2k-2)}$. |
| [Returning to an earlier rule](repeated-rule/) and [a barrier to recovery](return-barrier/) | With mixed signs, the third neuron can point toward the first rule. At degree five, the resulting three-neuron population flow can be trapped. The eventual outcome with more neurons is open. |


### Width, time and degree

| Paper | What it establishes |
|---|---|
| [Wider networks](wider/) · [PDF](wider/paper.pdf) | Extends the [first-feature characterization](first-feature/) to $c d^{k-1}\le m\le d^{k-\delta}$. The [extension to smaller widths](wider/source/narrow-all.tex) reaches $d^{k-2+\delta}$ for parity and other targets with a sufficiently weak preceding odd level. The test for the first improvement is explicit. The criterion for vanishing error uses the resulting one-neuron trajectory. |
| [Linear prediction](linear-window/) and [higher degrees](time-window/) | For $d^k\ll m\ll d^{k+2}$, with polynomial gaps and polynomially more samples than neurons, the projection through odd level $k$ persists through time $\min(n/d,m^2/d^{k+1},d^{k+1})$ divided by a power of $\log d$. The [second theorem](time-window/source/boundary.tex) locates the onset of larger row movements under weaker assumptions on the sample and width at that onset. |
| [Additional linear layers](higher-powers/) | The same early degree cutoff with trained linear layers between tanh and the readout. |
| [Two equal tanh widths](two-powers/) · [PDF](two-powers/paper.pdf) | At width $d^{k+\beta}$ rounded up, $0<\beta\le 1/4$, and $n\ge m d^\epsilon$, the raw prediction learns the odd part of the conditional mean in mean square if that part has vanishing Fourier mass above odd degree $k\ge3$. This is a sufficient condition. See [degree three](two-tanh/) for the matrix calculation in a special case. |
| [Fewer examples than neurons](sign-floor/), [the surviving prediction](sample-gap/) and [very high width](very-wide/) | An obstruction at any fixed depth, a more precise prediction formula in one layer, and the role of the sample's own degree cutoff. |
| [Sharp comparisons at initialization](exact-sign/) · [PDF](exact-sign/paper.pdf) | On the hidden graph, even the best score in the span of initial neurons and derivatives through second order gives about 9.75% sign errors at the stated width. The paper also computes how the best error depends on the distance each neuron may move. These are existence results about predictors. |

### What can the first moving neuron do?

| Paper | Question or example |
|---|---|
| [Parity](parity/), [smaller samples](sample-size/) and [a narrower three-bit network](three-bits/) | When does mean squared error fall from one to zero on an unknown product of signs? The [single-neuron analysis](single-neuron/) and [interval proof](monotonicity/) give convergence for ordinary tanh on three, five and seven signs, and for sufficiently small fixed slopes at every fixed odd degree. |
| [A factored input matrix](mix/) | A linear layer before tanh can speed up three-bit parity learning by a polynomial factor at the same learning rate. |
| [A cubic statistic](cubic-direction/) and [higher-order correlations](tensor-direction/) | A characterization for narrower widths when lower odd correlations vanish. |
| [The first winner](selection/) and [slow discovery on paired bits](paired-peaks/) | How do the curvature and dimension of the set of maxima affect selection? Which functions on pairs are slowest? |
| [Vanishing linear signal](rigidity/) and [multiplication by two hidden bits](masked/) | At the first cubic transition with vanishing linear mass, vanishing raw squared error is equivalent to approaching a signed product of three bits. |
| [Boolean limits](necessary/) and [overlapping sums](sparse-sums/) | What can a single neuron with a linear correction represent? When would several local gates be forced to act like just one? |
| [Four bits](four-bits/) and [five bits](five-bits/) | All odd rules on four bits work. On five bits there are even linear thresholds that the first transition misses. These papers include versions with a hidden bias. |
| [Symmetric rules](symmetric/) and [majority of any size](all-majority/) | A complete test under permutation symmetry after changing signs. For a growing number of relevant inputs, only rules approaching signed majorities work. |
| [Three-bit majority](majority/), [small juntas](juntas/) and [large majorities](large-majority/) | At slightly smaller width the initial linear fit can speed up a subsequent nonlinear discovery. |
| [Weighted votes](weighted-votes/) and [nine bits](nine-bits/) | A diffuse component allows a range of unequal weights. In one finite example a single moving neuron learns the exceptions that both linear and cubic projection miss. |

### How do several discoveries fit together?

| Paper | Mechanism |
|---|---|
| [Successive discoveries](successive/) · [PDF](successive/paper.pdf) | A fixed sum of disjoint rules. Check the optimization problem for just one gate and the theorem gives the order, timing and error for the whole sum. [A five-input teacher](five-signs/) and [an analytic family](five-analytic/) verify the local conditions. |
| [Shared inputs](overlap/), [two interacting teachers](relay/) and [many weak links](cascade/) | A neuron that nearly learned an earlier rule can become the winner for a different one. The final prediction converges in mean square to the conditional mean in the specified teacher models. |
| [A growing sum](growing/) and [modified votes](margin-vote/) | Conditions on the moments of the labels that suffice to learn many rules in succession. |
| [A clean five-bit vote](clean-vote/), [its tangent lower bound](tangent-sign/) and [higher degrees](general-vote/) | The sign of an unmodified sum of hidden gates. Success on the first example coexists with about 16.75% errors for the best degree-four polynomial threshold. |
| [Shared-input votes](paired-vote/) and [the hidden graph](ballots/) | Recovery despite overlap, including designs where every input to a gate is also used elsewhere. |
| [Beyond fixed Taylor order](beyond-taylor/) and [random order of discovery](choice/) | Growing gates as well as a growing number of gates. The network can be stopped by monitoring its own weights. |
| [Interaction paths](trees/), [a hidden decision list](chain/) and [the effect of each stage](list-impact/) | A single developing neuron can reveal further inputs through interactions. One can decode an entire list from a prediction that still has small magnitude. This is weaker than learning the actual labels in mean square. |
| [Votes of bits](vote/), [votes of parities](gates/) and [mixed degrees](blend/) | A different architecture with a wide first layer and a **width-one** second tanh layer gives vanishing mean squared error on several voting circuits. These results do not establish recovery of the individual gates. |

### What remains open?

The [recursion](general-discoveries/) still needs hypotheses on the stable fits and the geometry of candidate directions. Can one recognize from the label function alone when training will keep finding useful features? The [change of degree](changing-degrees/) is understood in special cases. How the dynamics continue when lower coefficients are small but do not vanish is a separate question. It would also be useful to prove analogous results when the number of hidden gates grows as a power of dimension, when several equally wide nonlinear layers all learn intermediate gates, or at practical step sizes and sample counts.

All papers here are research drafts. The [verification record](verification/) distinguishes analytic arguments, computer-assisted proofs and illustrative calculations. See also the [earlier results at any fixed depth](../wide-fanin/) and the [guide to gradient descent and circuits](../).
