# How gradient descent learns a circuit, several layers deep

[All gradient descent results](../README.md) · [Experiments and trained weights](finite-tree/) · [Proof reviews and reproduction](verification/)

Suppose a Boolean circuit computes many intermediate bits, but the training set contains only the final answer. Can gradient descent discover useful computations at several levels? Can we tell which rules it will learn without simulating training?

**Yes, in several different settings.** The strongest conclusions about dense networks describe the computations available after a given number of updates. With a known tree, there are examples where training learns every hidden bit and even the weights of the votes. A more specialized attention network can discover the wiring itself.

## Where to start

| Question | Recommended paper | Important assumption |
| --- | --- | --- |
| Which Boolean circuits can a dense network learn? | [Learning a symmetric function of hidden majorities](symmetric-gates/paper.pdf) gives a test involving a single low-degree correlation. [General criterion](fourier-circuits/paper.pdf) | Fully connected leaky ReLUs, one small initial matrix, a fixed number of feature updates, then a readout fit. |
| Can ordinary gradient descent learn different functions at many successive levels? | [Recovering the hidden weights of a voting circuit](weighted-convolution/paper.pdf) proves exact recovery of integer voting weights with a single learning rate. | Tanh filters on a known tree, large width ratios and small gains. |
| Does it work at smaller sizes? | [Learning a voting tree with ordinary tanh filters](finite-tree/paper.pdf) includes comparisons with frozen layers and the initial linearization. [Check the predictors](finite-tree/) | Finite experiments at 27 and 81 bits. |
| What if the entire wiring is hidden? | [Learning a hidden Boolean circuit from nearly linearly many examples](tensor-attention/paper.pdf) gives explicit families with growing depth. | Specialized attention over pairs of keys, with a trainable array indexed by triples. |
| What if we start with ordinary fan-in Gaussians? | [What every layer learns in a fixed short time](fixed-time/paper.pdf) gives an exact description of what can be read out at each layer of a fully connected tanh network. | Bounded readouts at fixed accuracy. Getting the guarantee at the actual output uses a further fitting phase. |
| Can every hidden matrix matter? | [Learning past an exponential shallow barrier](leaky-separation/paper.pdf) gives a two-hidden-layer example where freezing either matrix destroys learning. | Special initial steps with different rates. The exponential lower bound concerns numerical approximation. |

These are research manuscripts. The results have different hypotheses. For instance, the dense classification theorem and the single-rate training theorem concern different learners. The [verification record](verification/) describes AI proof reviews, numerical checks and their limitations.

## A dense network with an explicit learning criterion

Consider independent fair bits. Secretly partition some of them into disjoint triples, optionally changing signs. A group votes by majority. An arbitrary Boolean function of the number of positive votes determines the label. The network sees the raw bits and just that label. Assume neither label becomes rare.

For the [specified training procedure](symmetric-gates/source/paper.tex), these three statements are equivalent.

1. Some product of a bounded positive number of raw bits has inverse-polynomial correlation with the label in magnitude.
2. A bounded number of feature steps and a polynomial fit beat the best constant predictor by an inverse polynomial in test MSE.
3. **Four feature steps and a polynomial fit suffice for any prescribed inverse-polynomial MSE** with high probability, at all widths and sample sizes above suitable polynomial thresholds.

This holds for any one fixed odd symmetric local rule used throughout, with arbitrary input orientations. Odd means that flipping all inputs flips the output. The [companion theorem](fourier-circuits/) gives two steps when each local vote is supported on a single Fourier degree, even if different votes use different degrees. Independent training label flips are allowed with [output calibration](fourier-circuits/source/noise.tex).

### Why successive updates help

A degree-$j$ Fourier projection of a function on fair bits is its best squared-error approximation by a sum of products of exactly $j$ distinct bits. Start with projections of the label at bounded positive degrees. At the next round, use functions of earlier scores as weights. Compute new projections of the weighted label and of the weights themselves. This allows a correlation that cancels across the population to become visible within a group of examples. At test time, evaluating a projection just means evaluating a polynomial of the raw bits.

The [general equivalence](fourier-circuits/paper.pdf) says that one round of these operations corresponds to one feature update, up to polynomial changes in resources. We allow polynomially many scores and polynomially Lipschitz combinations of previous scores. The labels must have at least inverse-polynomial mean and the data must admit polynomially many input types preserved by projections. Histograms of bounded-size local patterns in a fixed number of groups of gates are one example. The learner is never told those types.

**A change only at ties.** With an even number of hidden triple majorities, give label one when half the signed vote sum is one modulo three. No bounded number of updates gives even an inverse-polynomial MSE improvement. Now also give label one at a perfectly tied vote. The fraction of changed labels tends to zero. The best constant, one feature update and two feature updates give limiting MSEs of $2/9$, $1/6$ and zero respectively, allowing a polynomial fit after the updates. A single leaky ReLU hidden layer with polynomially bounded parameters requires exponential width for any fixed improvement. [Example](symmetric-gates/source/periodic.tex) · [Why two steps suffice](symmetric-gates/source/reflection.tex) · [Explicit degree bound](symmetric-gates/source/ties.tex)

## A growing tree that learns its internal gates

The [weighted-vote theorem](weighted-convolution/) starts with unknown odd rules on disjoint triples. Then each level computes signed weighted majorities of groups of answers. The integer voting weights can vary by level. With high probability training recovers every intermediate sign up to orientation on the entire cube. The absolute values of the learned linear coefficients, normalized and rounded, give the integer weights exactly. Both empirical and population squared loss decrease at every step.

All trainable weights start at independent Gaussian fan-in scales. All train together at one learning rate on the same final squared loss. The architecture supplies the grouping, shares filters within each upper level and uses separate bottom filters. There are $q$ levels of votes of arity $q$, so the input dimension is $3q^q$. The theorem requires bounded positive integer weights with odd total and a constant fraction of unit weights. The polynomial thresholds, gains and width ratios are extreme.

The [finite experiments](finite-tree/) test much smaller settings. On 81 bits with 2,048 examples, 12 runs averaged **1.05% test sign error**. For eight of the rounded models, integer intervals certify the right sign on all $2^{81}$ inputs, including every intermediate bit up to orientation. Each of the remaining four has a counterexample. At 27 bits, training only the local readout vector inside each filter came close to full training. This still changes the inputs to each successive level.

## Guide to the other results

Several papers isolate individual steps of an argument or compare architectural choices. The links below go to short descriptions, PDFs, sources and finite checks.

### Dense networks and the role of time

| Setting | What the result adds |
| --- | --- |
| [Recursive distances](metric-refinement/) · [Separated groups](simultaneous-refinement/) | A general test for simultaneous updates. It accounts for two examples having almost indistinguishable earlier scores. This is the main training theorem behind the Fourier criterion. |
| [Equal feature rate](equal-feature-rate/) · [Fan-in initialization](fan-in-refinement/) · [Both in one example](common-fan-in/) | How far the rate and initialization assumptions can be relaxed. In the last example two steps with a common physical rate on **all** arrays learn a rule close to parity. One fails. The subsequent fit uses separate rates. |
| [Layer-by-layer scores](layer-refinement/) · [Carrying inputs through depth](carried-input/) | With a new layer emphasized each step, a chain of hidden sums can require every feature update. The second paper removes the direct input connections to upper layers. |
| [Every hidden matrix matters](weak-dense/) · [Fan-in juntas](fan-in-juntas/) | When the number of relevant bits is bounded, repeated splitting gives tests with growing training times. |
| [Trees of affine projections](direct-trees/) · [Fan-in Gaussian comparison](fan-in-trees/) · [Vanishing training time](short-time/) | For tanh, combine earlier scores by multiplication, optionally insert a label and take a new best affine predictor. These papers lead to the [fixed-time theorem](fixed-time/). |
| [Quadratic signal](quadratic-signal/) · [Quadratic obstruction](quadratic-obstruction/) · [Parity obstruction](fan-in-parity/) | Limitations at other initialization and training scales. A representation theorem for a small circuit by itself gives no guarantee that gradient descent will find it. |

### Hidden votes and comparisons with shallow networks

| Papers | Main distinction |
| --- | --- |
| [One common Fourier degree](symmetric-circuits/) · [Several degrees](fourier-circuits/) · [Odd symmetric gates](symmetric-gates/) | Conditions under which a single weak correlation suffices to learn an arbitrary rule on the vote count. |
| [Majority of arbitrary balanced gates](majority-circuits/) | Allow different balanced local rules with mixed degrees. Restrict how the votes are combined. A second result gives the sharp shallow approximation cost for repeated copies of one gate. |
| [Two hidden gates](two-gates/) · [Common step sizes](common-step/) · [Shifted ReLUs](centered-relu/) · [A chain of parities](depth-chain/) | How a correlation conditional on an earlier score can reveal a new computation. |
| [Hidden switches](hidden-votes/) · [Two different activations](dense-separation/) · [Leaky ReLUs throughout](leaky-separation/) | Examples with a large shallow approximation cost that can be learned by a deeper dense network. |
| [Shallow cost of recursion](tree-variation/) | How the average number of pivotal bits of one gate controls the growth of the shallow cost with tree height. |

### Trees, convolutions and attention

| Papers | Main distinction |
| --- | --- |
| [One gradient step](one-step-tree/) · [Two sample thresholds](vote-threshold/) · [Equal widths](equal-votes/) | A single tanh update can learn a logarithmic-depth voting tree. Vanishing test error and correct signs everywhere have different thresholds. Equalizing many consecutive widths can destroy the root prediction despite correct features below. |
| [Smooth convolutions](smooth-convolution/) · [Integer weights](weighted-convolution/) · [Moderate widths](finite-tree/) | A common rate throughout tanh training. The first proof treats equal votes. The second also learns how heavily to weight each input. The third is experimental. |
| [Two tanh updates](ordinary-convolution/) · [Small steps](small-steps/) · [No sharing](unshared/) | The effects of the step schedule, geometry and local weight sharing. |
| [Depthwise filters](stride-tree/) · [Full channels](full-channel/) · [Constant rate](constant-convolution/) | How the same target can be learned by different convolutions. |
| [Nonlinear gates](nonlinear-gates/) · [Residual tanh](residual-gates/) · [One learning rate](common-steps/) · [Fixed rate throughout](stable-tree/) | Going beyond majorities to different nonmonotone gates at intermediate levels. |
| [Pooling on a graph](correlation-circuit/) · [Conditional decisions](conditional-circuit/) | A circuit of correlations with the final label, or correlations within earlier groups of examples. |
| [Hidden wiring](hidden-wiring/) · [Pairwise attention](attention/) · [Positional attention](positional-attention/) · [Attention to pairs of keys](tensor-attention/) | Inferring which variables belong together. The last paper gives a nearly linear sample bound for explicit families and allows independent label noise. |

## What is still missing?

The dense-network equivalence concerns a bounded number of feature updates followed by fitting at different rates. The voting-tree results exploit known groups. The attention results build the possible groups into a specialized architecture. We do not have a structural characterization of fully connected, ordinary fan-in Gaussian networks trained at a single rate for arbitrary polynomial time on all Boolean functions. Nor do these results imply that every small circuit is efficiently learnable by gradient descent.
