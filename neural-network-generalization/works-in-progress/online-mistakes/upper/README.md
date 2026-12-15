# Polynomially many total mistakes for NNBayes

[Read the paper](paper.pdf) · [LaTeX source](source/paper.tex)

Gaussian NNBayes makes **polynomially many mistakes in total** when Boolean inputs arrive uniformly at random, in the strong-prior, fixed `gamma > 1`, and mean-field (`gamma = 1`) regimes. Here `gamma` is the Gaussian width-scaling exponent. This covers either an infinite iid stream or one uniformly random permutation of the entire cube. Labels are revealed after every prediction, and the learner conditions exactly on them. The original neural priors retain the all-input absolute margin `|z(x)| > 1/2`.

For a finite relevant class with log cardinality at most `h`, and a posterior tail at most `beta` on every training history, the expected total number of posterior-sampling mistakes is at most

`1 + 2(h + 1) H_(m-1) + m beta`,

where `m` is the number of possible inputs and `H` is the harmonic sum. A confidence failure at correct-label probability at most `2/3` costs at most three times cumulative posterior error; majority mistakes cost at most twice. The paper also proves high-probability bounds with logarithmic dependence on the inverse failure probability.

On the Boolean cube with `d` input bits, take `m = 2^d` and `beta = 2^-d`. The existing exact-function compression theorems have description bounds polynomial in `log(1/beta)`, so the resulting cumulative bound is polynomial in target complexity and input dimension. The smaller-width branches use the direct Bayesian log-prior bound. For teacher complexity `C`, the three main bounds hold at each width `N ≥ C`. The strong-prior and above-mean-field results use a 1-Lipschitz activation taking values in `[-1,1]`. The mean-field result uses tanh. The strong-prior variance threshold can depend on the learner width.

For ReLU, the cumulative guarantees at each `N ≥ C` cover the strong-prior limit and the specified finite variances for every `gamma >= 2`. For one hidden layer, the latter includes every `gamma >= 1`. These use the independently reviewed product-norm and Gaussian-energy lemmas of the ReLU manuscript; the deeper range `1 <= gamma < 2` remains undecided there.

The statistical argument handles arbitrary posterior mixtures. It does not choose one minimum-energy function or assume tied minimizers disappear. For the neuron-merging support restrictions, a finite ramp-loss class also gives polynomial dependence on depth for layered Boolean-circuit teachers, with constant wires and compilation overhead counted. The weaker internal-noise restriction's existing approximate-coupling proof does not yet give that polynomial-depth cumulative conclusion.

Uniform input order is substantive. The paper gives simple finite-class examples with exponentially many mistakes in a prescribed order, and under sufficiently nonuniform iid distributions. These examples show that a finite relevant-class count alone cannot prove an arbitrary-order theorem; they are not counterexamples established for the particular Gaussian NN priors. A positive nonuniform extension depends on the logarithm of the smallest positive input probability.

The online statistical proof is self-contained. The neural-network applications explicitly import and list the structural compression and target-mass results from the three main papers. No new Gaussian-compression theorem is claimed. The core cumulative theorem and its three boxed neural applications are Lean verified; optional extensions have the narrower scope recorded below.

Cumulative high-probability statements hold for each fixed learner, with width-independent constants; they do not assert one common event for the sampled predictions of every width.

Build with `./build.sh`. See the [independent mathematical review](verification/mathematical-review.md) and [publication record](verification/publication-build.json).

## Lean verification

The [neural prediction bounds](../../../lean/NeuralGeneralization/BatchTwoOnlinePredictionMain.lean) include confidence and majority conversions. Lean also covers the [nonuniform iid expectation bound](../../../lean/NeuralGeneralization/BatchTwoOnlineNonuniformMain.lean) and sampled-mistake bounds for the [balanced tanh](../../../lean/NeuralGeneralization/BatchTwoOnlineBalancedSampledIID.lean), [signed tanh](../../../lean/NeuralGeneralization/BatchTwoOnlineTanhSampledIID.lean), [ReLU](../../../lean/NeuralGeneralization/BatchTwoOnlineMergingSampledIID.lean) and [GELU](../../../lean/NeuralGeneralization/BatchTwoOnlineGeluSampledIID.lean) merging priors. For a layered circuit of width `C`, the bounds hold at `N ≥ C` for tanh and ReLU and at `N ≥ 2C` for GELU. The ReLU and GELU convention counts a constant-one wire at every stage, including the last. For the strong prior, Lean also covers [function MAP and subsequential posterior limits](../../../lean/NeuralGeneralization/RecheckBatchOnlineNeuralLaws.lean). The adverse-order examples use separate arguments.

[Coverage record](../../../lean/review/coverage-completion-2026-11-15.txt) · [Second-batch entry point](../../../lean/NeuralGeneralization/BatchTwoMain.lean)
