# Technical FAQ: Bayesian neural-network generalization

This FAQ explains what the current results say, which assumptions matter, where we expect extensions, and what the main open problems are. Each answer is meant to be readable on its own: it recalls the notation it uses and links to the questions that develop it. The papers themselves are listed in the [collection index](README.md).

**The setting in brief.** NNBayes means exact Bayesian inference over neural-network weights. The main model uses tanh networks on Boolean inputs, with a Gaussian prior conditioned on an output margin at every input and then on exact training labels. The scale exponent $\gamma$ determines how the weight variances change with learner width $N$; $\gamma=1$ is mean field ([Questions 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here) and [8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)). Three conclusions organize the collection:

- **At fixed depth**, the strong-prior limit and every $\gamma\ge1$ give polynomial sample bounds in target complexity, independent of learner width above that complexity.
- **For $\gamma<1$**, taking width to infinity first gives exponential confidence lower bounds for parity. At fixed depth, polynomial finite widths still admit polynomial sample upper bounds; the order of limits matters.
- **When depth also grows**, restrictions on the prior give joint polynomial bounds in Boolean teacher width and depth ([Question 23](#23-what-are-the-explicit-sample-complexity-polynomials-and-are-practical-sample-bounds-close)). Without such a restriction, a universal joint-polynomial guarantee is impossible under the complexity assumption $\mathsf P/\mathrm{poly}\ne\mathsf{TC}^1$ ([Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction)); an unconditional exponential-depth lower bound for the original Boolean model remains open.

**Status labels.** **Proved** means a proof appears in the linked source under its stated assumptions. **Extension suggested by the proof**, **Heuristic**, **Conjectured**, and **Tentative** identify unproved claims; **Open** and **Partly resolved** describe what remains unsettled. **Numerical** identifies experimental evidence, and **Literature (abstract-level)** a published claim checked only against its abstract. Formal verification is separate: Lean proofs cover the original five main learning statements, the main statements of ten additional papers, and the conditional nonpolynomial-learning theorem. Coverage does not automatically extend to every corollary or discussion in those papers. [Question 40](#40-how-much-of-this-is-formally-verified) gives the scope and review records.

## Contents

- **The model and its conventions:** [1. The model and the circuit prior](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here) · [2. Prior probability of a function](#2-can-we-bound-the-prior-probability-of-a-function) · [3. Boolean inputs](#3-how-important-is-it-that-the-inputs-are-boolean) · [4. Real-valued outputs](#4-are-the-network-outputs-boolean-and-what-happens-if-we-scale-them-up) · [5. The global margin before training](#5-can-we-drop-the-global-margin-condition-imposed-on-every-input-before-training) · [6. Confidence thresholds](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23) · [7. Mixtures of bad predictors](#7-why-are-mixtures-of-individually-bad-predictors-not-already-a-problem-at-23)
- **Prior scalings and Gaussian limits:** [8. The one-parameter family of prior scalings](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings) · [9. Relation to NNGP and kernel regression](#9-how-do-the-nnbayes-results-here-relate-to-nngp-and-kernel-regression) · [10. The γ<1 learners at infinite width](#10-what-do-the-three-gamma1-learners-look-like-in-the-infinite-width-limit) · [11. Gaussian conditioning for 0<γ<1](#11-does-a-quantitative-central-limit-theorem-make-all-0gamma1-into-gaussian-conditioning) · [12. General scaling tuples](#12-can-we-classify-all-tuples-of-layerwise-scaling-exponents)
- **Hard and easy targets for the $\gamma<1$ learners:** [13. Sparse parity](#13-for-gamma1-how-close-are-we-to-a-domegak-lower-bound-on-the-sample-complexity-of-sparse-xor) · [14. Targets other than parity](#14-for-gamma1-is-the-bad-sample-complexity-specific-to-parity)
- **Robustness and depth:** [15. The robustness condition](#15-what-robustness-condition-gives-polynomial-depth-dependence) · [16. Checking the condition](#16-how-can-we-check-whether-a-network-satisfies-the-robustness-condition) · [17. Trained networks](#17-do-gradient-trained-networks-satisfy-the-robustness-condition) · [18. Robustness near the data](#18-can-robustness-be-required-only-near-the-data-or-on-average) · [19. Depth without robustness: a lower bound](#19-is-exponential-depth-dependence-necessary-without-any-robustness-restriction) · [20. Depth above mean field](#20-without-a-robustness-restriction-which-targets-have-polynomial-learner-depth-bounds-above-mean-field) · [21. Depth at the critical scaling](#21-without-a-robustness-restriction-what-depth-dependence-does-the-critical-gamma1-prior-have) · [22. Teacher depth](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction)
- **Explicit polynomials and stronger restrictions:** [23. The explicit polynomials](#23-what-are-the-explicit-sample-complexity-polynomials-and-are-practical-sample-bounds-close) · [24. Shallow, Lean-checked, and unrestricted bounds](#24-what-do-the-shallow-lean-checked-and-unrestricted-deep-bounds-look-like) · [25. The neuron-merging restriction](#25-what-does-the-neuron-merging-restriction-assume-and-what-bounds-does-it-give) · [26. How natural neuron merging is](#26-how-natural-is-the-neuron-merging-restriction) · [27. Alternatives to neuron merging](#27-are-there-more-natural-alternatives-to-neuron-merging-stability)
- **Other weight priors and activations:** [28. Non-Gaussian weight priors](#28-do-independent-non-gaussian-weight-priors-give-the-same-results) · [29. Other activations](#29-what-about-relu-sigmoid-gelu-or-other-activations)
- **Online learning and distribution shift:** [30. Total mistakes](#30-can-we-bound-the-total-number-of-mistakes-during-online-learning) · [31. Mistakes and circuit size](#31-does-making-few-mistakes-imply-that-the-target-has-a-small-circuit) · [32. Out-of-distribution learning](#32-why-expect-occam-learning-to-transfer-out-of-distribution)
- **Label noise, likelihoods, and singular learning theory:** [33. Label noise](#33-do-the-good-generalization-results-survive-a-small-amount-of-label-noise) · [34. SLT likelihoods](#34-do-the-polynomial-bounds-survive-the-likelihood-based-setup-used-in-singular-learning-theory) · [35. Comparison with SLT bounds](#35-does-singular-learning-theory-already-give-comparable-generalization-bounds) · [36. A finite-sample variational bound](#36-what-does-a-finite-sample-variational-bound-give-for-the-standard-fan-in-gaussian-prior) · [37. Prior scaling and prior-mass bounds](#37-can-prior-scaling-force-direct-prior-mass-bounds-to-depend-on-width-or-target-complexity)
- **Approximation and noisy labels:** [41. Competing with the best small network](#41-can-nnbayes-compete-with-the-best-small-network-without-a-realizable-target)
- **Status and outlook:** [38. Resolved and open problems](#38-which-original-open-problems-have-been-resolved-and-which-remain) · [39. Before explaining practical deep learning](#39-what-other-questions-matter-before-interpreting-this-as-an-explanation-of-practical-deep-learning) · [40. Formal verification](#40-how-much-of-this-is-formally-verified)

## 1. What is the basic model, and what does “a circuit prior” mean here?

**The original model** is a fully connected network with bounded hidden activations, usually tanh, and a real-valued linear readout $`z_w(x)`$. Inputs and target labels are Boolean: $x\in\lbrace -1,1\rbrace ^d$, $f(x)\in\lbrace -1,1\rbrace $. There are $L-1$ hidden layers of width $N$, a constant input coordinate, and no separate internal biases.

The original Gaussian prior is conditioned, before observing labels, on

$$
|z_w(x)|>1/2\qquad\text{at every Boolean input }x.
$$

The posterior then conditions on the observed training signs. Under that prior restriction, this is equivalent to requiring $`f(X_i)z_w(X_i)>1/2`$ at each noiseless training input. In the main results, training inputs are iid; the positive results allow an arbitrary input distribution, common to training and test, whereas the parity lower bounds use the uniform distribution. The separate noisy-interpolation result in [Question 33](#33-do-the-good-generalization-results-survive-a-small-amount-of-label-noise) uses distinct uniformly sampled inputs.

The usual learning guarantee is that, with high probability over the training sample, the posterior assigns the correct label probability greater than $2/3$ outside a small set of test inputs. This concerns the exact posterior and supplies no efficient sampling algorithm.

**Prior scalings.** The weights are independent centered Gaussians. Their variances either scale with width through an exponent $\gamma$ ($\gamma=1$ is mean field) or tend to zero at fixed width (the *strong-prior limit*); [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings) lists these regimes. The results differ in the order of their quantifiers: the strong-prior theorem fixes the width before letting the variance tend to zero, the $\gamma\ge1$ results hold at every actual width $`N\ge C_L(f)`$, and the $\gamma<1$ limits take width to infinity first.

**What “circuit prior” means.** “Circuit prior” is a claim about the **prior on functions**: its preference for different functions approximately tracks the complexity of small circuits implementing them. In the strong-prior setting of the [original slides](https://kaarelh.github.io/ai/nnbayes-generalization.pdf), this is made precise through the Gaussian energy cost $`\kappa_N(f)`$, the infimum weighted squared parameter norm of a network realizing $f$ with signed margin greater than $1/2$ at every input. This cost determines the leading exponential order of prior probability ratios. It is polynomially related to the bounded-weight network complexity $`C_L(f)`$ defined below, at fixed depth and uniformly over all learner widths $`N\ge C_L(f)`$.

The sample-complexity theorem is a **consequence** of that prior-complexity comparison, together with a bound on the number of low-complexity competitors. A polynomial sample bound alone is not the definition of a circuit prior. “Approximately” here allows polynomial distortion and dimension/depth dependence; it does not assert an exact ordering of every pair by circuit size or efficient posterior sampling. [Question 2](#2-can-we-bound-the-prior-probability-of-a-function) gives the precise strong-prior comparison.

**Two comparator complexities.** The results measure the target's complexity in two different ways:

- The original $`C_L(f)`$ is the least integer $C$ for which a neural network of depth $L$ and width $C$ realizes $f$ with signed output margin greater than $1/2$ and every weight has absolute value at most $C$. Thus $C$ bounds both teacher width and weight magnitude.
- The polynomial-depth generalization theorem under a robustness restriction ([Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence)) uses the width of a layered **Boolean** circuit at the required depth, counting constant wires and any compilation overhead.

These should not be interchanged without a representation theorem. See the [strong-prior paper](main-results/strong-prior-generalization/paper.pdf) and [robust polynomial-depth paper](main-results/robust-polynomial-depth/paper.pdf).

<a id="22-can-we-bound-the-prior-probability-of-a-function"></a>

## 2. Can we bound the prior probability of a function?

**Yes. In particular, the strong-prior argument establishes a prior-complexity comparison, not only a learning guarantee.** In the model of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here), the Gaussian weight prior is conditioned on $`|z_w(x)|>1/2`$ at every Boolean input. The strong-prior argument fixes the width $N$ and lets the prior scale $\sigma$ tend to zero. The unconditioned Gaussian prior $`\mu_{N,\sigma}`$ has density proportional to $`\exp[-\kappa_N(w)/(2\sigma^2)]`$ for a weighted squared parameter norm $`\kappa_N(w)`$. Let $`U_f`$ be the set of weights realizing $f$ with the prescribed margin, $`f(x)z_w(x)>1/2`$ at every input. The argument identifies the fixed-width rate

$$
2\sigma^2\log\mu_{N,\sigma}(U_f)\longrightarrow-\kappa_N(f).
$$

Here $`\kappa_N(f)=\inf_{w\in U_f}\kappa_N(w)`$. For the globally margin-conditioned function prior $`\pi_{N,\sigma}`$, the common normalization cancels in ratios, so at fixed $d,L,N$, for functions $f,g$ realizable at width $N$ with the prescribed margin,

$$
\lim_{\sigma\downarrow0}2\sigma^2
\log\frac{\pi_{N,\sigma}(g)}{\pi_{N,\sigma}(f)}
=\kappa_N(f)-\kappa_N(g).
$$

Thus if $`\kappa_N(g)>\kappa_N(f)`$, the prior ratio $`\pi_{N,\sigma}(g)/\pi_{N,\sigma}(f)`$ tends to zero.

**Comparison with network complexity.** Let $`C_L(f)`$ be the bounded-weight network complexity of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here): the least width of a network of depth $L$ realizing $f$ with the prescribed margin and every weight bounded by that width. Cloning and compression give the two directions of the complexity comparison: for fixed depth $L$, there are polynomials $`P_L,M_L`$, independent of learner width, such that for every $`N\ge C_L(f)`$,

$$
\kappa_N(f)\le P_L(d,C_L(f)),
\qquad
C_L(f)\le M_L(d,1+\kappa_N(f)).
$$

This is the circuit-prior claim of the [original slides](https://kaarelh.github.io/ai/nnbayes-generalization.pdf) in a quantitative form: prior preference is governed by a complexity measure polynomially equivalent to small-network complexity. It need not preserve the ordering of two functions with similar circuit sizes. Counting the functions whose energy is no greater than the target's then gives the strong-prior generalization theorem. In the [strong-prior paper](main-results/strong-prior-generalization/paper.pdf), $`M_L(d,K)`$ can be taken to be the compression width $`m_L(d,\max\lbrace K,2\rbrace)`$, displayed in [Question 24](#24-what-do-the-shallow-lean-checked-and-unrestricted-deep-bounds-look-like); this differs from the log-count $`Q_L`$ in that question's sample bound. See the Gaussian-rate lemma and the “Uniform count and complexity comparison” proposition in the same paper.

The main Lean verification certifies the strong-prior learning theorem and the ingredients used in its proof; it does not separately assert this displayed two-sided complexity comparison as an additional main theorem. The [coverage inventory](lean/review/formal-coverage-inventory.txt) distinguishes these scopes; see also [Question 40](#40-how-much-of-this-is-formally-verified).

**Absolute prior mass at finite variance.** Write $`\mu_{N,t}`$ for the raw Gaussian prior with first-layer, internal, and readout variances $t^2/d$, $t^2/N$, and $t^2/N^2$ (this is $`\mu_{N,\sigma}`$ with $`\sigma^2=t^2/N`$); the family of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings) has $t^2=N^{1-\gamma}$. Finite-variance target-neighborhood constructions give lower bounds of the form

$$
\mu_{N,t}(\text{a target-realizing neighborhood})
\ge\exp[-(N/t^2)\,\mathrm{poly}(\text{target resources})].
$$

The [critical-depth paper](works-in-progress/critical-depth/paper.pdf) on $\gamma=1$ ([Question 21](#21-without-a-robustness-restriction-what-depth-dependence-does-the-critical-gamma1-prior-have)) gives a variational characterization and depth bounds for the corresponding rate. These partly answer the slides' open problem of lower-bounding the log prior mass of a target ([Question 38](#38-which-original-open-problems-have-been-resolved-and-which-remain)). Absolute negative log probabilities can still grow with width or prior strength, consistently with the normalized rate comparison above; [Question 37](#37-can-prior-scaling-force-direct-prior-mass-bounds-to-depend-on-width-or-target-complexity) shows that, for some prior scalings, direct bounds based on the raw prior probability of reproducing a prescribed real-valued function must pay such costs in width or in target complexity.

**Different sparse priors give absolute, rather than only normalized, complexity comparisons.** The [independent Lévy function-prior paper](works-in-progress/agnostic-levy-function-prior/paper.pdf) gives both directions at fixed depth: small formulas have substantial prior neighborhoods, and substantial mass near a function forces a small finite-precision formula approximation. Its bounds are independent of learner width. A [shared-circuit construction](works-in-progress/agnostic-levy-shared-circuits/paper.pdf) instead keeps polynomial depth dependence while paying an explicit sharing term proportional to `log N`. These two constructions use the sparse Lévy prior, which differs from the original Gaussian prior; neither takes a strong-prior limit. They do not change the Gaussian statements above.

**Growing absolute costs do not contradict width-independent learning.** The generalization argument controls competitors relative to the target, or compresses a posterior with controlled relative entropy. It need not pay the full raw $`-\log\mu(U_f)`$ as a sample bound. The globally conditioned function prior also includes a normalization denominator that must be retained for absolute probabilities and comparisons across different priors; it cancels when comparing two functions under the same prior, as above.

**A tiny target probability alone is not a sample lower bound.** A prior may assign the target tiny mass and put almost all remaining mass on one competitor that a single informative example eliminates. A lower bound must also control competing functions and the posterior after observations. The [appendix audit](side-results/strong-prior-appendix-audit/paper.pdf) explains this distinction and the need to retain the global-conditioning denominator when computing absolute prior probabilities.

<a id="2-how-important-is-it-that-the-inputs-are-boolean"></a>

## 3. How important is it that the inputs are Boolean?

**Partly technical, partly substantive.** A finite domain permits the global margin conditioning of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here), $`|z_w(x)|>1/2`$ at every input, as well as a finite list of Boolean functions and uniform compression over the input set. The cube has $2^d$ points, so a union bound over all inputs costs only $O(d)$ in a logarithm. Its Fourier structure is also central to the parity lower bounds ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)); those are not distribution-free lower bounds.

**The positive learning results extend to continuous inputs for real-valued regression.** The [continuous-domain paper](side-results/continuous-domains/paper.pdf) treats arbitrary input distributions on a compact subset of the unit ball, including the full sphere. The target is the real-valued output of a teacher network with depth $L$, width $C$, and weights bounded by $B$. At each fixed depth, the sample bound is polynomial in $d,C,B$ and accuracy parameters, independently of **every learner width $`N\ge C`$**. This holds in the strong-prior limit (width fixed, prior variance tending to zero) and for each finite scaling exponent $\gamma\ge1$, including mean field ($\gamma=1$), with Gaussian weights or the non-Gaussian family in [Question 28](#28-do-independent-non-gaussian-weight-priors-give-the-same-results). The proof uses an input net; the learner and data remain continuous.

The finite-scale regression theorem observes clean real-valued labels, accepts training error below a positive tolerance $\rho$, and requires test error at most a larger tolerance $\tau>\rho$. It controls the actual posterior's probability of meeting that test tolerance. A separate exact-interpolation result covers minimum-energy interpolants and Gaussian posteriors with the **strong-prior limit taken before the zero-tolerance limit**. Neither result assumes a teacher margin or a gap in the input distribution's support. That clean-label interpolation theorem counts teacher weight magnitude; it does not prove a pure-width bound for arbitrarily large weights.

Depth is substantive in this extension: [Question 19](#19-is-exponential-depth-dependence-necessary-without-any-robustness-restriction) describes an exponential-depth regression lower bound at constant teacher width and bounded weights. An unconditional exponential-depth lower bound for the original Boolean-cube learner remains open. A separate result conditionally rules out a universal joint-polynomial bound; see [Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction).

**Binary classification needs a distinction.** A continuous network with a nonzero absolute margin everywhere on a connected sphere has a constant sign. The original globally margin-conditioned learner therefore cannot simply be transplanted there. Training-only margin conditioning does give a learning theorem when the data support stays a positive teacher margin away from its decision boundary ([Question 5](#5-can-we-drop-the-global-margin-condition-imposed-on-every-input-before-training)). For that training-margin posterior, the corresponding unrestricted binary-label theorem on the full sphere remains open. The main regression theorems, actual iterated posterior limits, and the listed binary-margin and spherical classification consequences have Lean proofs in the [completed coverage record](lean/review/coverage-completion-2026-11-15.txt). The unrestricted binary-label problem described here is a different claim.

**Approximation with noisy real-valued labels has separate guarantees.** [Question 41](#41-can-nnbayes-compete-with-the-best-small-network-without-a-realizable-target) treats a small network as an approximation rather than an exact data generator. A calibrated raw Gaussian likelihood gives coefficient-free width comparisons under quantitative continuous-input regularity, including appropriate sphere laws, while retaining the original Gaussian weight priors. Different continuous sparsity priors give stronger rates and depth dependence. A weaker universal-consistency consequence needs only a compact input domain and finite label variance, with no anti-concentration assumption. These likelihood-based results are distinct from the clean-label interpolation theorem above.

**Finite precision versus a change of prior.** An 8-bit pixel can be expressed exactly as a linear combination of eight Boolean bits. Composing that fixed decoder with a network preserves its computations and its internal-noise stability (the robustness condition of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence)) on the corresponding images. It does **not** identify the resulting tied first-layer weights with independent Gaussian weights on the bits, and checking real images does not check all bit strings.

<a id="3-are-the-network-outputs-boolean-what-if-we-scale-them-up"></a>

## 4. Are the network outputs Boolean, and what happens if we scale them up?

**In the main classification papers, the labels are Boolean and the network outputs are real.** Classification uses their signs, with output margins imposed in the prior or likelihood; the original model of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here) conditions its prior on $`|z_w(x)|>1/2`$ at every input. The arguments do not require a network to output exactly $+1$ or $-1$. The [continuous-domain paper](side-results/continuous-domains/paper.pdf) also studies learning a teacher network's real-valued outputs directly, as described in [Question 3](#3-how-important-is-it-that-the-inputs-are-boolean).

**Scaling up the readout.** Multiplying the readout by $A>0$ preserves signs and can improve output margins, but multiplies its squared Gaussian energy by $A^2$ (the energy is the weighted squared norm in the exponent of the prior density; see [Question 2](#2-can-we-bound-the-prior-probability-of-a-function)). It is therefore not free in a Bayesian prior. In particular, an implementation that needs an enormous output scale to become stable need not give a polynomial prior-mass or sample bound in the original implementation's size.

For a finite input cube and nonzero clean outputs, sufficiently large readout amplification can eventually enforce the robustness condition of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence), which requires clipped outputs to survive small internal disturbances. This does not show that the **raw trained network** satisfies the condition, or that the required amplification has polynomial cost. The robust Boolean-circuit construction behind that question's theorem instead supplies a controlled implementation and a controlled neighborhood of prior mass around it.

**Noisy real-valued regression has agnostic guarantees under suitable likelihoods.** [Question 41](#41-can-nnbayes-compete-with-the-best-small-network-without-a-realizable-target) gives squared-loss comparisons with small networks, including coefficient-free versions under the stated input assumptions and separate results with only finite label variance. This uses calibrated Gaussian likelihoods within specified dense architectures; it is a different statement from the continuous-domain theorem's clean-label interpolation guarantee. Multiclass outputs remain less developed. Binary label noise with exact interpolation is discussed in [Question 33](#33-do-the-good-generalization-results-survive-a-small-amount-of-label-noise).

<a id="4-can-we-drop-the-requirement-of-a-margin-on-every-input-before-training"></a>

## 5. Can we drop the global margin condition imposed on every input before training?

**Yes at fixed depth, while retaining a quantitative training margin.** The original model of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here) conditions its Gaussian prior, before any labels are seen, on $`|z_w(x)|>1/2`$ at every input. The [continuous-domain paper](side-results/continuous-domains/paper.pdf) proves a classification theorem for the raw prior, without that conditioning, in the strong-prior and finite-scale $\gamma\ge1$ regimes of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings), at every width above teacher width. It assumes a bounded-weight teacher has a uniform positive signed margin on the input distribution's support. This includes the original finite Boolean targets. The theorem requires no internal-stability restriction on the prior, such as the robustness condition of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence), which keeps only networks whose clipped outputs survive small internal disturbances. The posterior conditions only on

$$
f(X_i)z_w(X_i)>1/2,
$$

and its correct-sign probability exceeds $2/3$ on almost all test inputs after polynomially many samples at fixed depth. The teacher-margin assumption is substantive on continuous supports: it excludes data arbitrarily close to a sign-changing decision boundary.

**At shallow mean-field scaling, training-only conditioning also gives a polynomial total-mistake bound on every input order.** The [mean-field online paper](works-in-progress/online-mistakes/meanfield-without-global-support/paper.pdf) uses ordinary tanh, first-layer variance `τ²/d`, and readout variance `τ²/N²`, with fixed `τ>0`. It imposes `f(x)F_N(x)>1/2` only on observed training inputs. For a width-`C` teacher with weights bounded by a fixed `B`, the total number of strict `>2/3` confidence failures is `O(d⁴+C⁴)` at all sufficiently large widths, uniformly over all input orders, including adaptive ones. There are corresponding bounds for posterior sampling and for test-output thresholds below `1/2`, such as `1/4`. The sufficient width is not quantified. This is a joint mean-field limit, `σ_N=τ/√N`; the bound is not uniform as `τ→0` and does not cover `γ>1`.

The proof tracks the relative entropy of the limiting neuron distribution. Each mistaken prediction forces a definite increase when the next training constraint is imposed, while a smoothed teacher provides a polynomial entropy budget. Initial global margin conditioning would make the feasible output set nonconvex and invalidate that argument. The theorem therefore changes a substantive part of the learner. It has independent mathematical reviews, not Lean formalization.

**For a bound jointly polynomial in depth,** the theorem under the robustness restriction of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence) also permits outputs arbitrarily close to zero at unobserved inputs. It uses the same training likelihood and bounds posterior test-margin error $`f(X)z_w(X)\le1/4`$, hence also sign error. Removing both restrictions while retaining a general polynomial-depth guarantee remains open.

The constants $1/2$ and $1/4$ are not fundamental. The robust argument has a version with training margin $m$, test threshold $u<m$, and quantitative dependence on the gap $m-u$. Taking $u=0$ addresses sign prediction directly. Merely conditioning on positive training signs with no quantitative training margin is a different problem.

The original subcritical lower bounds, for $\gamma<1$, also use their stated global conditioning. One cannot remove it from those proofs by changing only the test loss. See the [robust paper](main-results/robust-polynomial-depth/paper.pdf) and [subcritical paper](main-results/subcritical-exponential/paper.pdf).

<a id="5-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23"></a>

## 6. What changes if correctness means posterior probability above $1/2$, rather than $2/3$?

**Proved for the positive results: only constants change. For the lower bounds the threshold matters, and the exact $1/2$ threshold is open in those arguments.** The usual criterion counts a test input as correctly predicted when the posterior gives its correct label probability greater than $2/3$.

**Two conversions.** Let $`p_S(x)`$ be the posterior probability of the correct label at input $x$, given the training sample $S$, and let

$$
R_S=\mathbb E_x[1-p_S(x)]
$$

be the error of a posterior draw, usually called Gibbs error. Here $x$ is drawn from the test distribution $D$, so $`D\lbrace p_S\le q\rbrace`$ is the fraction of test inputs that fail at threshold $q$. There are two different conversions:

$$
D\lbrace p_S\le q\rbrace \le \frac{R_S}{1-q},
\qquad
D\lbrace p_S\le q\rbrace \ge \frac{R_S-(1-q)}{q}.
$$

The second is informative only when its numerator is positive.

**Proved for all the positive results:** a small Gibbs error gives a small failure fraction at every fixed $q<1$, including $q=1/2$, $2/3$, and intermediate values. Only constants change. A posterior-majority classifier, with any tie rule, has error at most $`2R_S`$.

**For the lower bounds, the distinction matters.** The published proofs of the full-parity lower bounds at $0<\gamma<1$ and $\gamma=0$ ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)) give $`R_S\ge3/8`$ in the relevant limit. At $q=2/3$, the second conversion turns this into a failure fraction at least $1/16$. More generally, the lower bound is $(q-5/8)/q$: positive for every fixed $q>5/8$, and at least $1/16$ when $q\ge2/3$. It gives no lower bound at $q=1/2$.

**Extension suggested by the proof:** the cutoffs in those two proofs can be made smaller to bring the Gibbs lower bound closer to $1/2$, at the cost of a smaller exponential sample constant. This strongly suggests the same qualitative result for each fixed $q>1/2$. The stated main theorem is still the $2/3$ version; this FAQ is not a substitute for writing out that extension.

For $\gamma<0$, the direct confidence argument is different: a log-concavity step naturally reaches thresholds above $1-e^{-1}\approx0.632$. It does not establish the entire interval $q>1/2$. For the **critical** $\gamma=1$ polynomial parity lower bound of the [critical-depth paper](works-in-progress/critical-depth/paper.pdf), Gibbs error tends to $1/2$, so every fixed $q>1/2$ is covered, but majority failure still does not follow.

**Open in these lower-bound arguments:** the exact $1/2$ threshold. It is possible for $`p_S(x)=0.5001`$ at every input: Gibbs error is almost $1/2$, yet the posterior majority is correct everywhere. A result about confidence bounded away from $1/2$ is therefore not automatically a result about majority prediction. The distinction between $<$, $\le$, and the rule for ties should also be specified when stating an exact theorem.

<a id="6-why-are-mixtures-of-individually-bad-predictors-not-already-a-problem-at-23"></a>

## 7. Why are mixtures of individually bad predictors not already a problem at $2/3$?

**Because the lower bound controls their average error by enough to cross that threshold.** For $0<\gamma<1$, the width-limit posterior concentrates on minimum-energy sign functions consistent with the data, and tied minimizers may receive any weights ([Question 10](#10-what-do-the-three-gamma1-learners-look-like-in-the-infinite-width-limit)). It may therefore mix several bad predictors. Its Gibbs error $`R_S`$, the error of one posterior draw, is their weighted average error.

If every minimum-energy sign function has error at least $3/8$, every mixture of them has Gibbs error at least $3/8$. The second conversion of [Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23), $`D\lbrace p_S\le q\rbrace\ge (R_S-(1-q))/q`$ at $q=2/3$, then forces a $1/16$ fraction of inputs to have correct-label probability at most $2/3$, regardless of the mixture weights. Here $`p_S(x)`$ is the posterior probability of the correct label and $D$ is the test distribution.

A majority of bad predictors can nevertheless be accurate. Their mistakes may occur on different inputs. Thus the proof never needed a unique minimizer for its $2/3$ conclusion, but a majority lower bound would require additional information about how the minimizers' errors align; [Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23) discusses the exact threshold $1/2$.

In each regime, the relevant quantities are the Gibbs-error bound, the requested confidence threshold, and any additional control over how the predictors vote at individual inputs.

<a id="8-what-is-actually-known-for-the-one-parameter-family-of-scalings"></a>

## 8. What is known for the one-parameter family of prior scalings?

**At fixed depth, the strong-prior limit and every $\gamma\ge1$ give polynomial sample bounds at every learner width $`N\ge C_L(f)`$, while every $\gamma<1$ gives, with width taken to infinity first, an exponential confidence lower bound for full parity.**

The learner is the Bayesian posterior for the network of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here): a fully connected network with bounded hidden activations, usually tanh, and $L-1$ hidden layers of width $N$. Its Gaussian weight prior is conditioned on an output margin at every Boolean input and then on exact training labels. The one-parameter family sets the entry **variances**, not standard deviations, by an exponent $\gamma$:

$$
\mathrm{Var}\,W^1=N^{1-\gamma}/d,
\qquad \mathrm{Var}\,W^s=N^{-\gamma}\ (1<s<L),
\qquad \mathrm{Var}\,v=N^{-\gamma-1}.
$$

Here $W^1$, $W^s$ and $v$ are the first-layer, internal and readout weights. Equivalently, the variances are $t(N)^2/d$, $t(N)^2/N$, and $t(N)^2/N^2$, with $t(N)=N^{(1-\gamma)/2}$. The scale is a function of width; for $\gamma\ge1$ it satisfies $0<t(N)\le1$. Larger $\gamma$ means smaller variances. The value $\gamma=1$ is the mean-field, or critical, scaling; $\gamma<1$ is called subcritical. The **strong-prior limit** instead fixes the width and lets the prior variance tend to zero ([Question 2](#2-can-we-bound-the-prior-probability-of-a-function)). The target complexity $`C_L(f)`$ is the least width of a network of depth $L$ realizing $f$ with the prescribed margin and weights bounded by that width.

The table concerns this particular family and the indicated conditioning conventions.

| Regime | Current conclusion | Important qualification |
|---|---|---|
| Strong-prior limit at fixed $N$ | Prior rate polynomially equivalent to bounded-weight network complexity at fixed depth; consequently polynomial samples, uniformly in the sample bound over all $`N\ge C_L(f)`$. | Variance tends to zero **after fixing width**; no width-uniform variance threshold. |
| Fixed $\gamma>1$ | Polynomial samples at fixed depth for every actual $`N\ge C_L(f)`$. Unrestricted results also remove bad learner-depth dependence for substantial target classes ([Question 20](#20-without-a-robustness-restriction-which-targets-have-polynomial-learner-depth-bounds-above-mean-field)). | The original bound depends on the gap above one; the [unified activation theorem](works-in-progress/unbounded-activations/) removes that dependence with one polynomial for all $\gamma\ge1$. Its degree still depends on depth. A universal joint-polynomial bound has the conditional obstruction stated below. |
| $\gamma=1$ | Polynomial samples at each fixed depth, every actual $`N\ge C_L(f)`$. Without a robustness restriction, the critical theorem ([Question 21](#21-without-a-robustness-restriction-what-depth-dependence-does-the-critical-gamma1-prior-have)) also gives polynomial learner-depth bounds at every realizable width for low-Fourier-variation targets, including all parities at sufficient logarithmic depth. With the robustness restriction ([Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence)), jointly polynomial dependence on depth for Boolean-circuit targets. | For arbitrary teacher width and depth, a universal joint-polynomial bound has the conditional obstruction stated below. |
| $0<\gamma<1$ | A Gaussian minimum-energy description at leading exponential order; exponential full-parity confidence lower bound. | This is not exact Gaussian-posterior equivalence throughout the interval. Limits are width first. |
| $\gamma=0$ | A fixed-margin globally conditioned Gaussian limit; exponential full-parity confidence lower bound. | The global margin remains in the limiting law. |
| $\gamma<0$ | After output normalization, a Gaussian law conditioned on training signs; exponential full-parity and stronger sparse-parity lower bounds ([Question 13](#13-for-gamma1-how-close-are-we-to-a-domegak-lower-bound-on-the-sample-complexity-of-sparse-xor)). | The original fixed margin vanishes under this normalization. |

**Arbitrary target depth has a conditional obstruction.** Assuming $\mathsf P/\mathrm{poly}\ne\mathsf{TC}^1$, the unrestricted Gaussian tanh learner has no sample bound polynomial jointly in input dimension, bounded-weight teacher width, and depth that works at every eligible learner width and every common training/test distribution. This covers every prescribed canonical positive-scale schedule, including each fixed $\gamma\ge1$. It leaves the fixed-depth results intact and does not give an exponential rate ([Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction)).

**Finite width can give a different conclusion below the critical scaling.** For every fixed depth $L$ and exponent $\gamma<1$, a [finite-width theorem](side-results/finite-width-subcritical/paper.pdf) gives the sufficient sample count

$$
n\ge\frac6\varepsilon\left[B_N+\log\frac6{\varepsilon\delta}\right],
\qquad B_N\le p_{L,\gamma}(d,C)\,N\log(eN),
$$

at every $N\ge C=C_L(f)$, with the global margin fixed at $1/2$. Here $p_{L,\gamma}$ is a polynomial independent of $N$, and $B_N$ bounds the negative logarithm of the raw target prior mass. With probability at least $1-\delta$ over training samples, the test mass failing the $2/3$ confidence criterion is at most $\varepsilon$. Polynomial learner widths therefore permit polynomial-sample learning. The exponential lower bounds instead take $N\to\infty$ at each fixed dimension before letting dimension grow. This finite-width upper bound has a conventional proof; it is not one of the named Lean main statements.

[Question 10](#10-what-do-the-three-gamma1-learners-look-like-in-the-infinite-width-limit) describes the three $\gamma<1$ limits, [Question 11](#11-does-a-quantitative-central-limit-theorem-make-all-0gamma1-into-gaussian-conditioning) explains the leading-order qualification at $0<\gamma<1$, and [Question 12](#12-can-we-classify-all-tuples-of-layerwise-scaling-exponents) treats general layerwise scalings.

The $\gamma\le0$ exponential result is included in the [main subcritical paper](main-results/subcritical-exponential/paper.pdf), which covers every $\gamma<1$; it is not a separate scaling result missing from the collection's five main results. The [collection index](README.md) separates the main papers and supporting results.

<a id="7-how-do-the-nnbayes-results-here-relate-to-nngp-and-kernel-regression"></a>

## 9. How do the NNBayes results here relate to NNGP and kernel regression?

**The learners of the main positive results are not the usual NNGP: they need no infinite-width limit, and their prior scalings differ from the usual NNGP scaling. Where a Gaussian-process (GP) description does apply, as in some lower bounds, the conditioning and the prediction rule are further distinctions.**

Here NNBayes means exact Bayesian inference over the weights of the network of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here), with the Gaussian prior scalings of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings), indexed by an exponent $\gamma$. The NNGP (neural-network Gaussian process) is the GP that a random network's output approaches as width grows at the usual fan-in scaling. Kernel regression is the posterior mean of a GP given real-valued labels.

**Width and prior scaling.**

- **No infinite-width limit is required.** The positive theorems apply at every actual learner width above the relevant target complexity, including widths close to that complexity. They also cover arbitrarily large finite widths. In the strong-prior theorem, width is fixed before the prior variance tends to zero.
- **The prior scalings differ from the usual nondegenerate NNGP scaling.** For example, at $\gamma=1$ the readout-weight variance scales as $N^{-2}$, whereas the standard NNGP parameterization uses $N^{-1}$. Taking a large width alone therefore does not justify replacing these learners by the usual NNGP. [Questions 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings) and [12](#12-can-we-classify-all-tuples-of-layerwise-scaling-exponents) give the layerwise scalings.

**Conditioning and prediction rules.** These distinctions matter for the Gaussian limits used in some lower bounds and for the separate NNGP note below. A Gaussian-process prior conditioned on training signs is not the same posterior as Gaussian regression conditioned on exact real output values. Conditioning additionally on an absolute margin at every input changes it again. Moreover,

$$
\mathrm{sign}\,\mathbb E[z(x)\mid S]
\quad\text{and}\quad
\mathrm{sign}\,\mathbb E[\mathrm{sign}\,z(x)\mid S]
$$

are different prediction rules: a few large-magnitude outputs can affect the former without affecting the latter in the same way.

A small parity eigenvalue, or poor correlation of the regression mean, is therefore not by itself a lower bound for the posterior-confidence convention used here. The confidence lower bounds analyze the actual conditioned law to bridge this gap. For targets other than parity the two notions come apart further: majority is costly for squared-error regression but cheap for the sign posteriors ([Question 14](#14-for-gamma1-is-the-bad-sample-complexity-specific-to-parity)).

Nor does every Gaussian rate description identify an exact GP posterior: this distinction is important for $0<\gamma<1$, as explained in [Question 11](#11-does-a-quantitative-central-limit-theorem-make-all-0gamma1-into-gaussian-conditioning).

**Related Gaussian-process lower bounds.** There is a separate [NNGP note](side-results/nngp-sample-complexity/paper.pdf) with an exponential confidence lower bound for a deep, variance-normalized tanh GP family. Its depth grows with the input dimension. It should not be silently substituted for the fixed-depth theorem for all $\gamma<1$.

At fixed depth and the usual NNGP scaling, a [later side result](side-results/standard-nngp-parity/paper.pdf) proves superpolynomial and nearly exponential confidence lower bounds for full parity; [Question 12](#12-can-we-classify-all-tuples-of-layerwise-scaling-exponents) states them. Whether $\exp(\Omega(d))$ samples are needed at that scaling is open.

## 10. What do the three $\gamma<1$ learners look like in the infinite-width limit?

**All three are described by one arcsine kernel $K$ on the Boolean cube: a Gaussian process with covariance $K$ conditioned on the training signs ($\gamma<0$), the same process also conditioned on a margin at every input ($\gamma=0$), and concentration on the signs of the functions of least squared $`K`$-norm satisfying both constraints ($0<\gamma<1$).**

The three **$`\gamma<1`$ learners** are the regimes $\gamma<0$, $\gamma=0$ and $0<\gamma<1$ of the one-parameter family of prior scalings in [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings). Each is the Bayesian posterior for the network of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here): a tanh network on $\lbrace -1,1\rbrace ^d$ with $L-1$ hidden layers of width $N$ and a constant input coordinate, whose Gaussian weight prior is conditioned on a global output margin and then on exact training labels. All limits here are width first: $N\to\infty$ with the dimension $d$, the depth $L$, and the training sample fixed.

**The kernel.** As the width tends to infinity at fixed $\gamma<1$, the hidden preactivations diverge and tanh acts as a sign function. Each layer then maps the correlation between two inputs through the arcsine function $\Psi$ below. The three $\gamma<1$ learners are thus described by one kernel on the cube:

$$
K(x,y)=\Psi^{\circ(L-1)}\left(\frac{1+x\cdot y}{d+1}\right),\qquad \Psi(t)=\frac2\pi\arcsin t .
$$

The $1$ is the constant input coordinate.

**The three limits.**

- **$`\gamma<0`$.** After an output normalization, the posterior is the law of a centered Gaussian process $G$ on the cube with covariance $K$, conditioned on the training signs. The original fixed margin vanishes under this normalization.
- **$`\gamma=0`$.** $G$ is also conditioned on a fixed absolute margin, $\lvert G(x)\rvert>a$ at every input, where $a>0$ comes from the global output-margin condition of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here).
- **$`0<\gamma<1`$.** The posterior concentrates on the signs of the functions $v$ that minimize the energy $v^{\mathsf T}K^{-1}v$, the squared $`K`$-norm, subject to two constraints: $\lvert v(x)\rvert\ge a$ at every input, and the correct signs at the training inputs. Tied minimizers may receive any weights: as [Question 11](#11-does-a-quantitative-central-limit-theorem-make-all-0gamma1-into-gaussian-conditioning) explains, this Gaussian description holds at leading exponential order, and smaller corrections can change the relative weights of ties.

**Error criteria.** As in [Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23), the **Gibbs error** is the expected error of one posterior draw. The **confidence failure** is the fraction of test inputs at which the posterior gives the correct label probability at most $2/3$.

These are the learners for which [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings) records exponential full-parity lower bounds. [Questions 13](#13-for-gamma1-how-close-are-we-to-a-domegak-lower-bound-on-the-sample-complexity-of-sparse-xor) and [14](#14-for-gamma1-is-the-bad-sample-complexity-specific-to-parity) study which other targets they find hard or cheap.

<a id="10-does-a-quantitative-central-limit-theorem-make-all-0gamma1-into-gaussian-conditioning"></a>

## 11. Does a quantitative central limit theorem make all $0<\gamma<1$ into Gaussian conditioning?

**A Gaussian rate function is valid throughout $0<\gamma<1$, but it does not identify the conditional posterior.** Here $\gamma$ is the exponent of the one-parameter family of prior scalings of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings), and width is taken to infinity first. Moderate deviations justify a Gaussian rate function in this interval. At that order, the learner has the Gaussian minimum-energy description of [Question 10](#10-what-do-the-three-gamma1-learners-look-like-in-the-infinite-width-limit). But conditioning on rare events can magnify smaller corrections that a leading-rate approximation discards.

The [Gaussian-conditioning paper](side-results/subcritical-gaussian-conditioning/paper.pdf) proves a relative approximation in the range $0<\gamma<1/2$, under its stated finite-domain assumptions, and gives an actual tanh-network counterexample at and above $\gamma=1/2$. Covariance fluctuations generate a correction on the scale $N^{2\gamma-1}$. This is smaller than the leading $N^\gamma$ rate, but can change the relative weights of tied minimum-energy functions. It can even change whether posterior confidence exceeds $2/3$, the correctness criterion of [Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23).

The minimum-energy description determines which functions can retain posterior mass, but above the fluctuation threshold it need not determine the weights of tied minimizers. Exact Gaussian conditioning throughout $0<\gamma<1$ is therefore a stronger, false claim. The exponential parity lower bound of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings) survives because it controls all the relevant minimizers, rather than choosing Gaussian mixture weights among ties; [Question 7](#7-why-are-mixtures-of-individually-bad-predictors-not-already-a-problem-at-23) explains why that suffices at the $2/3$ threshold.

<a id="9-can-we-classify-all-tuples-of-layerwise-scaling-exponents"></a>
<a id="13-what-is-known-at-the-usual-nngp-scaling"></a>
<a id="14-what-is-the-layer-collapse-argument-for-general-scaling-tuples-and-why-is-it-not-a-proof"></a>
<a id="15-can-a-scaling-make-the-prior-prefer-something-other-than-small-circuits"></a>

## 12. Can we classify **all** tuples of layerwise scaling exponents?

**We do not have learning results for all exponent tuples.** Off the one-parameter line of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings), the usual NNGP (neural-network Gaussian process) tuple has proved parity lower bounds. Two one-hidden-layer regions have proved prior orderings: one from collapse, and one from strong readout regularization. The remaining regions below are predictions motivated by comparisons of Gaussian energy costs.

**Notation.** Write a general variance tuple as

$$
\mathrm{Var}\,W^1=c_1N^{-a_1}/d,
\quad \mathrm{Var}\,W^s=c_sN^{-a_s},
\quad \mathrm{Var}\,v=c_LN^{-a_L}.
$$

Here $W^1$, $W^s$ with $1<s<L$, and $v$ are the first-layer, internal, and readout weights of the network of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here), $N$ is its width, and the gains $`c_s>0`$ are constants. Our one-parameter family of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings), with exponent $\gamma$, occupies only the line

$$
(a_1,a_2,\ldots,a_{L-1},a_L)
=(\gamma-1,\gamma,\ldots,\gamma,\gamma+1).
$$

In contrast, the usual nondegenerate tanh NNGP scaling is $(0,1,\ldots,1,1)$. All discussion below fixes depth and dimension before taking width to infinity, and retains our global output-margin and exact-label conditioning conventions.

**What is the layer-collapse argument?** The [original slides](https://kaarelh.github.io/ai/nnbayes-generalization.pdf) try to reduce the many layer scales to a small number of effective learners by asking where it is cheapest to perform the computation. They first assume that the *conditioned* network has order-one hidden preactivations: no hidden layer becomes nearly linear through vanishing amplitudes, or fully saturated through diverging amplitudes. They also take the first layer to be a fixed random embedding. Under those assumptions, the proposed argument is:

1. **Assign each layer a price.** With order-one incoming activations, making a positive fraction of a hidden layer's neurons perform a specified task has a Gaussian energy price of order $`p_s=1/\sigma_s^2=N^{a_s}`$ when this is a rare event; here $`\sigma_s^2`$ is that layer's weight variance up to factors independent of $N$. A single readout has price $`p_L=1/(N\sigma_L^2)=N^{a_L-1}`$. Prices here mean negative log-probability scales; they omit representation entropy and the task's geometry.
2. **An expensive layer followed by a cheaper one can shrink and amplify.** Suppose a useful feature comes from the term of degree $k$ in tanh's Taylor expansion. Shrinking the incoming weights by $t$ makes that feature smaller by $t^k$. Amplifying it downstream by $t^{-k}$ restores its size. The schematic cost is $`p_s t^2+p_{s+1}t^{-2k}`$, minimized at $`t_{\mathrm{opt}}=(k p_{s+1}/p_s)^{1/(2k+2)}`$.

   If the earlier layer is increasingly more expensive, the optimum has $t\to0$. This is the proposed **collapse**: a layer operates near zero, and a later layer amplifies its small signal. Recovering a particular nonlinear term also requires cancelling lower Taylor terms; simple amplification alone does not do that. The slides exclude this outcome using their order-one-activation assumption. They do not classify the collapsed learner.
3. **A cheaper prefix followed by an expensive suffix might finish early.** The proposed “truncation” is to compute the answer in the cheap prefix and have the expensive tail transmit it. The resulting prior would resemble a shallower learner. This step needs an efficient way to move the computation into the prefix; universal approximation alone does not provide one.
4. **Balance the remaining live layers.** If the internal variances are comparable, equating their price to the readout price gives $`a_L=a_s+1`$. At the fan-in scale $`a_s=1`$, changing an empirical feature distribution costs order $N$, whereas forcing a margin through the readout costs order $`N^{a_L-1}`$. Their competition occurs at $`a_L=2`$, the critical case ($\gamma=1$ on the one-parameter line). This motivates the slides' kernel/feature-learning picture.

**Why isn't that a proof?** For several inputs at once, prescribing preactivations $u$ from an incoming feature matrix $A$ costs $u^\top(AA^\top)^+u/(2\sigma^2)$, when feasible. The full Gram matrix controls which computations are possible and affordable. Scalar prices miss its rank and conditioning, representation entropy, and changes in earlier features induced by later labels. Collapsing, saturating, and unequal-depth representations are also legitimate possibilities for the actual prior. [Appendix I of the audit](side-results/strong-prior-appendix-audit/paper.pdf) explains these gaps. The heuristic is useful, but its standing assumption excludes part of the space we want to understand.

**Amplitude bookkeeping.** Outside the order-one-activation assumption, let typical *unconditioned* hidden activation variance scale as $`N^{-h_s}`$. For fixed-depth tanh networks the amplitude heuristic is

$$
h_1\approx\max\lbrace a_1,0\rbrace ,\qquad
h_s\approx\max\lbrace a_s+h_{s-1}-1,0\rbrace ,
$$

and output variance has scale $`N^{1-a_L-h_{L-1}}`$. A negative value before taking a maximum indicates diverging preactivations and saturation. This recursion helps locate possible linear or saturated layers; it does not determine what rare conditioning selects.

**Do we still expect just circuit learning versus exponential sample complexity?** Those remain useful broad possibilities, but we would not currently conjecture an exhaustive two-way classification of *all* tuples. In particular, a different prior mechanism need not imply a different sample-complexity outcome. Here are concrete predictions, with their status:

| Exponent tuples | Prediction and current status |
|---|---|
| $`a_1\le0`$, every internal $`a_s\le1`$, and $`a_L<2`$ | **Conjectured frozen-feature region.** Hidden activations remain order one, possibly saturated. With a nondegenerate limiting kernel and empirical-kernel deviations costing order $N$, forcing margins costs only $`N^{a_L-1}=o(N)`$ when $`1<a_L<2`$. Thus conditioning should leave the leading kernel fixed. Exponential parity sample bounds are plausible but still require a spectrum and posterior-confidence argument for these kernels. The usual NNGP tuple $(0,1,\ldots,1,1)$ lies in this region and now has proved superpolynomial and nearly exponential lower bounds; see the results for it below the table. |
| Exact fan-in hidden scaling $`(0,1,\ldots,1,a_L)`$ with $`a_L\ge2`$ | **Endpoint proved; general small-circuit learning beyond it remains open.** The endpoint $`a_L=2`$, which is $\gamma=1$ on the one-parameter line, is proved in our critical results ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)). For one hidden layer and $`a_L>2`$, the stronger-readout result below identifies a saturated affine-threshold ordering and gives polynomial IID learning on threshold targets. It does not establish a circuit prior or polynomial learning for all small-circuit targets. Deeper networks need a separate analysis. |
| One hidden layer: $`(a_1,a_L)=(a,b)`$ with $a>0$ and $a\le b\le a+2$ | **Tentative larger circuit-learning region.** Using $M=N^{(b-a)/2}$ active neurons balances feature cost $MN^a$ against readout cost $N^b/M$. At $b=a+2$ (so $M=N$) this is the one-hidden-layer case of the established $\gamma=a+1>1$ family (main result 2 in the [collection index](README.md)). In the interior, the active block is itself a $\gamma'=(a+b)/(b-a)>1$ network at its own width $M$, which suggests that a smaller active population can suffice. A construction alone does not control the remaining neurons or the posterior. |
| One hidden layer: $a>b>1$ | **Proved degree-based prior ordering; learning rate open.** The collapsing layer produces the threshold-degree hierarchy below. It is not a circuit-size prior, but it could still have exponential parity sample complexity. |
| One hidden layer: $`a\ge0`$ and $`b>a+2`$ | **Proved ordering on affine thresholds.** Strong readout regularization suppresses nonthreshold functions whenever a threshold fits the history, and orders threshold functions by their minimum full-cube affine margin norm. The [readout paper](works-in-progress/online-mistakes/isotropic-tanh-readout/paper.pdf) proves polynomial IID learning on threshold targets but exponentially many mistakes on a prescribed order. General small-circuit sample complexity remains open. |

**Power-law exponents alone can miss a relevant change.** For one hidden layer, dividing the readout variance on the boundary `b=a+2`, `a≥0`, by any factor `A_N→∞` gives the same stronger-readout conclusion, even if the factor is only `log log(N+e^e)`. Such a factor leaves the power-law exponents unchanged. Its saturation and affine-norm argument does not apply to the exact factor `A_N=1`. A different construction gives an all-large-width online lower bound for the unchanged tanh strong prior, with a larger calibration history; it does not establish the same fixed-positive-scale conclusion. See [Question 32](#32-why-expect-occam-learning-to-transfer-out-of-distribution) for the input-order separation and its precise qualifications.

In the frozen-feature prediction, $`a_L<1`$ gives a normalized GP with vanishing absolute margin, $`a_L=1`$ retains a fixed global margin, and $`1<a_L<2`$ gives a Gaussian minimum-energy description at leading order; compare the three $\gamma<1$ learners of [Question 10](#10-what-do-the-three-gamma1-learners-look-like-in-the-infinite-width-limit), which have $`a_L=\gamma+1`$. The last statement does not determine posterior weights among tied minimizers ([Question 11](#11-does-a-quantitative-central-limit-theorem-make-all-0gamma1-into-gaussian-conditioning)). These distinctions already occur within the proposed hard-learning side.

**The usual NNGP tuple is another scaling with a result.** At $(0,1,\ldots,1,1)$, hidden preactivations stay of order one. The width limit is therefore the NNGP kernel of the activation itself, not the arcsine kernel of the $\gamma<1$ line ([Question 10](#10-what-do-the-three-gamma1-learners-look-like-in-the-infinite-width-limit)). Since $`a_L=1`$, the global margin survives in the limit, as at $\gamma=0$.

The results concern two learners. The **margin learner** conditions the prior on a global output margin at every input, as in [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here), before conditioning on the training signs; the **sign-only learner** conditions on the training signs only. An input fails when the posterior does not give its correct label probability above $2/3$, the criterion of [Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23). The [standard-scaling paper](side-results/standard-nngp-parity/paper.pdf) proves the following lower bounds for full parity on $d$ bits, at fixed depth and any layer gains, with width taken to infinity first.

- **Global margin, $\tanh$ (proved).** For large $d$, with probability at least $1-e^{-d/10}$ over the sample, $n\le\exp(\frac1{20}\sqrt d\log d)$ uniform iid examples leave at least $1/16$ of the inputs without correct-label probability above $2/3$.
- **Training signs only, every training set (proved).** This is the limit of the margin learner when $`a_L<1`$, and the learner without the global margin at $`a_L=1`$. For every bounded continuous nonconstant activation, every depth and every gain, every training set of size $n\le d^{\sqrt d/10-1/2}/6000$ fails on at least a quarter of the inputs. That includes deliberately chosen training sets.
- **Training signs only, typical samples, $\tanh$ (proved).** $n\le\exp(10^{-3}d\log\log d/\log d)$ uniform iid examples leave at least $3/8$ of the inputs failing, with probability at least $13/16$. It is proved only for $`d\ge d_0`$, where $`d_0`$ is explicit but astronomically large. Its coercivity input is a theorem of the Lean project; the rest of the proof is conventional.

**Open:** whether $\exp(\Omega(d))$ samples are needed, as on the $\gamma<1$ line.

- For the sign-only learner, the proof suggests this would follow from two log-free sampling estimates at linear degree.
- For the margin learner, the paper proves that the per-sample conditioning-cost bound used by the subcritical proof fails at this tuple. The subcritical proof is the proof of the exponential $\gamma<1$ parity lower bound of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings).

So far this tuple sits on the hard-learning side, as the frozen-feature prediction above expects. The proved exponents are not yet the exponential one.

**A collapse calculation can actually be made rigorous.** Consider a network with one hidden tanh layer of width $N$ and tuple $`(a_1,a_L)=(a,b)`$ with $a>b>1$, where the table above places a collapsing layer in the sense of step 2 of the layer-collapse argument. For a Boolean function $f$, let $\mathrm{thr}(f)$, its polynomial threshold degree, be the smallest degree of a real polynomial whose sign equals $f$, as in [Question 14](#14-for-gamma1-is-the-bad-sample-complexity-specific-to-parity). Let $k$ be the smallest positive odd integer at least $\mathrm{thr}(f)$, which is $`\mathrm{thr}(f)^*`$ in that question's notation. Let $`A_{N,f}`$ be the event that the network implements $f$ with the global margin: $f(x)z(x)>1/2$ at every input $x$, where $z$ is the network output. Then its raw prior probability satisfies

$$
\Pr(A_{N,f})=\exp\!\left[-\Theta_f\!\left(N^{(ka+b)/(k+1)}\right)\right].
$$

The [proof note](works-in-progress/scaling-tuples/README.md) supplies matching Taylor-expansion lower bounds and finite-neuron constructions, and converts their energy costs into Gaussian probability bounds. Consequently, after conditioning on any fixed training set, the width-first posterior first minimizes **odd-rounded polynomial threshold degree** among consistent functions. Constants and widths in this result are not uniform in growing dimension; the proof has independent AI-agent checks but is not Lean verified.

**This can sharply disagree with circuit size.** For even dimension, full parity is less probable asymptotically than every other Boolean function except its negation, including functions of exponentially greater circuit complexity. However, excluding the exact target from the limiting posterior does not imply poor test predictions: the remaining functions might be almost correct. So this result establishes a distinct prior-ordering mechanism, **not a third sample-complexity phase or an exponential sample lower bound**. Establishing the learning behavior of this explicit collapsed region is a useful next test of the broad dichotomy between circuit learning and exponential sample complexity discussed above.

<a id="11-for-gamma1-how-close-are-we-to-a-domegak-lower-bound-on-the-sample-complexity-of-sparse-xor"></a>
<a id="17-for-gamma1-how-close-are-we-to-a-domegak-lower-bound-on-the-sample-complexity-of-sparse-xor"></a>

## 13. For $\gamma<1$, how close are we to a $d^{\Omega(k)}$ lower bound on the sample complexity of sparse XOR?

**Proved at the natural sparse scale for $\gamma<0$. For $0<\gamma<1$, the proved bounds give $\exp(\Omega(k))$; for growing $k$ at fixed depth, the full natural scale is open there and at $\gamma=0$.**

Sparse XOR is the parity of $k$ of the $d$ input bits. The **$`\gamma<1`$ learners** are the Bayesian posteriors of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here) at the prior scalings $\gamma<0$, $\gamma=0$ and $0<\gamma<1$ of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings), with width taken to infinity first ([Question 10](#10-what-do-the-three-gamma1-learners-look-like-in-the-infinite-width-limit)). A test input fails the **$`2/3`$ confidence criterion** when its correct label gets posterior probability at most $2/3$ ([Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23)).

**The natural scale** is

$$
\exp\!\left(\Omega\!\left(k\log\frac{ed}{k}\right)\right).
$$

For $k\le d^{1-\eta}$ with fixed $\eta>0$, this is $d^{\Omega(k)}$. For $k=d$, it becomes exponential in $d$, as it must: observing most of the finite input space is enough.

**Proved for $\gamma<0$:** the natural sparse scale, at the $2/3$ confidence criterion, with width taken first. The theorem gives a fixed positive failure fraction; its constant is small.

**Proved for $0<\gamma<1$:** for growing sparse parity, a lower bound of the form

$$
n\le\exp\!\left(c\max\left\lbrace k,\sqrt{k}\log\frac{e(d+1)}{\sqrt{k}}\right\rbrace \right).
$$

This includes the desired $\exp(\Omega(k))$ obstruction, but does not give the full natural sparse scale. Two further results:

- For $k\le d^{1-\eta}$, a [refinement](side-results/intermediate-parity/paper.pdf) proves failure at specified sample sizes $n$ with $\log n$ of order $\max\lbrace k^{\theta}\log(ed/k),\,k[\log(ed/k)]^{2-1/\theta}\rbrace$, where $`\theta=\theta_L\in(1/2,1)`$ is an exponent that depends on the depth $L$, with $`\theta_2\approx0.719`$ at depth two. It does not assert failure at every smaller $n$.
- When depth grows as $`\log_2\log\log d+O(1)`$ and $`d^{\eta_1}\le k\le d^{1-\eta_2}`$, the [growing-depth paper](side-results/growing-depth-parity/paper.pdf) reaches the natural scale at specified sample sizes.

Neither settles the fixed-depth natural scale.

**Open:** that full growing-sparse scale for $0<\gamma<1$, and the corresponding growing-sparse endpoint problem at $\gamma=0$.

**There is a genuine regime distinction at small $k$.** A one-coordinate parity learns with $O(\log d)$ examples for $0<\gamma<1$. A uniform $d^{ck}$ claim covering all $k\ge1$ in that regime is therefore false. This does not disprove the proposed bound restricted to sufficiently growing $k$.

**Random versus selected training sets.** See the [sparse parity](side-results/sparse-parity/paper.pdf) and [growing positive-subcritical parity](side-results/growing-sparse-positive/paper.pdf) papers. Their results are for iid samples, not lower bounds for an active learner allowed to choose informative inputs. Typical sampling is essential for $0<\gamma<1$: [deliberately selected](side-results/selected-examples-parity/paper.pdf) training sets of size $`d^{O_\delta(\sqrt k)}`$ teach the parity of sufficiently large odd $k$ bits to error at most $\delta$ when $`d\ge(C_Lk)^{C_Lk}`$, where $`C_L`$ depends only on the depth $L$.

For $\gamma<0$, a [later work-in-progress note](works-in-progress/beyond-parity/README.md), with independent AI-agent checks only, gives a lower bound for every training set, selected or not. For any fixed $c\le1/2$ and large $k$, fewer than $(d/\sqrt k)^{c\sqrt k}$ examples leave the confidence-failure fraction above a constant depending on $c$. This uses its Proposition 3 with $r\asymp\sqrt k$ and the Aspnes–Beigel–Furst–Rudich bound. The exponent has the same order as the selected-set upper bound above. Whether selected sets of that size suffice at $\gamma<0$ is open.

[Question 14](#14-for-gamma1-is-the-bad-sample-complexity-specific-to-parity) gives explicit bounds by powers of $d$ for parities of fixed size $k\ge2$, and treats targets other than parity.

<a id="for-gamma1-is-the-bad-sample-complexity-specific-to-parity"></a>
<a id="16-for-gamma1-is-the-bad-sample-complexity-specific-to-parity"></a>
<a id="18-for-gamma1-which-targets-need-a-high-power-of-d-samples-and-which-are-cheap"></a>
<a id="19-for-gamma1-which-targets-need-exponentially-many-samples"></a>
<a id="20-how-do-the-gamma1-learners-sample-costs-compare-with-what-sgd-needs"></a>
<a id="21-is-there-a-small-circuit-that-gradient-descent-learns-but-the-gamma1-learners-provably-cannot"></a>
<a id="22-do-the-gamma1-sign-posteriors-and-kernel-regression-find-the-same-targets-hard"></a>

## 14. For $\gamma<1$, is the bad sample complexity specific to parity?

**No. Low-degree threshold approximation identifies many hard targets beyond parity.** Fixed juntas can require high powers of the ambient dimension, and a target containing a large parity on a constant-codimension subcube can require exponentially many samples. Other targets, including majority, have polynomial upper bounds. These results do not yet characterize all efficiently learned targets.

**Scope.** The **$`\gamma<1`$ learners** are the Bayesian network posteriors of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here) at the prior scalings $\gamma<0$, $\gamma=0$ and $0<\gamma<1$ of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings), with width taken to infinity first. [Question 10](#10-what-do-the-three-gamma1-learners-look-like-in-the-infinite-width-limit) describes them through one arcsine kernel on the cube. All Bayesian results in this answer concern these learners, except the two-head variant and the kernel-regression comparison below. The greedy learner and the Adam runs below are other learners, included for comparison.

**Other regimes and depths.** At each fixed depth, the $\gamma\ge1$ learners have polynomial sample bounds in bounded-weight target complexity, including for parity ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)). Joint polynomial dependence on Boolean-circuit width and depth is available under the additional prior restrictions of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence). The unrestricted arbitrary-depth problem has the conditional obstruction of [Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction). At depth linear in $d$, the deep NNGP family of [Question 9](#9-how-do-the-nnbayes-results-here-relate-to-nngp-and-kernel-regression) and a deep family at $\gamma\le0$ from a [side result](side-results/gamma-below-one/paper.pdf) fail on every target, so their lower bounds say nothing specific about parity.

**From parity to other targets.** The exponential lower bounds for $\gamma<1$ summarized in [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings) come from the [subcritical paper](main-results/subcritical-exponential/paper.pdf). They are stated for parity. Applied to another target, the same proof gives a bound governed by how far the target is from polynomial threshold functions of low degree. Concretely:

- **Many targets other than parity need a high power of $d$ samples.**
  - For a **junta**, a target that depends on a constant number of coordinates independent of $d$, the exponent is roughly its threshold degree, defined below.
  - For example, $`h=\mathrm{MAJ}(x_1x_2,x_3x_4,x_5x_6)`$ needs at least about $d^2$ samples in every $\gamma<1$ regime, and about $d^3$ at $\gamma<0$. This holds even under the confidence criterion of [Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23).
  - A function $g$ that mixes a three-bit parity with a three-bit majority needs at least about $d^3$ samples at $\gamma<0$, although SGD is conjectured to learn it from about $d$.
- **Some targets with full Fourier degree are cheap.** Majority of all $d$ bits is learned from polynomially many samples.
- **A large parity on a subcube is enough for an exponential bound.** Parity is close to threshold functions of degree about $\sqrt d$, so this distance argument gives it only $\exp(\Theta(\sqrt d\log d))$. The exponential parity bound uses two further margin-sensitive lemmas. These localize. Suppose the target equals a parity of linearly many bits wherever a constant number of other coordinates take fixed values. Then it needs $\exp(\Omega(d))$ samples, whatever it does elsewhere.
- **Such a target can still be easy for a layerwise learner.** The target $`f^*`$ is a sign-staircase on half of the cube and full parity on the other half. The $\gamma<1$ learners need exponentially many samples for it (proved). A layerwise greedy learner provably learns it from polynomially many. Adam on a two-head network learned it at every dimension tested, up to $d=35$, but this range cannot separate polynomial from exponential growth, and a plain fully connected network did not learn it at $d=23$, 27, or 31 (numerical).
- **Which targets are learned well is open.** Every fixed junta is learned from polynomially many samples, with an exponent set by its threshold degree, and so is majority of all $d$ bits (proved). Beyond such examples, we know no natural class of targets of growing complexity that these learners learn well, and no characterization.

**Sources and status.** The [supporting note](works-in-progress/beyond-parity/README.md) gives the statements, proofs, and checks behind this answer, and a [second note](works-in-progress/beyond-parity/subcube-parity.md), the subcube note, covers parity on a subcube and the target $`f^*`$, including the greedy learner and the numerical runs. Their new arguments combine lemmas of the subcritical paper, standard learning-theory bounds, and elementary Boolean-function facts. They have independent AI-agent checks, but they are not Lean verified and have not been reviewed by a human.

**Setting and criteria.** Write $K$ for the arcsine kernel of [Question 10](#10-what-do-the-three-gamma1-learners-look-like-in-the-infinite-width-limit). At $\gamma<0$, after an output normalization, the posterior is a centered Gaussian process with covariance $K$ conditioned on the training signs; at $\gamma=0$, the same process is also conditioned on an absolute margin $a>0$ at every input. At $0<\gamma<1$, the posterior concentrates on the signs of the minimum-energy functions: those of least $`K`$-norm with absolute value at least $a$ at every input and the correct training signs. **Gibbs error** is the expected error of one posterior draw; **confidence failure** is the fraction of test inputs whose correct label gets posterior probability at most $2/3$ ([Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23)).

**Notation.** For a target $f$ on $\lbrace -1,1\rbrace ^d$:

- Its **threshold degree** $\mathrm{thr}(f)$ is the least degree of a real polynomial whose sign equals $f$ at every input. Every nonconstant halfspace, including majority and AND, has threshold degree one. Parity of $k$ bits has threshold degree $k$.
- $`\mathrm{err}_r(f)`$ is the least fraction of uniformly distributed inputs on which a polynomial threshold function of degree at most $r$ disagrees with $f$. It is positive exactly when $r<\mathrm{thr}(f)$.

Other notation:

- For an integer $k$, $`k^*`$ denotes $k$ rounded up to an odd integer.
- $n$ is the number of training examples.
- $\beta=2^{-(L-1)}$, where $L-1$ is the number of hidden layers, governs the decay of the spectrum of $K$, and costs a factor $d^{\beta}$ or $d^{2\beta}$ in some bounds below.
- The constants $`c_f,C_f>0`$ depend on $f$, the depth, and at $0\le\gamma<1$ the margin $a$, but not on $d$. The statements hold for large $d$.

**Lower bounds for every target.** For smaller training sets, the [subcritical paper](main-results/subcritical-exponential/paper.pdf) proves its parity lower bounds in three steps:

1. For typical uniform iid training inputs, every labeling has an interpolant of small $`K`$-norm that satisfies the margin condition at every input. At $\gamma<0$, where there is no such margin, the analogue holds for every training set: the posterior mean has squared $`K`$-norm at most $n$.
2. The eigenvalues of $K$ decay with Fourier degree, so posterior-typical functions are close to polynomial threshold functions of low degree.
3. Parity is far from all such functions.

For large training sets, the paper instead replaces steps 2 and 3 by the margin-sensitive parity lemmas described below. The [supporting note](works-in-progress/beyond-parity/README.md) on targets beyond parity uses a simpler step 2 that does not depend on the target at any sample size: it bounds the high-degree part of the posterior by Markov's inequality. Replacing step 3 by $`\mathrm{err}_r(f)`$ then gives a lower bound for every target. The bound holds while $n$ stays well below about $\binom{d+1}{r+2}$, up to small polynomial factors. At $\gamma=0$ the fixed-degree version also uses the paper's posterior-amplitude lemma.

**Juntas of threshold degree at least two.** For a junta $f$ with $t=\mathrm{thr}(f)\ge2$:

- **$`\gamma<0`$ (proved).** Confidence failure is at least $`\mathrm{err}_{t^*-2}(f)/2>0`$ on every training set with $`n\le c_fd^{t^*}`$. Up to a logarithmic term, $`C_fd^{t^*+1}/\varepsilon`$ iid samples bring it below $\varepsilon$.
- **$`\gamma=0`$ (proved).** For typical uniform iid samples with $`n\le c_fd^{t^*-2\beta}`$, the Gibbs error is at least $`\mathrm{err}_{t^*-2}(f)/2`$. As at $\gamma<0$, about $`C_fd^{t^*+1}/\varepsilon`$ iid samples bring the confidence failure below $\varepsilon$.
- **$`0<\gamma<1`$ (proved).** For typical uniform iid samples with $`n\le c_fd^{t^*-\beta}`$, every minimum-energy sign function has error at least $`\mathrm{err}_{t^*-2}(f)/2`$. Order $`C_fd^{t^*}/\varepsilon^2`$ samples bring every minimizer's error below $\varepsilon$.

The sample-size exponents of these lower and upper bounds differ by at most two. The proofs also give more than these halved bounds. For $`n=o(d^{t^*})`$ at $\gamma<0$, $`n=o(d^{t^*-2\beta})`$ at $\gamma=0$, and $`n=o(d^{t^*-\beta})`$ at $0<\gamma<1$, the lower bound is $`\mathrm{err}_{t^*-2}(f)-o(1)`$.

**From Gibbs error to confidence.** At $0\le\gamma<1$ these lower bounds concern Gibbs error. By [Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23)'s second inequality at $q=2/3$, a Gibbs-error lower bound $R$ gives a confidence-failure lower bound $(3R-1)/2$, which is positive only when $R>1/3$. Since $`\mathrm{err}_r(f)\le1/2`$, the halved bounds never give a confidence statement, but the sharper ones can. Two examples:

- **A majority of XORs.** $`h=\mathrm{MAJ}(x_1x_2,x_3x_4,x_5x_6)`$ has threshold degree two and $`\mathrm{err}_1=11/32>1/3`$.
  - At $\gamma<0$, its confidence failure stays at least $11/32-o(1)$ on every training set with $n=o(d^3)$.
  - At $0\le\gamma<1$, its confidence failure is at least $(3\cdot11/32-1)/2-o(1)=1/64-o(1)$, for $n=o(d^{3-2\beta})$ at $\gamma=0$ and $n=o(d^{3-\beta})$ at $0<\gamma<1$.
- **A parity–majority mixture.** Let $g$ be the function equal to $`x_1x_2x_3`$ when $`x_4=1`$ and to $`\mathrm{MAJ}(x_1,x_2,x_3)`$ when $`x_4=-1`$. It has threshold degree three and $`\mathrm{err}_1=3/16`$, so at $\gamma<0$ it needs at least about $d^3$ samples.

**Sparse parity.** The $`k`$-bit parity $`\chi_k(x)=x_1\cdots x_k`$ with fixed $k\ge2$ is also covered, at the natural scale $d^{\Omega(k)}$ of [Question 13](#13-for-gamma1-how-close-are-we-to-a-domegak-lower-bound-on-the-sample-complexity-of-sparse-xor). For example, two-bit XOR has $`\mathrm{err}_1=1/4`$, so at $\gamma<0$ its confidence failure stays at least $1/4-o(1)$ on every training set with $n=o(d^3)$. At $0\le\gamma<1$ these sparse-parity bounds hold only for Gibbs error. [Question 13](#13-for-gamma1-how-close-are-we-to-a-domegak-lower-bound-on-the-sample-complexity-of-sparse-xor)'s open problems concern $k$ growing with $d$, where the constants and $`\mathrm{err}_{k^*-2}(\chi_k)`$ degrade.

**Cheap targets: threshold degree one (proved; standard PAC-Bayes and margin arguments).**

- **Halfspace juntas.** Every halfspace junta, including majority and AND of a constant number of bits, is learned from at most about $d^2/\varepsilon$ samples at $\gamma\le0$ and $d/\varepsilon^2$ at $0<\gamma<1$.
- **Majority of all $d$ bits ($d$ odd).** It depends on every coordinate and has Fourier degree $d$. It costs at most about $d^3/\varepsilon$ samples at $\gamma\le0$ and $d^2/\varepsilon^2$ at $0<\gamma<1$.

Full Fourier degree is therefore no obstacle for these learners. A sign prediction needs only a polynomial with the right sign, and the sign of majority's degree-one part is majority itself.

**Open: high threshold degree on nearly constant targets.** Exact threshold degree is a worst-case notion. Functions with high threshold degree, such as the Minsky–Papert AND of ORs, can be nearly constant under uniform inputs. For such targets our lower bounds are weak, because $`\mathrm{err}_r(f)`$ is small. Our upper bounds are also weak, because exact sign representations need high degree or tiny margins. So the sample complexity of such targets for these learners remains open.

**Numerical illustrations.** The supporting note's numerical illustrations only illustrate the asymptotic statements. At $d=12$, $L=2$, and $\gamma<0$:

- majority of seven bits reaches confidence failure $0.03$ at $n=200$;
- three-bit parity falls below $0.01$ by $n=2400$;
- $g$ still fails at $n=2400$ on $23\%$ of all inputs and $41\%$ of unseen ones.

In these runs, $g$ is learned more slowly than three-bit parity. The supporting note's explanation, via $g$'s larger kernel norm, is heuristic.

**Exponential failure uses more of parity's structure.** The same distance argument gives exponential lower bounds for every target that stays a constant distance from threshold functions of degree linear in $d$. At $\gamma<0$ they hold on every training set. At $0\le\gamma<1$ they hold in Gibbs error for typical samples, and only for $n\le e^{d/25}$. Most Boolean functions are of this kind, but that says little, since a random function needs exponentially many samples for any learner.

Parity, by contrast, is close to threshold functions of degree about $\sqrt d$, so the distance argument gives it only $\exp(\Theta(\sqrt d\log d))$. The [subcritical paper](main-results/subcritical-exponential/paper.pdf)'s exponential parity theorem reaches $\exp(\Omega(d))$ through two further margin-sensitive lemmas. Both use the fact that parity changes sign along every edge of the cube.

**Parity on a subcube (proved).** These lemmas localize to any subcube on which the target is a parity. Write inputs as $(x,z)$ with $x\in\lbrace -1,1\rbrace ^d$ and $z\in\lbrace -1,1\rbrace ^k$, and let the $\gamma<1$ learners act on all $d+k$ input bits, with $d+k$ in place of $d$ in the kernel $K$. Fixing $`z=z_0`$ gives a subcube of codimension $k$; here $k$ is the codimension, not a parity size. Suppose that on one such subcube the target equals $\pm$ a parity of at least $`c_Rd`$ of the $`x`$-coordinates, with arbitrary values elsewhere. Fix $k$, $`c_R`$, the depth, and the margin. Then there is $c>0$ such that, for large $d$, every $n\le e^{cd}$, and every fixed $\gamma<1$, the following holds with probability at least $3/4$ over uniform iid samples:

- in the width limit, at least $1/16$ of the subcube fails the confidence criterion, so at least $2^{-k}/16$ of all inputs fail;
- at $\gamma<0$, at least $3/8$ of the subcube fails even with the threshold lowered to $13/20$.

Labels off the subcube enter the subcritical paper's proof only through bounds that hold for every labeling, so they cannot help on the subcube. The proof's constant $c$ is at worst of order $8^{-k}$. The [subcube note](works-in-progress/beyond-parity/subcube-parity.md) covers this theorem, called the subcube theorem below; it is applied with codimension one to the target $`f^*`$ below.

**Open:** targets that are a large parity only on subcubes of linear codimension. Inner product mod 2 is an example: fixing half of its coordinates leaves a parity of about a quarter of them. The [supporting note](works-in-progress/beyond-parity/README.md) suggests that the margin-sensitive lemmas transfer to such targets one restriction at a time (extension suggested by the proof), but this has not been written out.

**Targets without a parity subcube.** The sign-staircase $`\mathrm{sign}(x_1+x_1x_2+\cdots+x_1\cdots x_d)`$, with $d$ odd, needs at least $\exp(\Omega(\sqrt d\log d))$ samples for these learners in all three regimes (proved). The distance argument cannot give more, because the sign-staircase is close to threshold functions of degree $O(\sqrt{d\log(1/\varepsilon)})$. Whether it is exponentially hard is open. The sign-staircase is also one half of the target $`f^*`$ below.

Every function of $`\sum_ix_i`$ alone has the same ceiling for the distance argument. Some such functions still reach $\exp(\Omega(d))$, for example $(-1)^{\lfloor w/2\rfloor}$, where $w$ is the number of coordinates equal to $-1$. The argument uses a random restriction that ties coordinates together in blocks (extension suggested by the proof: the target-dependent steps of the subcritical paper were audited, but the transferred proof has not been written out).

**Comparison with SGD.** The **leap** $\mathrm{Leap}(f)$ of a target is the least $\ell$ such that the sets in its Fourier support can be ordered so that each contains at most $\ell$ coordinates outside the union of the earlier ones.

- [Abbe, Boix-Adserà, and Misiakiewicz](https://arxiv.org/abs/2302.11055) conjecture that online SGD on two-layer networks learns a junta from about $d^{\max(\mathrm{Leap}-1,1)}$ samples. They prove a version for a class of targets on Gaussian data.
- Their [earlier paper](https://arxiv.org/abs/2202.08658) calls leap one the merged-staircase property. It shows that this property is necessary and nearly sufficient for SGD in the mean-field regime to learn from $O(d)$ samples.

These SGD statements concern exponents for fixed juntas (literature, abstract-level). No theorem here relates SGD to these posteriors.

**High leap forces high threshold degree (proved).** Every Boolean function satisfies $\mathrm{Leap}(f)\le\mathrm{thr}(f)\le\deg f$, where $\deg f$ is the Fourier degree; the proof is elementary. So a junta of leap $\ell\ge2$ has threshold degree at least $\ell$. These learners then need at least about $d^{\ell}$ samples: in confidence on every training set at $\gamma<0$, and in Gibbs error for typical samples at $0\le\gamma<1$, up to a factor $d^{2\beta}$. SGD is conjectured to learn such a junta from about $d^{\ell-1}$.

**The converse fails.** The leap-one target $g$ needs at least about $d^3$ samples at $\gamma<0$, while SGD is conjectured to need about $d$. The [supporting note](works-in-progress/beyond-parity/README.md)'s exhaustive four-bit census suggests that targets like $g$ are common: 97.5% of the leap-one functions depending on all four of their bits have threshold degree at least two.

**Sparse parity versus SGD.** For $`k`$-sparse parity with fixed $k\ge2$, leap, threshold degree, and degree all equal $k$. Under the conjectured rate, SGD needs about $d^{k-1}$ samples. At $\gamma<0$ these learners need between about $`d^{k^*}`$ and $`d^{k^*+1}`$. At $0\le\gamma<1$ they need at least about $`d^{k^*}`$ up to a factor $d^{2\beta}$, in Gibbs error. So the exponents differ only by a small constant. [Barak et al.](https://arxiv.org/abs/2207.08799) find SGD taking $d^{O(k)}$ iterations on sparse parity, near the statistical-query limit.

**A target that gradient descent appears to climb.** For an exponential gap, let $d$ be odd and add one selector bit $z$ to $x\in\lbrace -1,1\rbrace ^d$:

$$
f^*(x,z)=\begin{cases}
\mathrm{sign}\left(x_1+x_1x_2+\cdots+x_1x_2\cdots x_d\right),&z=+1,\\
x_1x_2\cdots x_d,&z=-1.
\end{cases}
$$

On $z=+1$ it is the sign of a staircase. A chain of XOR gates computes the prefix parities, a linear-size majority circuit combines them, and one selector picks the half, so $`f^*`$ has a Boolean circuit of $O(d)$ gates. For $t<d$, each prefix parity $`x_1\cdots x_t`$ correlates with $`f^*`$ at about $(2\pi d)^{-1/2}$, and each extends the previous one by one coordinate, so a learner can find them one at a time. The last, $`x_1\cdots x_d`$, is the full parity that $`f^*`$ equals on $z=-1$.

**On the Bayesian side:**

- **The $\gamma<1$ learners need $\exp(\Omega(d))$ samples (proved).** This is the subcube theorem above with codimension $k=1$, for the $\gamma<1$ learners on all $d+1$ bits. In the width limit, for every $n\le e^{cd}$ and with probability at least $3/4$ over uniform iid samples, at least $1/32$ of all inputs fail the confidence criterion, and at least $3/16$ at $\gamma<0$.
- **Two-head Bayesian networks (proved).** Give the network a shared stack of hidden layers that sees only $x$, and two readouts with equal variances, one used when $z=+1$ and one when $z=-1$. In the width limit, at $\gamma\le0$ the posterior splits into independent posteriors on the two halves, and at $0<\gamma<1$ the minimum-energy problem splits. So the parity half fails exactly as in the [subcritical paper](main-results/subcritical-exponential/paper.pdf). This is a modified prior. Its width limit is two independent Gaussian processes, so its hardness is that of parity on one half.

**On the gradient side:**

- **A layerwise learner provably climbs it (proved).** Consider a greedy procedure in the spirit of the staircase learner of [Abbe, Boix-Adserà, Brennan, Bresler, and Nagaraj](https://arxiv.org/abs/2108.10573). It grows product units $`x_{i_1}\cdots x_{i_m}`$ one coordinate at a time, keeping a unit when its correlation with the target, or with $z$ times the target, is above a threshold. It then trains two linear heads on these units, one for each value of $z$. It finds exactly the $d$ prefix parities from $O(d\log d)$ samples, and the heads reach error $\varepsilon$ from $O(d^2/\varepsilon)$ more. It is a correlation-query procedure, not gradient descent on a standard network. It stalls on parity alone, and on the control target that is $`x_1`$ on $z=+1$ and parity on $z=-1$.
- **Adam on a two-head network learned it at every dimension tested (numerical).** A ReLU network computes three hidden layers of width 512 from $x$, giving $\phi(x)$, and outputs $`w_1\cdot\phi(x)+z\,w_2\cdot\phi(x)`$. It was trained with Gaussian initialization on fresh samples. Its error on the parity half fell below 5% after about $2.7\cdot10^6$, $8.8\cdot10^6$, $1.7\cdot10^7$, $4.8\cdot10^7$, and $7.6\cdot10^7$ samples at $d=19$, 23, 27, 31, and 35.
  - On the control target, the parity half needed about $1.0\cdot10^7$ and $1.8\cdot10^7$ samples at $d=19$ (two seeds) and $1.9\cdot10^7$ and $2.6\cdot10^7$ at $d=23$, and was not learned within $4\cdot10^7$ at $d=27$ or $6\cdot10^7$ at $d=31$.
  - Parity alone, on the same hidden layers with one readout, was not learned at any of $d=19$, 23, 27, and 31, within budgets of $2\cdot10^7$ to $6\cdot10^7$ samples.
  - So on this network, parity was learned only as half of a two-half target, and at $d=27$ and 31 only next to the staircase half.
  - SGD with momentum, in place of Adam, also learned $`f^*`$ at $d=19$: its parity half fell below 5% after $6.4\cdot10^6$ samples and its staircase half after $8.4\cdot10^6$.
- **What the numerics do not show.** There are one or two seeds per dimension, $d\le35$, and at $d=19$ the runs used more samples than there are inputs. This range cannot separate polynomial from exponential growth.
  - A plain fully connected network with $z$ as an ordinary input, the shape of the learners in the subcube theorem, learned $`f^*`$ only at $d=19$ and 21, each time after more samples than there are inputs. With Gaussian initialization it learned the staircase half but not the parity half at $d=23$ and 27, within $5\cdot10^7$ and $6\cdot10^7$ samples, and with PyTorch's default initialization it did not learn $`f^*`$ at $d=31$ within $6\cdot10^7$.
  - Parity alone, on a smaller one-hidden-layer network with Gaussian initialization, was learned at $d=19$, 23, and 27 from $2.3\cdot10^6$, $3.8\cdot10^6$, and $1.6\cdot10^7$ samples, no more than the parity half of $`f^*`$ needed. It was not learned within $1.5\cdot10^8$ samples at $d=31$. With PyTorch's default uniform initialization, the same network learned parity alone at $d=31$ from about $3\cdot10^6$ samples. So the comparison with parity alone depends on the initialization and on the architecture.
- **Which gradient learners can do this?** The [cosine example](../gd-circuit-growth/gated-prior/source/smooth.tex) proves that simultaneous updates to all parameters can learn parity from independent Gaussian initialization with polynomially many examples. It uses two scalar factors per readout, high frequencies and exponentially many units. A comparable claim for the plain network in the experiments remains open. The positive results for almost-full parities, by [Abbe, Cornacchia, Hązła, and Kougang-Yombi](https://arxiv.org/abs/2412.04910), start from $\pm1$ first-layer weights, possibly with Gaussian perturbations of size $O(1/d)$, and a large Gaussian perturbation prevents learning (literature, abstract-level). We read this as an effect of initialization (heuristic).

**Why both halves (heuristic).** Two proved facts suggest why simpler targets do not work for the available proof routes. If a target is within distance $\eta$ of a single parity, all its other Fourier coefficients are at most $2\eta$, so there is little low-degree signal to climb. If instead a target becomes $\pm$ a parity of at least $\alpha d$ bits once some coordinates are fixed at uniformly random values, except with probability $\delta$, then its Fourier weight below degree $\alpha d$ is at most $\delta$. $`f^*`$ avoids both. It is at distance about $1/4$ or more from every parity, and at least about $\alpha/\pi$ of its Fourier weight lies below degree $\alpha d$. Yet it equals a parity exactly on half of the cube.

**Comparison with kernel regression.** For contrast, consider a different predictor built from the same kernel $K$. It is the posterior mean of the centered Gaussian process with covariance $K$, given the noiseless labels as real values. That process is the NNGP of the sign-activation network of [Question 10](#10-what-do-the-three-gamma1-learners-look-like-in-the-infinite-width-limit), not the NNGP at the usual scaling ([Questions 9](#9-how-do-the-nnbayes-results-here-relate-to-nngp-and-kernel-regression) and [12](#12-can-we-classify-all-tuples-of-layerwise-scaling-exponents)). This posterior mean is kernel interpolation, called kernel regression below; by contrast, we call the $\gamma<1$ learners the sign posteriors. Kernel regression's squared error is governed by a target's Fourier weight, whereas the sign posteriors' lower bounds are governed by its distance from low-degree threshold functions.

Write $`\mathrm{wt}_k(f)`$ for the Fourier weight of $f$ at degree $k$, and $`\mathrm{wt}_{>r}(f)`$ for its total weight above degree $r$.

**A lower bound for kernel regression.** For uniformly sampled inputs, the expected squared error of kernel regression depends on the target only through the weights $`\mathrm{wt}_k(f)`$. The [supporting note](works-in-progress/beyond-parity/README.md) proves this by a symmetry argument. For fixed $k$ and $`n\le c_k\,d^{k^*}(d\log d)^{-\beta}`$, where $`c_k>0`$ depends on $k$ and the depth, at least half of the weight at degrees $k$ and above remains as squared error. For $`n=o(d^{k^*}(d\log d)^{-\beta})`$, all of it remains up to $o(1)$.

The odd rounding comes from the odd activation and the constant input coordinate, which together give $`x_1x_2`$ the same eigenvalue as $`x_1x_2x_3`$. This is the lower-bound half of the standard polynomial-regime picture of kernel regression, as in [Mei, Misiakiewicz, and Montanari](https://arxiv.org/abs/2101.10588), whose examples include the hypercube. We have not checked that paper's hypotheses for this kernel.

**The two criteria differ:**

- **Majority of all $d$ bits** keeps weight of order $k^{-1/2}$ above every degree $k\ll d$. Squared error $\varepsilon$ therefore needs at least $d^{\Omega(1/\varepsilon^2)}$ samples once $d$ is polynomially larger than $1/\varepsilon^2$. The sign posteriors learn majority at polynomial cost.
- **AND of all $d$ bits** has degree $d$, but all except $O(2^{-d})$ of its weight is at degree zero. So the regression lower bound gives nothing for it: that bound depends on high-degree weight, not on Fourier degree.
- **The target $`g`$** has $9/16$ of its weight at degree four. Regression keeps its squared error at least $9/16-o(1)$ while $n=o(d^5(d\log d)^{-\beta})$.

**In one direction the criteria are linked.** Since $`\mathrm{err}_r(f)\le\mathrm{wt}_{>r}(f)`$, every target that the fixed-degree, distance-based lower bounds above certify as hard for the sign posteriors is also hard for squared-error regression. This argument does not cover the growing-degree or margin-sensitive bounds.

<a id="12-what-robustness-condition-gives-polynomial-depth-dependence"></a>
<a id="23-what-robustness-condition-gives-polynomial-depth-dependence"></a>

## 15. What robustness condition gives polynomial depth dependence?

**Proved under a restriction on the prior: the clipped prediction score must survive small simultaneous disturbances inside the network, at every input.** The learner is the Bayesian posterior for a fully connected tanh network with $L-1$ hidden layers of width $N$, readout weights $v$, and real output $`z_w(x)`$ on Boolean inputs $x\in\lbrace -1,1\rbrace ^d$ ([Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here)). The exponent $\gamma$ sets how the Gaussian prior variances scale with width, and $\gamma=1$ is mean field ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)).

**The condition.** Add a disturbance $\eta^s$ after each hidden layer $s$ and a disturbance $\eta^{\mathrm{out}}$ at the readout, with total budget

$$
\Vert \eta\Vert _*^2=\sum_{s=1}^{L-1}\frac{\Vert \eta^s\Vert _2^2}{N}+|\eta^{\mathrm{out}}|^2.
$$

For the readout energy $`E_v=N\Vert v\Vert _2^2`$, use radius

$$
r_c(w)=\frac{c}{\sqrt{1+(L-1)E_v}},
$$

where the calibration constant $c>0$ is fixed. Clip the output at the training margin, $T(z)=\max\lbrace -1/2,\min\lbrace 1/2,z\rbrace \rbrace $. Writing $`z_w(x;\eta)`$ for the disturbed output, restrict the Gaussian prior to networks for which

$$
|T(z_w(x;\eta))-T(z_w(x))|\le1/16
$$

at every input and every disturbance in that ball. The theorem imposes no global margin condition: outputs may be arbitrarily close to zero at unobserved inputs ([Question 5](#5-can-we-drop-the-global-margin-condition-imposed-on-every-input-before-training)).

**The guarantee.** For the tanh learner and a layered Boolean target circuit of width $C$, counting constant wires and any compilation overhead, this gives sample complexity polynomial jointly in $d,L,C,c+c^{-1},\varepsilon^{-1},\log(1/\delta)$, simultaneously for every $N\ge C$ and every $\gamma\ge1$. Training requires signed output above $1/2$. With training probability at least $1-\delta$, the posterior-average probability of signed test output at most $1/4$ is at most $\varepsilon$. The test mass where the correct sign has posterior probability at most $2/3$ is then at most $3\varepsilon$; use $\varepsilon/3$ in the sample bound for confidence-error tolerance $\varepsilon$. The proof builds a robust implementation with enough Gaussian prior mass and compresses posterior draws through small internal disturbances.

**Width convention in the Lean theorem.** The circuit model counts the wires actually used by the implementation, including a constant wire when a gate needs one. Padding does not force an additional constant output. The current proof therefore covers the paper's width-one literal, copy and negation cases as well. The [current coverage inventory](lean/review/coverage-extension-2026-10-30.txt) records the repaired convention; the earlier dated statement audit describes the former mismatch. The ReLU/GELU merging theorem has its own explicitly counted constant-wire convention.

**Interpretation.** The condition says that the prediction score must survive a small amount of simultaneous internal numerical error. Clipping avoids treating a change from output $10$ to output $1$ as a prediction failure. The root-mean-square (RMS) normalization, dividing each hidden-layer term by $N$, makes perturbations comparable across widths. The radius compensates for accumulating layer disturbances and readout amplification.

It is nevertheless a particular sufficient condition, with a strong “every input, every perturbation” quantifier. Calling it natural does not establish that arbitrary trained networks satisfy it. [Question 16](#16-how-can-we-check-whether-a-network-satisfies-the-robustness-condition) explains how to certify it, [Question 17](#17-do-gradient-trained-networks-satisfy-the-robustness-condition) reports what is known for trained networks, and [Question 18](#18-can-robustness-be-required-only-near-the-data-or-on-average) discusses requiring it only near the data.

**A different restriction for ReLU and GELU.** A [separate polynomial-depth theorem](works-in-progress/relu-gelu-polynomial-depth/) instead restricts the prior by stability under merging neuron populations. It gives quadratic width dependence up to logarithms. That condition is not proved equivalent to the internal-noise condition above. [Question 25](#25-what-does-the-neuron-merging-restriction-assume-and-what-bounds-does-it-give) describes the merging condition and gives its ReLU/GELU polynomial, and [Question 26](#26-how-natural-is-the-neuron-merging-restriction) discusses how natural it is.

<a id="13-how-can-we-check-whether-a-network-satisfies-the-robustness-condition"></a>
<a id="24-how-can-we-check-whether-a-network-satisfies-the-robustness-condition"></a>

## 16. How can we check whether a network satisfies the robustness condition?

**By a certificate: a sufficient check that bounds how much disturbances introduced at each layer can change the final prediction.** The robustness condition of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence) requires the clipped output to change by at most $1/16$ at every input, under every simultaneous disturbance of the hidden layers and readout within a calibrated noise ball. The radius of that ball is proportional to a fixed calibration constant $c>0$.

**Nonexpansive layers.** One simple certificate requires the internal layers not to amplify Euclidean distances, a property called **nonexpansiveness**. Tanh applied coordinatewise has this property, as does a linear layer whose operator norm, its maximum Euclidean amplification, is at most one. Under these layerwise bounds, Cauchy–Schwarz bounds the readout change by $c$ under the calibrated noise budget of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence). Thus $c\le1/16$ supplies a sufficient certificate.

**Proved:** the robustness restriction used for polynomial-depth generalization also admits more flexible certificates. Finite-radius Jacobian bounds, bounds on reachable activation intervals, and suitable weighted layer metrics can certify the restriction. These allow expansion in one direction or layer when later contraction or saturation controls the total effect; individual operator norms can exceed one.

**What does not certify it.** A Jacobian computed only at the clean network state is not a finite-perturbation certificate. Likewise, flatness under parameter perturbations, a small training-loss Hessian, or robustness to one kind of input noise does not by itself control arbitrary internal disturbances. Explicit examples separate these properties.

[Question 17](#17-do-gradient-trained-networks-satisfy-the-robustness-condition) reports certificates computed for trained networks.

<a id="14-is-the-condition-satisfied-by-actual-gradient-descent-trained-networks"></a>
<a id="25-do-gradient-trained-networks-satisfy-the-robustness-condition"></a>

## 17. Do gradient-trained networks satisfy the robustness condition?

**Sometimes, but not universally; the evidence is deliberately narrower than a general claim about deep learning.** The condition is the robustness restriction of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence): at every input, the clipped output must survive every small simultaneous internal disturbance within a ball of radius proportional to a calibration constant $c$. A **global** certificate ([Question 16](#16-how-can-we-check-whether-a-network-satisfies-the-robustness-condition)) verifies it on the entire input domain.

The certificates below concern fully connected tanh image classifiers and finite Boolean tasks trained with ordinary SGD or Adam. The package also includes ReLU comparisons outside the tanh theorem. These experiments examine stability of trained networks; they do not sample the Bayesian posterior or measure its sample complexity. There are positive global certificates and negative examples.

**A paired experiment on handwritten digits.** In a [study with replayable certificates](works-in-progress/orthogonal-depth-experiment/), width-64 tanh networks learned to predict whether a digit was even or odd. We initialized the internal matrices either as independent Gaussian matrices scaled by inverse square root of width or as their orthogonal factors. All parameters then trained freely by minibatch SGD with momentum. At each of 4, 8, 16, 32 and 64 hidden layers we ran eight paired seeds.

- All 40 orthogonally initialized networks passed the global test at calibration $c=0.03/H$, where $H$ is the hidden depth. This is the calibration in Question 15, so the actual disturbance radius is smaller. In every run a finite counterexample to a larger radius put the largest possible calibration within a factor of 2.63 of the certified lower bound. Of the 40 networks, 39 fitted every training margin. All 39 also passed the training-only check below at per-layer radius $0.005/H^{3/2}$.
- At depth 64 one matched pair made 8 and 7 errors respectively on the same 397 held-out images. Both fitted every training margin. At the same calibration $c=0.001$, the orthogonal model passed the global test on all real inputs. The Gaussian model failed it on a synthetic input from the digit pixel grid. The score moved from about $-0.0292$ to $+0.0346$. The clipped change exceeded $1/16$ even though the prediction was already uncertain. This witness concerns the pixel domain, which includes intermediate gray levels.
- On the **same Gaussian model at the same calibration**, we [verified](works-in-progress/orthogonal-depth-experiment/experiment/train_tube.py) that every signed training score stays above $0.88746$ under the entire disturbance ball. Thus the clipped score is unchanged on all 1,400 training inputs. Here only the set of inputs changes. The model also passes the separate preactivation test in Question 18 at radius $1/256000$ per layer, with squared displacement from initialization of about $9.82$ in the paper's metric.

This gives a reason to take the condition seriously for some deep networks. Initial geometry can persist through unconstrained training. It also illustrates why the global requirement may be too strong. Real inputs and synthetic inputs need not behave alike. This is one small data set at one width, and the sample bounds are qualitative.

**Stable on the data, unstable elsewhere.** One fully fitted MNIST SGD model with 16 hidden layers has rigorous certificates at $c=10^{-3}$ for all 60,000 recorded training inputs and 10,000 held-out inputs, yet a valid off-distribution 8-bit image violates the global condition. The synthetic image has no asserted digit label: the counterexample concerns score stability. The model's training margins were also checked rigorously. This separates stability on the recorded data from stability throughout the input domain. [Question 3](#3-how-important-is-it-that-the-inputs-are-boolean) explains how 8-bit images correspond to Boolean inputs.

**Whole-cube certificates, and a counterexample.** Three Boolean classifiers have exact certificates on their entire nine-bit input cube: model 500 at $c=.03$, and models 504 and 505, each with 64 hidden layers, at $c=.001$. Their saved weights are included in the [experimental package](works-in-progress/depth-experiments/); the small model-500 proof is included in full, and the larger proofs can be regenerated. Conversely, an analytic gradient-descent construction remains perfectly fitted while violating the global condition off the data support. Ordinary gradient descent therefore does not imply the condition.

**Smaller radii (exploratory).** In an explicitly exploratory follow-up, the same fitted 16-hidden-layer MNIST model has an exact **global** certificate at $c=0.001/16$. A separately trained and continued model with 32 hidden layers has one at $c=0.001/32$. Both certificates use the saved trained weights and hold on every real input. The [reproduction guide](works-in-progress/depth-experiments/REPRODUCTION.md) includes the 32-hidden-layer model and an offline verifier. Since the bound of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence) is polynomial in $c+c^{-1}$ and depth, choosing $c=0.001/(L-1)$ for a network with $L-1$ hidden layers still gives polynomial depth dependence. Two depths do not establish an asymptotic training law, and the smaller-radius successes do not erase the primary-radius counterexamples.

**What can be reproduced.** The [earlier experimental package](works-in-progress/depth-experiments/) contains all 70 model summaries, five original checkpoints, selected complete witnesses, and code to regenerate further certificates. The full 21-volume replay archive is not in Git and has no public download URL in the [archive index](works-in-progress/depth-experiments/reproducibility/archive-index.json). The [reproduction guide](works-in-progress/depth-experiments/REPRODUCTION.md) distinguishes immediate offline checks from checks needing public datasets or regenerated proof files. Exact integer/interval certificates are computational proofs, not Lean proofs. Pointwise success at the primary calibration does not establish global support membership; the smaller-radius global certificates are separate claims.

**Neuron merging is a different condition.** The stronger neuron-merging restriction used for quadratic width dependence requires that averaging weights within suitably few groups of neurons barely changes clipped predictions ([Question 25](#25-what-does-the-neuron-merging-restriction-assume-and-what-bounds-does-it-give)). It has its own naturality study, described in [Question 26](#26-how-natural-is-the-neuron-merging-restriction), with fresh trained examples and different certificates. Membership in one condition should not be inferred from membership in the other.

<a id="15-can-robustness-be-required-only-near-the-data-or-on-average"></a>
<a id="26-can-robustness-be-required-only-near-the-data-or-on-average"></a>

## 18. Can robustness be required only near the data, or on average?

**A check on the labeled training inputs alone suffices.** The [training-margin theorem](works-in-progress/training-stability/paper.pdf) uses a condition one could directly train for. At each training example, add an arbitrary error vector before each hidden nonlinearity. Each vector may have root-mean-square size up to $c$, and all layers may be perturbed simultaneously. Check whether the signed output stays above $1/2$. Each example can have a different worst perturbation. The test prediction uses the undisturbed network.

Let $Q$ be the posterior and let $\hat r_c(Q)$ be its average fraction of failed training checks. For a tanh learner and a layered Boolean teacher of width $C$ and $H$ stages, with constant wires counted, one gets

$$
\Pr_{w\sim Q,\;x\sim D}\big[f(x)z_w(x)\le 1/4\big]
\le 2\hat r_c(Q)+\varepsilon
$$

with high probability after a number of examples polynomial in input dimension, $C$, $H$, $c+c^{-1}$, inverse accuracy and log inverse failure probability, uniformly for $N\ge C$ and $\gamma\ge1$.

- Conditioning on passing the training checks makes the empirical term zero. There is no need to check stability on a test input, choose an exceptional region, or draw an additional unlabeled sample.
- For ordinary clean-margin conditioning the term stays in the bound. Proving that it is small for the ordinary posterior is a separate problem. A bound that required no such extra hypothesis would run into the [conditional obstruction](works-in-progress/conditional-nonpolynomial-learning/).
- With trainable internal biases one can instead check whether each example retains its margin in a ball of weight perturbations. The paper specifies the metric. This is related to sharpness-aware training, but one perturbation maximizing the average training loss can miss vulnerabilities of individual examples.

**Can ordinary gradients replace a search for the worst disturbance?** There is a [sufficient pair of tests](works-in-progress/clean-gradients/). On each training example form the Jacobians between hidden layers, including every consecutive segment. Check that their norms are moderate and that restricting a matrix to two sufficiently small sets of neurons gives a small norm. Both tests use the clean forward pass. They give a polynomial-depth learning theorem for tanh at every $\gamma\ge1$, either with a hard bound or with a penalty on the largest sensitivity on the training set.

The second test has a cost. Searching over all small sets can be expensive. But there is a reason to worry about them. A saturated network can copy one bit to twice as many neurons at every step. Each derivative along this path is tiny. Flipping the original bit can still reverse the answer at a cost exponentially small in depth, measured in RMS. This shows a limitation of using gradient norms alone to infer internal stability. It gives no sample lower bound by itself.

There is some evidence for the first test. For the depth-64 Gaussian digit classifier above, multiplying matrix norms gives about $1.2\times10^{18}$. A numerical upper estimate on the actual segment gains stays below 76 on every training example. The small-set test has a trivial bound at width 64. We know much less about it at large widths after substantial feature learning.

**Does this say anything about gradient descent?** For tanh it gives a bound on every network within a prescribed displacement of a random start, including those chosen by an optimizer after seeing the training data. The initialization can be the same Gaussian law, even at mean field, or the orthogonal variant of Question 17. At each fixed learner width the guarantee holds with high probability over initialization and data. One pays polynomially for the squared displacement

$$
D=\frac dN\Vert\Delta W_1\Vert_F^2+\sum_{j=2}^H\Vert\Delta W_j\Vert_F^2+N\Vert\Delta v\Vert_2^2
$$

in place of the teacher complexity. There is no rank bound. A polynomial displacement suffices to implement a small Boolean circuit robustly. Gradient descent could still miss those solutions.

The [local prior comparison](works-in-progress/training-stability/#a-local-circuit-prior) also goes in the other direction. Start with a Gaussian network, perturb its parameters by a fresh Gaussian and measure the probability of implementing a particular truth table robustly. After rescaling the negative log probability by a common factor, a small layered circuit gives low cost and low cost implies a small Boolean circuit, possibly of different depth. This is a prior on solutions around initialization. It leaves the optimizer's selection among them open.

**When does the optimizer reach such a fit?** For [deep tanh at mean-field Gaussian initialization](../gd-circuit-growth/deep-gaussian-gd/), suppose the target admits margin one at squared norm $B$ in the first-layer Gaussian tanh kernel. At sufficiently large polynomial width, ordinary all-layer hinge descent makes $O(B)$ online violations, independently of depth. Cycling through $O((B+\log(1/\delta))/\varepsilon)$ examples suffices. The fit has polynomial displacement and retains its training margins under inverse-polynomial disturbances. Both clean gradient checks also hold throughout training at a larger polynomial width. This proof relies on preserving initial features. Small circuits can have very large $B$.

There are also examples of genuine feature learning. With probability $1/k$ replace uniform training inputs by a particular informative pattern drawn from a short list, keeping the same label rule. For [parity](../gd-circuit-growth/tanh-parity-anchors/) and a [large family of hidden signed sums followed by a Boolean rule](../gd-circuit-growth/bent-functions/), gradient descent learns enough from those examples to generalize to uniform test inputs. This uses a different parameterization and step size. It leaves open the same optimization question with entirely uniform training data.

**Why can a training-only check say anything about a fragile test point?** The proof describes a small test that flags an example if *any* approximate path through the hidden states has low final margin. Every bad clean prediction gives such a path. Every flagged training example can in turn be realized by a small perturbation of the actual network. This one-sided comparison lets a finite-class generalization bound control clean errors without assuming stability off the data.

**Can the architecture enforce good depth dependence?** Yes. A [normalized maxout network](works-in-progress/spread-maxout/) takes the maximum of two linear forms per neuron. NAND on signs is exactly the maximum of the two negated inputs. Clipping each row's absolute sum to one prevents amplification in the maximum norm. A second normalization lets many neurons share a small sample of the previous layer. The resulting prior needs, up to logarithms,

$$
\frac{H^5 C + H^4(d+1)/C+\log(1/\delta)}{\varepsilon}
$$

examples at every width $N\ge C$. The raw weights are Gaussian and the effective weights share a scale within each internal layer. This is a different model from a fully connected tanh network with independent Gaussian weights.

**Earlier variants.** There are several in the [robust paper](main-results/robust-polynomial-depth/paper.pdf):

- A fixed trusted region, with a bounded probability of landing outside it. Stability is required throughout that region.
- A controlled-complexity family of exceptional regions, allowing a posterior to choose an exception set while uniform sampling bounds control its coverage. The theorem pays for the size or complexity of that family.
- A region or finite catalog chosen from an independent unlabeled pilot, with coverage assessed on validation data. A frozen single region has no selection-complexity penalty merely because its construction was complicated.
- Stability imposed at a finite iid unlabeled pool, including the labeled inputs. This retains a polynomial, width-independent **labeled** sample bound, but the current unlabeled budget grows like $N/t^2$ times a polynomial, where $N$ is learner width and $t^2=N^{1-\gamma}$ for the prior-scaling exponent $\gamma$ of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings). It is not a width-independent total-data theorem.

**Certifying a region.** The first three of the earlier variants use a certificate on the whole chosen region. In high dimension, extending point certificates to tiny neighborhoods can give negligible coverage. One tested neighborhood-cover construction indeed gave poor coverage; that is a limitation of that construction, not a proof that broad robust regions do not exist.

**Open for the original conditioning rule:** merely requiring each prior-supported network to be unstable on at most a $\rho$ fraction of inputs, with no complexity control on those exceptional sets. The selected posterior may concentrate its exceptional sets around the training sample. An abstract sparse-patch counterexample shows why a generic averaging argument fails; it is not a counterexample for the specific Gaussian neural prior.

**Does random noise suffice?** Its scale matters. Suppose $N$ copies transmit the same signal and a later layer averages them. Independent unit noise in the copies changes the average by only $1/\sqrt N$ in standard deviation. For the globally margin-conditioned Gaussian model at each fixed $\gamma>1$, a [conditional negative result](works-in-progress/stochastic-depth/paper.pdf) shows why ordinary independent dropout or bounded independent noise as a prior restriction cannot restore a uniform polynomial guarantee if nonuniform $\mathsf P/\mathrm{poly}\ne\mathsf{TC}^1$. This leaves the effects of training with dropout open.

The same paper gives a positive result if the noise has a fixed expected mean square **after the next matrix multiply**. Before an internal matrix $W$, add independent Gaussian noise with coordinate standard deviation $\sigma\sqrt N/\Vert W\Vert_F$. Add a final scalar error of standard deviation $\sigma$. At every input and for either label, a clean signed score above $1/2$ should exceed $3/8$ in at least three quarters of noisy runs. A clean score at most $1/4$ should do so in at most one quarter. This suffices for a polynomial-depth bound for $\gamma\ge2$. A family of variants giving more noise to the larger singular directions covers each fixed $\gamma>1$. The mean-field case is open for these random tests. Checking only noisy training margins gives a result for prediction by voting over noisy runs.

<a id="16-is-exponential-depth-dependence-necessary-without-any-robustness-restriction"></a>
<a id="27-is-exponential-depth-dependence-necessary-without-any-robustness-restriction"></a>

## 19. Is exponential depth dependence necessary without any robustness restriction?

**Exponential depth dependence is proved for continuous-output regression and for Boolean targets when the mean-field variance prefactor exceeds one. An exponential lower bound for the original coefficient-one Boolean model remains open.** For that original Boolean prior, a [conditional theorem](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction) rules out a universal joint-polynomial guarantee if $\mathsf{P}/\mathrm{poly}\ne\mathsf{TC}^1$, but gives no exponential rate.

The internal-noise robustness restriction of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence) gives sample bounds polynomial jointly in depth for Boolean-circuit targets. This question concerns the Gaussian prior without that restriction, whose general positive bounds are polynomial at each fixed depth. Here $\gamma$ is the prior-scaling exponent, with $\gamma=1$ mean field; the strong-prior limit fixes width and sends prior variance to zero ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)). Below, $N$ is learner width and $C$ teacher width.

**A continuous-output lower bound.** The [continuous-depth lower bound](works-in-progress/continuous-depth-lower-bound/) gives teachers of constant width, weights bounded by 30, and growing depth on the unit circle. Learning here means predicting their real outputs, as in the continuous-domain regression results of [Question 3](#3-how-important-is-it-that-the-inputs-are-boolean). For a fixed, nonatomic input distribution, this requires exponentially many samples in depth. The lower bound holds in three regimes:

- in the strong-prior limit, at every fixed width above a threshold polynomial in the sample size;
- at every fixed exponent $\gamma>1$, at widths above a threshold polynomial in the sample size and depth;
- at mean-field scaling, in the width-first limit. The mean-field result does not give a quantitative width threshold.

These thresholds are far above teacher width, so the result refutes guarantees asserted at every width $N\ge C$, not behavior near the teacher width. Training and test tolerances are fixed constants, and the failure concerns the actual posterior-confidence criterion, including mixtures.

The main lower bounds and their listed exact-interpolation, iterated-limit and varying smooth-density extensions are Lean verified; the [completed coverage record](lean/review/coverage-completion-2026-11-15.txt) gives the current scope.

**Noisy squared-loss regression has a separate obstruction even for a shallow target.** With the original Gaussian prior, a raw Gaussian likelihood, and the raw posterior mean, a small shallow regression function can require $\exp(\Omega(\sqrt H))$ examples at every mean-field-or-stronger scale and every likelihood temperature. When the hidden variance prefactor stays below its critical value, the lower bound becomes exponential in learner depth $H$. These constructions increase input dimension with depth and use very large finite widths. They are distinct from the noiseless, margin-conditioned statements above. [Question 41](#41-can-nnbayes-compete-with-the-best-small-network-without-a-realizable-target) gives the matching scale expression in the available upper bounds and the dimensional distinction.

**The mechanism.** The teacher separates outputs at exponentially close input pairs. For the strong-prior and above-mean-field ($\gamma>1$) cases, a small random sample can instead be fit exactly by a network whose energy permits only a polynomial-in-sample-size Lipschitz constant, independently of depth. The posterior favors those fits, which must fail on at least one member of every close pair. This also gives a lower bound for minimum-energy exact interpolation and the specified strong-prior-then-zero-tolerance posterior limit. The mean-field proof uses a separate entropy-rate comparison and the same paired inputs. The fixed input distribution is supported on a Cantor subset of the circle; smooth densities depending on depth are also covered. Uniform spherical inputs remain open.

**A Boolean lower bound with the same mean-field width powers.** The [finite-width tanh paper](works-in-progress/supercritical-depth-lower/) uses variances $`t^2/d`$, $`t^2/N`$, and $`t^2/N^2`$ for any fixed $t>1$. These are the original mean-field powers of width, with a different fixed variance prefactor. At hidden depth $`H=\Theta_t(d)`$ and width $`N=\exp(\Theta_t(d))`$, all globally margined Boolean truth tables have prior probabilities within a factor $`1+\exp(-\Omega_t(d))`$ of one another. After any training sample, every unseen input therefore has posterior confidence near one half. Even the constant target, with a width-two bounded-weight implementation, needs $`\exp(\Omega_t(H))`$ examples under the strict $`>2/3`$ criterion and uniform cube inputs. The proof handles the actual finite-width posterior and its rare global-margin conditioning. It is conventionally proved and independently checked by AI agents, not Lean verified.

Fixed-depth polynomial learning still holds for each fixed $t>1$; its depth dependence cannot be jointly polynomial. This result concerns a specified sequence of finite widths and does not establish exact posterior-majority error: a tiny bias above one half could have the correct sign. It also shows that a well-behaved **target implementation** alone does not suffice; the counterexample target is constant.

**How close to the boundary can the lower bound get?** The [quantified nearcritical paper](works-in-progress/nearcritical-depth-lower/) allows the prefactor to approach one. For $`t=1+\epsilon`$ and $`D=d+1+\log(1/\epsilon)`$, it suffices to take

$$
H=\left\lceil K(\epsilon^{-4}+\epsilon^{-2}D)\right\rceil,
\qquad N=\left\lceil e^{AD}\right\rceil,
$$

with absolute constants. Every unseen input again has confidence near one half, even for the constant target. When $`d\gtrsim\epsilon^{-2}`$, the sample lower bound is $`\exp(\Omega(\epsilon^2H))`$. In particular, $`\epsilon=d^{-1/2}`$ gives $`H=\Theta(d^2)`$ and requires $`\exp(\Omega(\sqrt H))`$ examples while the prefactor tends to one. The result still requires $`t>1`$, the stated finite width, and a confidence threshold strictly above one half. The self-contained paper and its finite-width proof have independent AI-agent audits, not Lean verification.

**There is also a positive window above one.** The [positive-window paper](works-in-progress/nearcritical-positive-window/) uses $`t=1+\delta`$ and $`S=1+\log((d+H+2)A_{\mathrm F}(f))`$, where $`A_{\mathrm F}(f)=\sum_T|\widehat f(T)|`$ is Fourier variation. For sufficiently small $\delta\ge0$ and $`H\ge CS`$, it gives sufficient samples $`\exp(O(S+\delta H))`$, times the stated statistical factors, at every finite realizable width. Thus polynomial Fourier variation, including every parity, still gives polynomial learning when $`\delta H=O(\log(d+H))`$. A gap remains between this positive window and the longer-depth lower bound above. A [separate Gaussian feature calculation](works-in-progress/tanh-arithmetic-formulas/gaussian-quadratic-occupation.pdf) suggests the larger timescale $`\delta^2H`$, but it is a restricted representation theorem: global-margin conditioning need not preserve Gaussian row laws. It does not establish the stronger posterior guarantee. These new results are conventionally audited, not Lean verified.

**Why the prefactor matters.** Writing the weights as $W=tU$ changes the hidden activation to $\tanh(tu)$, rather than preserving the coefficient-one tanh learner. For $t>1$, the free covariance recursion has a positive-variance equilibrium and loses its initial input correlations. For $t\le1$, those normalized correlations retain a fixed fraction of their initial magnitude at every depth. Thus the new lower bound does not settle exact tanh with the original $`0<t\le1`$ priors, including $\gamma\ge1$. The original slides' Boolean example remains a capacity obstruction, and the continuous-domain close-pair argument does not transfer to cube inputs. [Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction) explains a circuit-complexity barrier to settling that remaining case.

**An exponential counterexample would require exponentially large learner width.** For the original tanh prior, a [finite-width posterior bound](works-in-progress/finite-width-posterior-bounds/) gives, at fixed accuracy and confidence, a sufficient sample count

$$
O\!\left((Nd+LN^2)L\log(d+C+L+B+N+2)\right),
$$

when a same-depth teacher of width $C$ has weights bounded by $B$ and a global output margin. This holds uniformly over $`0<t\le1`$, including strong-prior limits. If dimension and teacher resources are polynomial in $L$, a lower bound $`\exp(cL)`$ therefore forces $`\log N\ge cL/2-O(\log L)`$. The estimate retains its width dependence; it does not settle the very wide regime. The same note proves that even a constant target needs order $\log d$ samples for a fixed confidence threshold above one half, at every width and depth.

Without a robustness restriction, polynomial dependence on learner depth is nevertheless proved for substantial Boolean target classes: above mean field in [Question 20](#20-without-a-robustness-restriction-which-targets-have-polynomial-learner-depth-bounds-above-mean-field), and at the critical scaling $\gamma=1$ in [Question 21](#21-without-a-robustness-restriction-what-depth-dependence-does-the-critical-gamma1-prior-have).

**For digital circuit teachers, the finite-width bound can be linear in width.** The same [finite-width paper](works-in-progress/finite-width-posterior-bounds/) gives a sharper estimate when the target has a layered bounded-fan-in Boolean circuit with $H$ stages and width $C$, including constant wires. If $`N\ge1600C[d\log2+\log(8CH)]`$, a sufficient sample size is

$$
n\ge\frac6\varepsilon\left[\frac{2002N(d+CH)}{t^2}
                  +\log\frac6{\varepsilon\delta}\right].
$$

Replicate each gate into a group of neurons and shift their Gaussian means to implement the gate. Their average tracks the Boolean value despite the unchanged Gaussian fluctuations. The comparison distribution has a controlled relative entropy, giving a lower bound on the target's actual prior probability. At mean-field scaling $t=1$, this is linear in learner width and polynomial in depth. At $`t=N^{(1-\gamma)/2}`$, the leading width factor is $`N^\gamma`$. It is useful at moderate widths, but is not independent of width, does not remain bounded in the strong-prior limit, and does not cover an arbitrary tanh teacher merely by replacing its hidden states by signs.

<a id="28-without-a-robustness-restriction-which-targets-have-polynomial-learner-depth-bounds-above-mean-field"></a>

## 20. Without a robustness restriction, which targets have polynomial learner-depth bounds above mean field?

**Proved for substantial target classes, at every exponent $`\gamma\ge1+\zeta`$ with a fixed gap $\zeta>0$ above mean field.** Without the internal-noise robustness restriction of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence), the general positive bounds for the Gaussian prior are polynomial only at each fixed depth ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)); here $\gamma$ is the prior-scaling exponent, with $\gamma=1$ the mean-field scaling. The [unrestricted-depth paper](works-in-progress/unrestricted-depth/paper.pdf) shows that polynomial dependence on learner depth nevertheless holds for bounded-weight shallow tanh targets, Boolean halfspaces, fixed-depth threshold circuits, functions of polynomially bounded Fourier $`\ell_1`$ norm, and teachers with few hidden states. General Boolean circuits get an improved bound that is not jointly polynomial. The paper is a supporting research draft with independent AI-agent audits, not Lean verified ([Question 40](#40-how-much-of-this-is-formally-verified)). [Question 21](#21-without-a-robustness-restriction-what-depth-dependence-does-the-critical-gamma1-prior-have) gives the corresponding results at $\gamma=1$, and [Question 19](#19-is-exponential-depth-dependence-necessary-without-any-robustness-restriction) shows that exponential depth dependence is necessary for continuous-output regression.

**Shallow targets, halfspaces, and small Fourier norm.** At exponents $\gamma\ge1+\zeta$, for every fixed gap $\zeta>0$, the [unrestricted-depth paper](works-in-progress/unrestricted-depth/paper.pdf) gives polynomial dependence on learner depth for all bounded-weight shallow tanh targets and for all Boolean halfspaces. This holds at every actual width above the original $`C_L(f)`$, the least width of a network of depth $L$ realizing the target $f$ with the prescribed margin and weights bounded by that width ([Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here)). The halfspace result does not depend on the target's original coefficient precision or geometric margin. Other covered classes include fixed-depth threshold circuits and functions with polynomially bounded Fourier $`\ell_1`$ norm, including parity.

**Deep computation after few hidden states.** A further positive case allows arbitrarily deep computation after a small set of hidden states. Suppose a bounded-weight teacher of depth $D$ takes only $K$ distinct hidden-state values after a fixed number of initial layers. The sample bound is polynomial in $K$, teacher resources, and learner depth, at every $L\ge D$ and every actual width $`N\ge C_L(f)`$, for each fixed exponent above one. No robustness condition is added to the prior. Examples include a fixed-width first layer with polynomially bounded integer weights, or a first layer driven by a fixed number of groupwise bit counts. The proof replaces the remaining computation by a lookup circuit; it does not require the hidden states to be well separated. The initial number of layers must be fixed, and $K$ can be exponential for an arbitrary teacher.

**General Boolean circuits.** For a general fan-in-two Boolean circuit on $d$ input bits, of size $s$ and logical depth $h$, put $S=\max\lbrace 16,2+d+s\rbrace $. With accuracy $\varepsilon$ and failure probability $\delta$, a proved sample bound is

$$
S^{O_\zeta(1+h/\log\log S)}\,
\mathrm{poly}(L,\varepsilon^{-1},\log(1/\delta)),
$$

at learner depths $L\ge\max\lbrace 2,h\rbrace $. This improves the direct exponential dependence on $h\log S$, but is not a joint polynomial. Formula balancing gives a quasipolynomial alternative for formulas, with the corresponding learner-depth qualification. [Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction) discusses the dependence on the teacher's depth.

**A barrier, and a reason for caution.** The same paper identifies a function-level representation barrier in terms of the product norm, the product of the weight matrices' Frobenius norms ([Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction)): low sample complexity forces suitable approximate low-product-norm representatives in a specified large-width regime. This condition supplies no unconditional explicit hard family. An explicit superpolynomial-sample counterexample within $\mathsf{NC}^1$ (polynomial-size fan-in-two circuits of logarithmic depth), in the regime covered by these positive results, would separate $\mathsf{NC}^1$ from $\mathsf{TC}^0$ (polynomial-size constant-depth threshold circuits). For unrestricted bounded-weight teachers, a universal joint-polynomial guarantee is now conditionally ruled out under the broader separation $\mathsf{P}/\mathrm{poly}\ne\mathsf{TC}^1$ ([Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction)). Neither implication proves its circuit-class separation.

<a id="17-what-does-the-critical-depth-result-imply-about-learning"></a>
<a id="29-without-a-robustness-restriction-what-depth-dependence-does-the-critical-gamma1-prior-have"></a>

## 21. Without a robustness restriction, what depth dependence does the critical ($\gamma=1$) prior have?

**The original critical prior has polynomial learner-depth bounds for substantial target classes, at every width capable of representing the target.** The critical prior is the mean-field scaling $\gamma=1$ of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings), for a fully connected tanh network of depth $L$ and width $N$ with real output $`z_w(x)`$ on Boolean inputs $x\in\lbrace -1,1\rbrace ^d$ ([Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here)). The [critical-depth paper](works-in-progress/critical-depth/paper.pdf) uses the original global output-margin condition and exact noiseless training fit. It adds no internal robustness restriction of the kind in [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence). These results remain independently reviewed research drafts, outside the collection's five main results; they are not Lean verified.

**What “every realizable width” means.** It means every width at which the specified depth admits a tanh network implementing the target's signs. Rescaling the readout gives strict margin $1/2$, so the target event has positive Gaussian probability. There is no additional lower bound on learner width. The input distribution on the Boolean cube is arbitrary. The conclusions concern the full posterior, including mixtures: with training probability at least $1-\delta$, the correct-label probability exceeds $2/3$ except on test mass at most $\varepsilon$.

**Every parity has polynomial sample complexity at sufficiently large logarithmic learner depth.** More generally, let $`A_F(f)=\sum_S|\widehat f(S)|`$, the Fourier variation, where $\widehat f(S)$ are the Fourier coefficients of $f$, and put $`R_F=(d+L+2)A_F(f)`$. At every realizable width, a sufficient sample size is

$$
n\ge\frac C\varepsilon\left[R_F^c(1+\log(1/\varepsilon))^c+\log(1/\delta)\right]
\qquad\text{if }L\ge C_0\log R_F.
$$

The constants $C$, $c$ and $`C_0`$ are universal; in this answer $C$ denotes a constant, and teacher width is written $`C_T`$. All signed parities have $`A_F=1`$, regardless of degree, so this includes full parity. Reaching a *bounded absolute prior rate* requires depth of order $(\log d)^2$; that is a different criterion, and the learning theorem does not require it.

**Tanh teachers and threshold circuits.** For a tanh teacher of depth $D$, width $`C_T`$, parameter magnitudes at most $B$, and global signed output margin at least $1/2$, put $`R=d+C_T+B+D+L+2`$. When $`L\ge C_0(D+1)\log R`$, the sufficient sample size at every realizable width is

$$
n\ge\frac C\varepsilon\left[R^{c(D+1)}(1+\log(1/\varepsilon))^c+\log(1/\delta)\right].
$$

This is polynomial in learner depth for every fixed teacher depth; [Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction) asks whether the dependence on teacher depth can be removed. For Boolean threshold circuits, the original coefficients may be arbitrary real numbers: a teacher of depth $h$ and width $`C_T`$ gives the analogous $R^{O(h)}$ bound with $`R=d+C_T+h+L+2`$, independent of coefficient magnitudes or precision. In particular, Boolean halfspaces have a polynomial bound at every width $N\ge1$ under the logarithmic depth condition.

**Long sequential computations and other classes.** Some long sequential computations also have polynomial bounds. These include two-state branching programs, programs over fixed solvable finite groups, and permutation branching programs of width at most four. A teacher with a fixed-rank first-layer bottleneck has a polynomial bound in its product norm even when its remaining depth is arbitrary. General formulas have a quasipolynomial bound in dimension and formula size. The paper states the precise resource and minimum-depth conditions for each class. **For arbitrary teacher width and depth, the conditional obstruction of [Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction) rules out a universal joint-polynomial guarantee under $\mathsf{P}/\mathrm{poly}\ne\mathsf{TC}^1$.** No unconditional quantitative lower bound resolving that general case is claimed.

**The general theorem: a bound through the raw prior cost.** The general finite-width theorem uses the target's actual raw prior cost

$$
a_N(f)=-\frac1N\log\Pr\lbrace f(x)z_w(x)>1/2\text{ for every }x\rbrace .
$$

There is a universal baseline $`V_{\ast}\in(1,2)`$. At every realizable width, the sample bound is a universal polynomial in $`d,L,a_N(f),1/\varepsilon`$ and $\log(1/\delta)$, multiplied by

$$
\exp\bigl(C\sqrt{L[a_N(f)-V_{\ast}]_+}\bigr).
$$

Here $`[u]_+=\max\lbrace u,0\rbrace `$ is the positive part.

**How the proof works.** The proof has two parts. Forward conditional entropy extracts approximate covariance paths from finite-width events. Preserving a small set of input-anchor covariances then produces finite tanh representations, whose VC dimension controls competing functions. Separately, a finite-width construction tracks a planted target signal and residual variance to lower-bound the target's actual prior probability. That construction needs a quantified width threshold; ordinary VC bounds handle every smaller realizable width. The resulting learning theorem has no such threshold.

**What the result does not say.** It does not make the function prior uniform or approximate circuit description length exactly. The prior's limiting rate $`J_L(f)=\lim_N a_N(f)`$ still controls exponential preferences at large width, and small positive rate differences are multiplied by $N$. The explicit finite-width construction need not be optimal for a target. Nor does the theorem bound the compressed network's weight norms or give an efficient posterior-sampling algorithm.

<a id="18-can-the-exponential-dependence-on-the-teachers-depth-be-removed-unconditionally"></a>
<a id="30-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction"></a>

## 22. Can the exponential dependence on the *teacher's* depth be removed without a robustness restriction?

**For substantial Boolean target classes, yes. For arbitrary bounded-weight teachers under the original prior, a universal joint-polynomial guarantee is impossible if $\mathsf{P}/\mathrm{poly}\ne\mathsf{TC}^1$.** This conditional result gives no exponential depth rate. Continuous-output regression does have an unconditional exponential-depth lower bound ([Question 19](#19-is-exponential-depth-dependence-necessary-without-any-robustness-restriction)); an unconditional exponential bound for the original Boolean model remains open. Teacher depth, learner depth, and the norm of a teacher representation are different resources.

**The conditional theorem's model and quantifiers.** The [conditional impossibility paper](works-in-progress/conditional-nonpolynomial-learning/paper.pdf) considers a tanh teacher of depth $L$ whose hidden width and every weight magnitude are at most $C$, with signed output greater than $1/2$ on the Boolean cube. The learner has the same depth and any width $N\ge C$. For each prescribed schedule $t=t(d,L,N)\in(0,1]$, its independent Gaussian variances are $t^2/d$, $t^2/N$, and $t^2/N^2$. The schedule is fixed before the input distribution and sample; it includes every fixed $\gamma\ge1$ through $t=N^{(1-\gamma)/2}$. The posterior retains global absolute output margin greater than $1/2$ and exact fit of noiseless labels. “Unrestricted” means that no extra internal-stability condition is imposed on its support.

The assumption $\mathsf{P}/\mathrm{poly}\ne\mathsf{TC}^1$ says that some polynomial-size Boolean computations have no polynomial-size, logarithmic-depth threshold circuit; both classes are nonuniform. Under this assumption, no polynomial in $d,C,L$, independent of learner width, guarantees learning for every common iid training/test distribution. Failure already occurs at fixed tolerances: for every proposed polynomial budget, there is an eligible finite-width instance and a sample count at least that budget for which the confidence-error mass exceeds $1/16$ with probability greater than $1/2$. A test point counts as a confidence error when its correct label has posterior probability at most $2/3$. The input law may depend on the proposed budget; uniform-input hardness is not asserted.

This is a statistical obstruction even with unlimited inference computation. Retaining the target class, architecture, likelihood, prediction criterion, and width and distribution quantifiers while obtaining the polynomial guarantee requires changing the prior. A robustness restriction is one possible change. Restricting the targets or input laws, limiting learner width, or changing the learning criterion are other ways to change the premises.

**Why the theorem holds, and what is formalized.** At sufficiently large finite width and sufficient depth, most posterior mass lies on functions with small, logarithmic-depth threshold circuits. This class is common to all samples in the stated range. A finite boosting argument turns successful prediction under every input law into an exact threshold circuit for the target. It handles posterior mixtures and does not assume that one circuit carries most mass.

The central theorem and its finite-counterexample formulation have [closed Lean proofs](works-in-progress/conditional-nonpolynomial-learning/lean/ClosedConditionalImpossibility.lean), including the required actual-posterior bound and finite circuit compiler. The circuit-class separation is the only conjectural hypothesis. The [verification scope](works-in-progress/conditional-nonpolynomial-learning/verification/) covers the analytic bound at exceptional posterior mass $1/6$ needed by the reduction. It excludes a separately defined exact zero-temperature posterior and the paper's stronger, conventionally proved fixed-hard-family corollary. That corollary chooses one small-circuit target family before the polynomial budget; at infinitely many dimensions, one hard law defeats every sample within the budget and every width and positive scale in its stated ranges. No particular superpolynomial growth rate follows.

**Shallow representations and product norms still give positive results.** The unrestricted results in [Questions 20](#20-without-a-robustness-restriction-which-targets-have-polynomial-learner-depth-bounds-above-mean-field) and [21](#21-without-a-robustness-restriction-what-depth-dependence-does-the-critical-gamma1-prior-have) can remove dependence on a chosen teacher's depth when its function has another controlled shallow representation. More generally, let $P$ be the product of the weight matrices' Frobenius norms in a globally unit-margin representation. The [parallel-complexity paper](works-in-progress/boolean-depth-barriers/) gives a threshold circuit of size polynomial in $d+P$ and depth $O(\log(P+2))$, independently of the original neural width and depth. The corresponding learning results have their own minimum learner-depth requirements.

The difficulty is that $P$ can grow exponentially with the depth of a bounded-weight teacher. Replacing teacher depth by $P$ therefore does not give a polynomial bound in arbitrary teacher resources. Nor does it prove that every analog teacher has a robust realization at the same depth and width: digital simulation can add both resources. The stronger assumption $\mathsf{P}/\mathrm{poly}=\mathsf{TC}^0$, with constant threshold depth, suffices for a joint-polynomial learning bound. This sufficient collapse and the necessary $\mathsf{TC}^1$ collapse are different statements; neither equality is established here.

**Above mean field, an arithmetic-circuit converse is stronger.** The [arithmetic-formula paper](works-in-progress/tanh-arithmetic-formulas/) puts polynomial-product tanh functions in nonuniform $\mathsf{PNC}^1$: signs of polynomial-size, logarithmic-depth integer arithmetic circuits. This class is contained in $\mathsf{L}/\mathrm{poly}$, logarithmic-space computation with polynomial advice. Combined with the original posterior energy bound, a universal joint-polynomial sample guarantee in the strong-prior limit or at any fixed $\gamma>1$ would imply $\mathsf{P}/\mathrm{poly}=\mathsf{PNC}^1=\mathsf{L}/\mathrm{poly}$. The argument handles posterior mixtures and any fixed confidence-error tolerance below one half. It does not establish Boolean $\mathsf{NC}^1$ membership, and the strengthened posterior conclusion has not been proved at $\gamma=1$. This paper has conventional mathematical reviews, not a Lean formalization.

Its representation theorem also covers bounded activations satisfying a Fourier condition and a quantitative linear approximation near zero, including normalized erf, arctan and softsign. That extension does not automatically transfer the tanh posterior theorem to their priors.

**Restricted variational laws give representation results, not a general critical-posterior converse.** The [Gaussian-control companion](works-in-progress/tanh-arithmetic-formulas/gaussian-controls.pdf) allows arbitrary Gaussian means and covariances, including input-dependent activation variances. It gives an arithmetic-formula bound but also proves that the minimum scalar cost under this restriction, $V_*^G$, strictly exceeds the unrestricted cost $V_*$. At action $V_*+o(1)$, the Gaussian class is eventually empty as depth grows; the useful theorem instead uses $V_*^G$. Gaussian prior weights do not imply Gaussian row laws after conditioning.

The [non-Gaussian companion](works-in-progress/tanh-arithmetic-formulas/non-gaussian-controls.pdf) permits finite-entropy changes on fixed-dimensional subspaces, certain quadratic density changes, and normalized differences of nearby features. It also allows arbitrary first- and last-layer row laws with an explicit overhead. These are conventionally reviewed representation theorems. They do not control arbitrary internal conditional laws favored by the critical posterior.

**An exponential lower bound would itself settle a major circuit question.** For the original priors, a sample lower bound $\exp(cL^\alpha)$ with fixed $0<\alpha\le1$, and dimension and bounded-weight teacher resources polynomial in common depth $L$, would separate $\mathsf{P}/\mathrm{poly}$ from nonuniform $\mathsf{NC}$, the union of polynomial-size Boolean circuits of polylogarithmic depth. Existing positive bounds are quasipolynomial on each fixed polylogarithmic-depth circuit class. Thus the conditional exclusion of a universal polynomial does not settle the growth rate between polynomial and exponential.

This implication even permits exponentially large teacher coefficients: it suffices that dimension, teacher width, and $\log(2+B)$ are polynomial in $L$, where $B$ bounds coefficient magnitudes. A globally margined tanh teacher then has a Boolean simulation with polynomially many coefficient bits. More quantitatively, an $\exp(cL^\alpha)$ sample lower bound would force every polynomial-width threshold representation of the target to have depth $\Omega(L^\alpha/\log L)$. The implication also applies to a proposed ordinary-majority lower bound, because the existing confidence upper bounds control majority error. These are consequences of a hypothetical sample lower bound, not established circuit lower bounds.

**Circuit structure supplies further positive cases.** The [structural-circuit paper](works-in-progress/structural-boolean-depth/) gives width-independent bounds for the original prior, uniformly over $0<t\le1$. For a Boolean circuit graph with $v$ vertices and treewidth $k$, the sample exponent is $O(k\log v+\log^2(v+d+L))$. For planar graphs, or any fixed excluded-minor class, it improves to $O(\sqrt v+\log^2(v+d+L))$. Both require learner depth at least a constant times the displayed exponent. A planar representation with $v=o(L^2)$ and polynomial other resources therefore gives subexponential dependence on $L$. An early narrow layer gives another positive case. These are properties of a target representation; the prior remains unrestricted.

The same paper gives polynomial learning for formulas of fixed **Strahler rank**, defined in its unary/binary gate basis by increasing the recursive rank when two equally ranked subformulas meet. This measures balanced nesting rather than chain length. With $s$ gates, rank $r$, and $R=d+s+L+3$, sufficient samples are $R^{O((r+1)^2)}$ when $L\ge C(r+1)$, or the sharper $R^{O(r+1)}$ when $L\ge C(r+1)\log R$, for a universal constant $C$. Rank at most one permits every $L\ge2$, since Fourier variation is at most $s+2$. An [independently audited refinement](works-in-progress/structural-boolean-depth/research-notes/strahler-exact-stage-posterior-refinement.md) improves the first depth requirement to $L\ge\max(2,r+1)$; the PDF retains the weaker condition. These statements cover every actual realizable width and every canonical positive scale. General balanced formulas can have rank of order $\log s$, so this does not give polynomial samples for all formulas.

**Constant teacher width does not remove the general obstruction.** The [parallel-complexity paper](works-in-progress/boolean-depth-barriers/) implements every polynomial-size Boolean circuit with a width-24 tanh network, coefficients bounded by one, and polynomial depth. This is an expressivity result, not a learning lower bound at width 24; the learning obstruction uses much larger learner widths. That paper's own [Lean package](works-in-progress/boolean-depth-barriers/lean/) verifies specified analytic components. The separate [conditional-impossibility package](works-in-progress/conditional-nonpolynomial-learning/verification/) now closes the posterior bound and compiler required for its central theorem; other stronger statements retain their stated conventional-proof status.

The prefactor-above-one lower bound in [Question 19](#19-is-exponential-depth-dependence-necessary-without-any-robustness-restriction) concerns learner depth and already has a constant target. It is a different phenomenon from a hard-teacher-depth example for the original coefficient-one prior.

<a id="19-what-are-the-actual-polynomials-are-practical-sample-bounds-close"></a>
<a id="31-what-are-the-explicit-sample-complexity-polynomials-and-are-practical-sample-bounds-close"></a>

## 23. What are the explicit sample-complexity polynomials, and are practical sample bounds close?

**A strong digital-population restriction gives a literal quadratic-width, linear-depth bound. Conditions allowing analog hidden states give nearly that rate; the original internal-noise restriction still has larger powers.** These remain theoretical guarantees, with unoptimized constants.

**Width and depth conventions.** Except in the shallow row, $C$ is the width of a layered, bounded-fan-in Boolean teacher, counting constant wires and compilation overhead. The learner has $L-1$ hidden layers. A teacher with $h\le L-1$ gate stages fits by padding with COPY gates; matching the learner to the teacher gives $L=h+1$. A deeper learner requires using its actual $L$. Width independence refers to learner **width** $N$. The new papers explicitly use $C\ge2$, including a reserved constant wire at every stage.

**Joint width–depth bounds.** Hold input dimension $d$, calibration $c>0$, accuracy $\varepsilon$, and confidence parameter $\delta$ fixed. Here $\widetilde O$ suppresses logarithms in $C,L$, not unspecified powers. Every entry is a sufficient upper bound.

| Prior restriction and activation | Joint dependence on $C,L$ | Scope |
|---|---|---|
| [Original internal-noise restriction, tanh](works-in-progress/entropy-metric-compression/paper.pdf) | $\widetilde O(C^4L^9)$ | Every $N\ge C$, every $0<t\le1$, hence every $\gamma\ge1$. No merging condition. |
| [Same original restriction, intermediate scales](works-in-progress/entropy-metric-compression/paper.pdf) | $\widetilde O(C^4L^8)$ | Every $N\ge C$ and $0<t^2\le N^{-3/4}$, hence every $\gamma\ge7/4$. |
| [Same original restriction, sufficiently small scales](works-in-progress/entropy-metric-compression/paper.pdf) | $\widetilde O\!\left(\min\{C^4L^7,C^{9/2}L^6\}\right)$ | Every $N\ge C$ at a positive ceiling $t^2\le u_c$ independent of $N$. Also every $t^2\le N^{-1}$, hence $\gamma\ge2$. The depth-six option increases the width power. |
| [Tanh neuron averaging or merging alone](works-in-progress/improved-polynomials/neuron-averaging/paper.pdf) | $\widetilde O(C^2L^4)$; alternatively literal $O(C^2L^9)$ | Every $N\ge C$, every $\gamma\ge1$. May be intersected with the original internal-noise restriction. |
| [Tanh populations that remain robust after averaging](works-in-progress/linear-depth-populations/paper.pdf) | $\widetilde O(C^2L)$; a stronger per-layer version gives $O(C^2L\log^5(2+C))$ | Every $N\ge C$, every $\gamma\ge1$. Requires the stated robustness and population-count calibration. |
| [Stable digital tanh populations](works-in-progress/linear-depth-populations/paper.pdf) | **Literal $O(C^2L)$**, with no hidden width/depth logarithms | Every $N\ge C$, every $\gamma\ge1$. Saturated hidden states, relative gate margins, stronger count calibration, and global output margin. |
| [ReLU/GELU population merging](works-in-progress/relu-gelu-polynomial-depth/paper.pdf) | $\widetilde O(C^2L^6)$; alternatively literal $O(C^2L^9)$ | Every $\gamma\ge1$; $N\ge C$ for ReLU, $N\ge2C$ for GELU. The new tanh improvements do not automatically transfer. |
| [One hidden tanh layer](works-in-progress/improved-polynomials/shallow/paper.pdf), $L=2$ | Literal $O(C^2)$ with hidden coefficients at most $C$ and bounded readout coefficients; $O(C^4)$ if all coefficients may be as large as $C$ | Every $N\ge C$, every $\gamma\ge1$. Raw, globally margin-conditioned, and shallow robust priors; positive training margins required. |

**A cold scale common to every learner width.** For fixed $d,c,\varepsilon$, the original restriction admits a constant $a>0$ such that the last original-support bound applies whenever

$$
t^2\le u_c=\frac{a}{CL^3[1+\log^2(2+C)]},
$$

simultaneously for every $N\ge C$. The paper gives a fully specified ceiling through its spectral-excess energy budget. It separates the weights into a part with small operator norm and a remainder whose energy is controlled by Gaussian concentration. The first part's effect is absorbed by the original internal-noise allowance; its potentially large Frobenius norm is not charged to the compressed network.

**The literal bound, including dimension and accuracy.** The digital-population theorem gives, for an absolute constant $A$,

$$
n\ge\frac A\varepsilon\left[(1+c^2)^2(dC+LC^2)+\log^2(6/\varepsilon)+\log(1/\delta)\right].
$$

With training-sample probability at least $1-\delta$, correct-label posterior probability is strictly greater than $2/3$ outside test mass $\varepsilon$. The condition is defined without knowing the teacher, and every eligible Boolean circuit has a positive-prior-mass implementation. It is nevertheless a strong, deliberately calibrated structural restriction, not a quadratic theorem for the original robust prior or a claim about typical trained networks. [Question 25](#25-what-does-the-neuron-merging-restriction-assume-and-what-bounds-does-it-give) states it.

**Logarithmic factors in the other bounds.** Put

$$
F_0=1+\log^2(2+C),\qquad F=F_0+\log(2+L),\qquad G=\log(2+CL).
$$

The respective sufficient orders are

$$
\begin{aligned}
& O(C^4L^9F_0^4G^2) &&\text{original restriction, all scales},\\
& O(C^4L^8F_0^4\log^2(2+L)G) &&\text{original restriction, }\gamma\ge7/4,\\
& O(C^4L^7F_0^4\log^2(2+L)G) &&\text{stronger scales, quartic-width code},\\
& O(C^{9/2}L^6F_0^{9/2}\log(2+L)G) &&\text{stronger scales, lower-depth code},\\
& O(C^2L^4F^2G) &&\text{tanh averaging alone},\\
& O(C^2LF^2G) &&\text{robustness after averaging}.
\end{aligned}
$$

At fixed teacher width, the all-scale bound is $O(L^9\log^2(2+L))$; at fixed depth it is $O(C^4\log^{10}(2+C))$. The displayed intermediate-scale bound has orders $O(L^8\log^3(2+L))$ and $O(C^4\log^9(2+C))$, respectively. The stronger-scale alternatives have fixed-width orders $O(L^7\log^3(2+L))$ and $O(L^6\log^2(2+L))$, and fixed-depth orders $O(C^4\log^9(2+C))$ and $O(C^{9/2}\log^{10}(2+C))$, respectively. The second is a width–depth tradeoff, not a depth-six theorem with quartic width. For ReLU/GELU merging, the nested bound is $O(C^2L^6\Psi^2G)$ with $\Psi=\log(2+C+\log(2+L))$. The literal $C^2L^9$ alternatives absorb width logarithms into larger depth powers by pruning irrelevant Boolean teacher wires.

For each fixed $\gamma>1$, a more detailed interpolation is

$$
\widetilde O\!\left(\min\left\{
C^4L^9,\quad C^4L^7+C^{2+1/(\gamma-1)}L^{4+3/(\gamma-1)}
\right\}\right).
$$

For example, at $\gamma=7/4$ its second branch is $\widetilde O(C^4L^7+C^{10/3}L^8)$; the table uses the simpler quartic-width upper bound. The proof combines the common cold-scale ceiling with a direct prior-mass bound for the remaining widths. The paper retains the logarithms and confidence terms in this interpolation as well.

**Why the depth factors improve.** For the unchanged original restriction, rounding each virtual layer during compression makes the rounding errors disturbances of the original robust network. They need not be propagated through later layer norms. The [entropy-metric construction](works-in-progress/entropy-metric-compression/paper.pdf) controls active-feature error with a matrix derived from conditional Gaussian relative entropy. It uses an independent correction sample and a separate estimate of the mean squared activation. The many uniformly sampled rows are then assigned their Gaussian reference probabilities instead of being charged by a worst-case parameter count. Their relative-entropy cost contracts by the sampled fraction of the original layer. Combining this weighted code with a direct posterior bound and the colder-scale uniform code gives $\widetilde O(C^4L^9)$ throughout $\gamma\ge1$. The comparison functions are finite arithmetic decoders; the actual tanh learner, Gaussian prior, and robustness support are unchanged. At stronger scales, multilevel sampling of pairs of consecutive layers lowers the depth power from seven to six while increasing the width power from four to $9/2$. Reducing the stronger-scale depth exponent below seven while retaining quartic width remains open. For stable populations, robust rounding gives a code near the compressed parameter count. The digital condition goes further: constant-precision nets of normalized gate rows encode the exact sign function, removing the remaining width and depth logarithms.

**Scope and verification.** The stable-population, sequential-quantization, and entropy-metric papers have conventional proofs and independent AI-agent mathematical reviews; they are **not Lean formalized**. The earlier all-scales fixed-depth sixth-power rate and degree-46 envelope, shallow budgets, and ReLU/GELU main budgets retain their existing Lean coverage. That coverage does not certify the new $C^4L^9$, $C^4L^8$, or $C^{9/2}L^6$ rates, the earlier $C^4L^7$ rate, the new population conditions, or the literal $C^2L$ theorem. The [Gaussian-weighted coding and spectral review](verification/weighted-depth-2026-10-29.md), [preceding entropy-metric and multilevel review](verification/entropy-metric-depth-2026-10-29.md), [factor-coding review](verification/factored-depth-2026-10-29.md), [preceding depth-improvement review](verification/depth-improvements-2026-10-29.md), [earlier polynomial derivation](verification/faq-refresh-2026-10-29.md), and [formal coverage table](lean/review/BatchTwo-coverage.md) distinguish these results.

When $d,c,\varepsilon,\delta$ vary, use the full budgets rather than multiplying a fixed-parameter rate by $1/\varepsilon$. In particular, the all-scales original-support proof has inverse-accuracy costs inside compression. [Question 24](#24-what-do-the-shallow-lean-checked-and-unrestricted-deep-bounds-look-like) gives the joint envelopes and shallow dimensional factors.

Quadratic width is a useful dense-parameter benchmark, not a universal lower bound: a bounded-fan-in Boolean circuit can have a description of order $LC\log(C+d)$. Quadratic width under the unchanged original internal-noise restriction, smaller depth powers there, and near-description-length guarantees for these Gaussian learners remain open.

<a id="other-polynomial-estimates-and-verification"></a>
<a id="32-what-do-the-shallow-lean-checked-and-unrestricted-deep-bounds-look-like"></a>

## 24. What do the shallow, Lean-checked, and unrestricted deep bounds look like?

**These are sufficient sample sizes from particular proof constructions, not claimed to be tight.** They complement the improved polynomials of [Question 23](#23-what-are-the-explicit-sample-complexity-polynomials-and-are-practical-sample-bounds-close). In brief: the one-hidden-layer bound is affine in a weighted squared teacher norm; under the original robustness restriction, Lean proofs cover both the original degree-10974 budget and the improved degree-46 envelope; and the deep bounds without a robustness restriction retain poor depth dependence. Whether quadratic width dependence is the right target is discussed at the end of [Question 23](#23-what-are-the-explicit-sample-complexity-polynomials-and-are-practical-sample-bounds-close). Throughout, $C$ is teacher width, $d$ input dimension, $L$ network depth (with Boolean teachers padded as in Question 23), $\varepsilon$ accuracy, and $\delta$ failure probability. The one-hidden-layer case has $L=2$.

**The shallow bound is affine in a weighted squared norm, with a dimension overhead.** The [one-hidden-layer paper](works-in-progress/improved-polynomials/shallow/paper.pdf) compares with a tanh teacher of width $C$ with hidden matrix $W$ and readout $a$. Write

$$
\kappa_C=\frac dC\lVert W\rVert_F^2+C\lVert a\rVert_2^2.
$$

For the raw Gaussian prior, or the prior conditioned on a global output margin at every input ([Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here)), a sufficient sample bound is

$$
n=\widetilde O\!\left(\frac{d(\kappa_C+d)+\log(1/\delta)}{\varepsilon}\right).
$$

The additional $d^2$ term comes from the target-neighborhood probability estimate; the teacher norm need not dominate $d$. The shallow robust prior is also covered, with calibration dependence.

If hidden coefficients have absolute value at most $W_0$ and readout coefficients at most $V$, then

$$
\kappa_C\le d(d+1)W_0^2+C^2V^2.
$$

For $W_0\le C$ and fixed $V$, the norm-based estimate is $\widetilde O((d^3C^2+\log(1/\delta))/\varepsilon)$. If all coefficients may be as large as $C$, it becomes $\widetilde O((d^3C^2+dC^4+\log(1/\delta))/\varepsilon)$. A separate finite-cube estimate gives literal quadratic or quartic width dependence at fixed other resources, with a worse dimension factor: $d^4C^2$ or $d^4C^2+d^2C^4$ at fixed accuracy and confidence. The paper does not prove that a quartic term is necessary. Its argument controls the readout norm and represents tanh units as mixtures of halfspaces, avoiding the deep-network compressor.

**What is formally checked?** The robust main theorem of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence) restricts the prior by internal-noise stability, with calibration constant $c$. Its original Lean proof has the deliberately loose sufficient budget

$$
A\left[2+d+C+(L-2)+c+c^{-1}+\varepsilon^{-1}+\log(1/\delta)\right]^{10974}.
$$

The original manuscript's transport construction has a conservative degree-510 estimate. The earlier [all-scales paper](works-in-progress/improved-polynomials/original-support-all-scales/paper.pdf) has a separate Lean proof of the much smaller envelope

$$
n\ge A\left[2+d+L+C+c+c^{-1}+\varepsilon^{-1}+\log(1/\delta)\right]^{46}.
$$

This degree-46 bound is still deliberately loose; the conventional $\widetilde O(C^4L^9)$ bound in the [entropy-metric paper](works-in-progress/entropy-metric-compression/paper.pdf) is more informative about joint width and depth. Its intermediate- and stronger-scale refinements are listed in [Question 23](#23-what-are-the-explicit-sample-complexity-polynomials-and-are-practical-sample-bounds-close). The all-scales paper's degree-46 envelope, fixed-depth $C^6\log^{13}(2+C)$ rate, and **literal numerical sample allocation**, including the leading $16/\varepsilon$, now have Lean proofs. The [literal-budget correspondence](lean/review/manuscript-literal-target-correspondence-2026-11-15.txt) identifies the exact formulas and endpoints. The three explicit shallow budgets and their recorded resource consequences, and the ReLU/GELU merging bounds, are also covered. These are sufficient bounds from particular proof constructions, not necessary exponents. Later entropy-metric, multilevel, quartic and tanh neuron-averaging improvements retain conventional-proof status. In particular, the [bounded-density and factor-coding improvement](works-in-progress/sequential-robust-quantization/) gives the conventional envelope $n=O(S^{32}\log S)$, hence $O(S^{33})$, with $S=2+d+L+C+c+c^{-1}+\varepsilon^{-1}+\log(1/\delta)$. These later results do not inherit the earlier paper's formalization.

**The unrestricted deep bounds retain poor depth dependence.** For comparison, consider the prior without a robustness restriction. In the strong-prior limit, the prior variance tends to zero at fixed width ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)), and the teacher width is the bounded-weight complexity $`C=C_L(f)`$ of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here). The original [strong-prior proof](main-results/strong-prior-generalization/paper.pdf), outlined in [Question 2](#2-can-we-bound-the-prior-probability-of-a-function), bounds target energy by

$$
B_L(d,C)=d(d+1)C^2+LC^4
$$

and, at energy level $K$, uses compression width

$$
\rho=\frac{2^{-L}K^{-(L-1)/2}}{12(L-1)},
\qquad
m_L(d,K)=\max\!\left\lbrace \lceil9K\rceil,
\left\lceil256\rho^{-4}[d+\log(L/\rho)]\right\rceil\right\rbrace .
$$

If $`Q_L(d,K)`$ denotes the resulting log-class-size bound in that paper, then

$$
n\ge\frac2\varepsilon\left[Q_L(d,B_L(d,C)+1)+\log(1/\delta)\right]
$$

suffices in the strong-prior limit. The fixed-depth all-width mean-field proof likewise has rapidly growing intermediate budgets, including $`O_L(dK^{4\cdot3^{L-2}-1})`$. The unrestricted critical-depth results in [Question 21](#21-without-a-robustness-restriction-what-depth-dependence-does-the-critical-gamma1-prior-have) use a different finite-representation argument; their polynomials are also not optimized. Neither the robustness improvements of [Question 23](#23-what-are-the-explicit-sample-complexity-polynomials-and-are-practical-sample-bounds-close) nor the shallow theorem establishes a small joint polynomial for arbitrary unrestricted deep teachers.

<a id="33-what-does-the-neuron-merging-restriction-assume-and-what-bounds-does-it-give"></a>

## 25. What does the neuron-merging restriction assume, and what bounds does it give?

**It requires clipped predictions to survive averaging neurons within a limited number of groups.** The number of groups is controlled by the network's own readout energy. Under the specified tanh, ReLU, or GELU restriction, the sample bound is quadratic in Boolean teacher width up to logarithms and polynomial in depth. Eligible learner widths are $N\ge C$ for tanh and ReLU and $N\ge2C$ for the stated GELU compiler, at every $\gamma\ge1$.

For tanh, the theorem permits the merging condition alone or together with the internal-noise restriction of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence); the explicit Boolean construction belongs to their intersection. The tanh proof is conventional, while the ReLU/GELU main statements and stated polynomial corollaries have Lean proofs ([scope](lean/review/BatchTwo-coverage.md)). Here $C$ is Boolean teacher width, $N$ learner width, $L$ the common depth after teacher padding, $d$ input dimension, $c$ the internal-noise calibration, and $\varepsilon,\delta$ the accuracy and failure probability. [Question 23](#23-what-are-the-explicit-sample-complexity-polynomials-and-are-practical-sample-bounds-close) compares the joint width–depth powers.

**The condition.** In its original form, the added condition requires a balanced grouping of neurons into at most $`1+N\lVert v\rVert_2^2`$ groups per hidden layer, where $v$ is the readout weight vector, such that averaging weights within the groups barely changes clipped predictions. The prior does not know the target's width, but it explicitly requires a small compressed representation relative to readout energy. Imposing this in addition to internal-noise stability further restricts the prior, and is a substantive structural assumption. A [follow-up theorem and naturality study](works-in-progress/improved-polynomials/neuron-merging-naturality/) allows signed, unequal groups and an output-normalized count budget while retaining quadratic dependence. It gives some rigorously certified ordinarily trained examples; no general training guarantee is established. [Question 27](#27-are-there-more-natural-alternatives-to-neuron-merging-stability) discusses alternatives.

**Sharper bounds under neuron averaging.** At fixed calibration, a sharper bound for this prior is

$$
n=\widetilde O\!\left(\frac{L^2(d+LC)^2+\log(1/\delta)}{\varepsilon}\right),
$$

where the notation suppresses logarithmic factors, including accuracy logarithms. At fixed $d,c,\varepsilon,\delta$, this is $\widetilde O(C^2L^4)$. A literal quadratic-width envelope, with no hidden logarithms of $C$, is

$$
n\ge\frac{A}{\varepsilon}\left[C^2S_0^9+\log(1/\delta)\right],
\qquad S_0=2+d+L+c+\log(4/\varepsilon),
$$

for a universal constant $A$. It uses the bounded fan-in and single-output convention to prune irrelevant teacher wires and absorb their logarithmic cost into depth. At fixed $d,c,\varepsilon,\delta$, this literal envelope is $O(C^2L^9)$. A different, stronger group-count calibration, $q\le1+E_v/(d+L)$ with readout energy $E_v=N\lVert v\rVert_2^2$, gives approximately $\widetilde O((LdC+L^2C^2)/\varepsilon)$ at fixed calibration and confidence, hence $\widetilde O(C^2L^2)$ at fixed other resources. Changing that calibration changes the prior restriction.

**Robustness after averaging reduces the depth power.** The [stable-population paper](works-in-progress/linear-depth-populations/paper.pdf) asks the averaged tanh network itself to satisfy finite internal-noise stability, with clipped-output variation at most $1/32$. Use the calibrated count $q\le1+E_v/(d+L)$, where $E_v=N\lVert v\rVert_2^2$. Rounding weights is then exactly a simultaneous internal disturbance, giving $\widetilde O(dC+LC^2)$ samples. Requiring every layer to tolerate its full calibrated disturbance simultaneously gives $O(C^2L\log^5(2+C))$ at fixed other resources, with no depth logarithms. These assumptions are stronger than clean-output agreement under averaging. The original internal-noise theorem does not establish this stability of the averaged representation.

**A digital-population condition gives literal $C^2L$.** A different variant retains global output margin and requires an averaged representation whose hidden activations all have absolute value at least $15/16$. Each gate and readout must have preactivation magnitude at least one fifth of its incoming row's absolute weight sum, at every Boolean input. It also uses

$$
\lambda q\log^2(2+q)\le E_v,\qquad
\lambda=(d+L)(1+\log(d+2)).
$$

These relative margins let a fixed-precision threshold circuit reproduce the sign function. The stronger count calibration compensates for the logarithmic gains needed by the Boolean witness. The resulting bound is the literal $dC+LC^2$ polynomial in [Question 23](#23-what-are-the-explicit-sample-complexity-polynomials-and-are-practical-sample-bounds-close), at every eligible width and every $\gamma\ge1$. No unknown teacher complexity appears in the prior definition. Every eligible Boolean circuit has a positive-mass implementation, but ordinary trained networks need not have saturated hidden states or these relative margins. This digital condition and the analog noise conditions are different support restrictions, not asserted implications of one another. All these new tanh results have conventional proofs, not Lean formalizations.

**A common polynomial-depth theorem also covers general Lipschitz activations.** The [general-activation paper](works-in-progress/unified-activation-polynomial-depth/) uses the balanced condition alone, with `q≤1+N‖v‖²`, for tanh, ReLU, GELU, ordinary sigmoid, softplus, and any fixed globally Lipschitz activation. Its target can be any same-activation neural teacher of width `C` with bounded coefficients and a uniform output margin. Writing $B$ for the teacher coefficient bound, $\lambda$ for the activation's Lipschitz constant, and $b\ge|\phi(0)|$, one sufficient envelope is

$$
n\ge\frac A\varepsilon\left[(2+d+C+L+B+\lambda+b+\log(4/\varepsilon))^{13}+\log(1/\delta)\right]
$$

at all $N\ge C$ and all mean-field-or-stronger scales. This is a conventional proof, not Lean formalized, and it does not retain an extra internal-noise restriction or claim quadratic width dependence. [Question 29](#29-what-about-relu-sigmoid-gelu-or-other-activations) gives the precise scope.

**For ReLU and GELU, the analogous merging restriction also gives a quadratic bound.** The [separate paper](works-in-progress/relu-gelu-polynomial-depth/paper.pdf) uses unsigned populations of arbitrary sizes and the same output-normalized count budget. It proves, for every $\gamma\ge1$,

$$
n\ge\frac{A}{\varepsilon}\left[C^2\bigl(2+d+L+\log(4/\varepsilon)\bigr)^9+\log(1/\delta)\right]
$$

as a sufficient sample budget for a single-output bounded-fan-in Boolean teacher. Here $C$ counts the Boolean circuit's width, including constant wires; the eligible learner widths are $N\ge C$ for ReLU and $N\ge2C$ for the exact GELU compilation. The nested budget gives $\widetilde O(C^2L^6)$ when $d,\varepsilon,\delta$ are fixed, and $O(C^2\log^3(2+C))$ when depth is fixed too; [Question 23](#23-what-are-the-explicit-sample-complexity-polynomials-and-are-practical-sample-bounds-close) spells out the logarithms. The literal envelope above is $O(C^2L^9)$ at fixed other resources. ReLU removes population-size parameters by homogeneity; GELU retains them but they admit a uniformly controlled finite cover. This ReLU/GELU polynomial bound is Lean verified in the second batch; it is separate from the original degree-10974 proof ([Question 24](#24-what-do-the-shallow-lean-checked-and-unrestricted-deep-bounds-look-like)).

For this ReLU/GELU theorem, $C$ includes a **reserved constant-one wire at every stage, including the final stage**. A circuit of ordinary width $C_0$ without that wire can use $C=C_0+1$. This is necessary for the advertised width threshold: a single ReLU neuron with a bias-free linear readout cannot produce both positive and negative outputs. The paper and formal theorem use the same explicit convention.

<a id="how-natural-is-the-neuron-merging-restriction"></a>
<a id="34-how-natural-is-the-neuron-merging-restriction"></a>

## 26. How natural is the neuron-merging restriction?

**Every eligible layered Boolean circuit has a suitable implementation, but the condition is a real additional assumption on the learner.** This restriction, also called neuron averaging, is the stronger support condition under which [Question 25](#25-what-does-the-neuron-merging-restriction-assume-and-what-bounds-does-it-give) gives quadratic dependence on teacher width $C$, with polynomial depth dependence. It may be imposed by itself or together with the internal-noise stability of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence); both prior choices satisfy the stated theorem. In its original form, it keeps only networks whose neurons in each hidden layer can be grouped into at most $`1+E_v`$ balanced groups such that averaging weights within the groups barely changes clipped predictions. Here $`E_v=N\lVert v\rVert_2^2`$ is the readout energy of a network of width $N$ with readout weights $v$.

**Good implementations exist.** At every learner width $N\ge C$, the construction assigns cloned neurons to the circuit's wires. Merging preserves its output, and an explicit neighborhood with positive Gaussian probability also satisfies the restriction. This proves existence of good implementations, not that all implementations of the same function qualify.

**Signs and group sizes.** The original unsigned condition has an artificial dependence on neuron signs: flipping a tanh neuron's incoming and outgoing signs preserves the function and Gaussian density but can break averaging. The [signed-merging paper](works-in-progress/improved-polynomials/neuron-merging-naturality/paper.pdf) fixes this and also permits unequal group sizes. Both changes preserve quadratic teacher-width and polynomial depth dependence for every $\gamma\ge1$ and every $N\ge C$, where $\gamma$ is the prior-scaling exponent of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings).

**The group-count budget.** The calibration of the number $q$ of groups also matters. The original budget $`q\le1+E_v`$ permits the identity partition, with every neuron in its own group, whenever $`E_v\ge N-1`$. Such membership does not demonstrate compression. A proved alternative is

$$
(q-1)\left(\max_x|z_w(x)|\right)^2\le4E_v(w).
$$

Here $`z_w(x)`$ is the network's real output at input $x$ for weights $w$. This count budget is independent of a global readout rescaling. The complete condition still uses clipped outputs and fixed margins. A more local sufficient condition asks neurons in a signed group to respond similarly to signals constant within the preceding groups; together with the original internal-noise condition, it implies merging stability and still gives the quadratic bound. These variants are more principled, but none is established as a general property of gradient training.

**The empirical evidence is mixed and search-dependent.** All 40 fresh tanh networks in the [reproduction package](works-in-progress/improved-polynomials/neuron-merging-naturality/experiments/), separate from the robustness experiments of [Question 17](#17-do-gradient-trained-networks-satisfy-the-robustness-condition), fit their training margins after ordinary SGD or Adam from mean-field initialization. Five pass the original count budget automatically. Among the remaining 35, unsigned balanced activation clustering found no witnesses; signed clustering found six, and an additional output-aware sign search raised the total to 14. Across all 40 models, that follow-up found 11 networks reducible to one signed population per layer. The searches use the network's own activations and outputs, not target labels. A failed search does not prove failure of an existential condition.

Three examples have exhaustive interval certificates, including a width-32, four-hidden-layer Adam network whose clipped outputs are preserved exactly by one signed population on all 256 inputs. Other witnesses use exhaustive float64 checks. These certify merging stability, not automatically internal-noise robustness or Bayesian learning behavior. The local operator-norm certificate is too conservative to explain these examples at the small noise calibrations previously tested. A quadratic bound under the original internal-noise restriction alone remains open. The new post-averaging noise and digital conditions of [Question 25](#25-what-does-the-neuron-merging-restriction-assume-and-what-bounds-does-it-give) have not been tested on these saved networks; the existing merging certificates do not establish them.

<a id="are-there-more-natural-alternatives-to-neuron-merging-stability"></a>
<a id="35-are-there-more-natural-alternatives-to-neuron-merging-stability"></a>

## 27. Are there more natural alternatives to neuron-merging stability?

**Yes, with different tradeoffs. The strongest candidate here is stability to internal noise together with bounded hidden activity.** Neuron-merging stability ([Questions 25](#25-what-does-the-neuron-merging-restriction-assume-and-what-bounds-does-it-give) and [26](#26-how-natural-is-the-neuron-merging-restriction)) restricts the prior to networks whose weights can be averaged within suitably few groups of neurons per hidden layer while barely changing clipped predictions; it gives quadratic dependence on teacher width $C$. Neuron merging directly requires that a particular small representation preserve predictions; that makes its connection to the proof unusually close. A condition about tolerating numerical errors has a motivation independent of compression. The [alternative-restriction notes](works-in-progress/robustness-alternatives/) give completed arguments for three alternatives, together with their limitations.

Below, $\gamma$ is the exponent that scales the Gaussian prior variances with learner width $N$ ($\gamma=1$ is mean field), and the strong-prior limit sends the prior variance to zero at fixed width ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)).

**Internal noise and bounded activity.** Keep the requirement of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence) that clipped predictions survive every simultaneous internal disturbance within the calibrated root-mean-square (RMS) noise ball. Additionally require every hidden state's RMS magnitude to remain below a fixed bound throughout that same noise ball. Individual neurons can still be large; this is not a coordinatewise activation cap. Neither condition mentions neuron groups, pruning, or a compressed network.

For ReLU and GELU, these conditions give a [polynomial-depth learning theorem](works-in-progress/robustness-alternatives/internal-noise.md) in the strong-prior limit and for every finite $\gamma\ge2$, at every learner width $N\ge2C$. Here $C$ is layered Boolean teacher width, with constant wires counted. The sample bound has roughly sixth-power dependence on $C$, up to logarithms, and polynomial dependence on depth. The prior retains our global output-margin convention. Every eligible Boolean circuit has a suitable implementation: pairs of neurons implement gates that restore perturbed bits to the correct logical state, at the same depth and twice the width. The proof then derives compression by clipping at justified neuronwise envelopes and sampling neurons with probabilities proportional to squared envelope size.

This is a more directly motivated restriction than merging, at the cost of a worse width polynomial and a narrower proved finite-scale range. **The extension to $1\le\gamma<2$ remains open for this ReLU/GELU theorem.** For tanh, the original internal-noise condition already has a theorem covering all $\gamma\ge1$ ([Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence)); it does not need this added activity condition because tanh itself bounds the pre-disturbance activations.

**A path-norm cap.** The absolute ReLU path norm sums absolute weight products along all input-to-output paths. It is computable by a forward pass through the absolute-weight network and is unchanged by positive neuron rescaling with compensating outgoing rescaling. Write $\mathcal P(w)$ for this path norm. By the [path-norm note](works-in-progress/robustness-alternatives/path-norm.md), a hard cap $\mathcal P(w)<R$, declared before seeing labels, gives a sufficient bound of order

$$
\frac{R^2\,[L+\log(d+1)]\,(d+1)+\log(1/\delta)}{\varepsilon},
$$

at every eligible width and every positive Gaussian scale, where $d$ is input dimension, $L$ depth, $\varepsilon$ accuracy, and $\delta$ failure probability. A Boolean **formula** with $s$ gates has a ReLU implementation with path norm at most $4s+3$, so the bound is quadratic in formula size at fixed depth and dimension. For a layered formula of width $C$ and at most $L$ stages, $s\le CL$, giving quadratic width dependence and polynomial depth dependence. The distinction between a formula and a circuit matters: a circuit may reuse a subcomputation many times. We have not shown that every small circuit has polynomial path norm. Nor does a fixed cap automatically adapt to an unknown smaller target. This theorem works even at prior scales outside the usual good regime (the strong-prior limit and $\gamma\ge1$) because the new restriction makes the entire hypothesis class small; it does not describe the original unrestricted function prior.

**Severe dropout stability.** A [third theorem](works-in-progress/robustness-alternatives/dropout.md) requires predictions to survive random neuron subsampling with inverse-retention rescaling, down to a count calibrated by readout energy. For tanh it gives quadratic teacher-width dependence up to logarithms and polynomial depth, in the strong-prior limit and for every $\gamma\ge2$, at every $N\ge C$. For the Boolean teacher witnesses, $O(C\log(LC))$ retained neurons suffice even when $N$ is arbitrarily large; the general support condition uses each network's own readout-energy/output-amplitude ratio, not the unknown teacher width. The operation is familiar, but this degree of redundancy is stronger than ordinary dropout. Fixed-fraction dropout still leaves a number proportional to $N$. This alternative remains a compression assumption, and its mean-field extension is open.

**Why not just bound spectral norms or input sensitivity?** A per-layer norm bound slightly above one can still compound through depth. The [counterexamples](works-in-progress/robustness-alternatives/obstructions.md) show that low normalized energy, polynomial input Lipschitzness, and an internal spectral cap by any fixed constant greater than one can coexist with every Boolean truth table. That is a capacity obstruction, not a posterior sample lower bound. Another example contracts a signal and later expands it: its path norm is one, but a tiny disturbance in the middle erases the signal. Thus input sensitivity, total path norm, and finite internal-noise stability control different properties. Bounds on actual accumulated amplification, with the right width normalization, are more promising than isolated layer norms or clean-state Jacobians ([Question 16](#16-how-can-we-check-whether-a-network-satisfies-the-robustness-condition)).

**What is known about trained networks?** Existing tanh experiments give mixed evidence for internal-noise and merging certificates ([Questions 17](#17-do-gradient-trained-networks-satisfy-the-robustness-condition) and [26](#26-how-natural-is-the-neuron-merging-restriction)); they do not certify these new ReLU/GELU conditions. A [small dropout diagnostic](works-in-progress/robustness-alternatives/dropout.md#a-small-diagnostic-on-already-trained-networks) reuses twelve ordinary Adam-trained tanh networks. Four had perfect full-cube classification and clean margins above $1/2$, yet at 75% retention only 6–21 of 100 sampled masks preserved their entire clipped function, despite average sign disagreement of only 0.2–1.3%. This illustrates the gap between average accuracy and uniform score preservation. It is not a general empirical conclusion or an exact certificate. The theorem's deliberately conservative retention calibration keeps all neurons at these small widths, so the diagnostic does not refute membership in its literal support condition.

Dropout training, numerical precision tolerance, and norm regularization motivate the candidates, but do not imply the required quantitative, all-input statements. Our current preference is to investigate finite internal-noise stability and bounded activity first. A natural condition known to hold for relevant trained networks and giving the general quadratic-width theorem throughout $\gamma\ge1$ remains a research goal.

These notes have independent AI-agent mathematical reviews and are **not Lean verified**.

<a id="20-do-independent-non-gaussian-weight-priors-give-the-same-results"></a>
<a id="36-do-independent-non-gaussian-weight-priors-give-the-same-results"></a>

## 28. Do independent non-Gaussian weight priors give the same results?

**Yes, for a substantial family of independent coordinate laws.** The original tanh model has independent Gaussian weights, with variances set by width and an exponent $\gamma$ ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)), and a prior conditioned on a global output margin ([Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here)). The [non-Gaussian paper](side-results/non-gaussian-priors/paper.pdf) proves, for tanh networks, analogues of the first three [main results](README.md#main-results): the strong-prior limit (prior variance tending to zero at fixed width), fixed $\gamma>1$, and the mean-field scaling $\gamma=1$. They hold when the weights are independent and each standardized weight has an even, variance-one density

$$
q(u)=Z^{-1}e^{-V(u)},\qquad V\in C^2,\qquad
0<m\le V''(u)\le M<\infty.
$$

The constants $m,M$ are fixed independently of width. The condition says that the negative log density $V$ has positive curvature bounded above and below; it need not be quadratic. For example, take the variance-standardized version of the density proportional to $e^{-u^2/2-b\log\cosh u}$, for any fixed $b>0$.

**What carries over.** The conclusions retain the original layer scales, global margin conditioning, exact noiseless-label posterior, arbitrary common training/test distribution, and **every learner width $`N\ge C_L(f)`$**. Here $`C_L(f)`$ is the target's bounded-weight network complexity at depth $L$ ([Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here)). At each fixed depth, the sample bound is polynomial in dimension and target complexity, independently of learner width. Correct-label posterior probability exceeds $2/3$ on almost all test inputs, including when the posterior mixes different functions. No added restriction on which network functions the prior supports is needed.

**The prior-complexity comparison also survives.** Write $`\mu_{N,\gamma}`$ for the raw weight prior and $`U_{N,f}`$ for the weights realizing $f$ with signed margin greater than $1/2$. Define

$$
b_{N,\gamma}(f)=-N^{-\gamma}\log\mu_{N,\gamma}(U_{N,f}).
$$

At fixed depth and exponent $\gamma\ge1$, this cost and the bounded-weight network complexity $`C_L(f)`$ bound one another polynomially, with dimension-dependent polynomials independent of learner width. The upper bound on cost requires $`N\ge C_L(f)`$. Global-margin conditioning preserves the ordering of function probabilities because its normalization is common to all functions. This is the analogue of the prior-complexity comparison in [Question 2](#2-can-we-bound-the-prior-probability-of-a-function); it need not preserve the exact ordering of similarly sized implementations.

The proof replaces Gaussian target-mass calculations with translation and concentration bounds. At $\gamma=1$, a quantitative replacement argument compares log partition functions for bounded covariance tests. Auxiliary Gaussian distributions help construct short descriptions of likely functions; the learner itself keeps its non-Gaussian weights.

**The strong-prior result permits more general laws.** Two-sided quadratic density envelopes suffice, without symmetry or log-concavity. If the negative log density is asymptotic to a common quadratic coefficient times $u^2$, the original weighted-energy ordering of function probabilities ([Question 2](#2-can-we-bound-the-prior-probability-of-a-function)) holds exactly at exponential-rate level. Curvature bounds alone give the learning guarantee and polynomial comparisons, but need not give a limiting exact rate.

**Scope and status.** The [completed second-batch coverage](lean/review/coverage-completion-2026-11-15.txt) includes all three original non-Gaussian learning endpoints, the stated two-sided density-envelope laws, and the listed quadratic-tail limits and rates. The sample polynomials may depend on the coordinate law and depth. This theorem does not cover Laplace, uniform, Student, or pure quartic-exponential coordinates at the original scales. For a compactly supported law, taking the scale to zero at fixed width can even make the global-margin event empty. The [Student/Cauchy](works-in-progress/agnostic-heavy-tailed-priors/paper.pdf) and [Lévy/beta-prime](works-in-progress/agnostic-levy-fanin/paper.pdf) approximation results use different coordinate families and width normalizations. They cover noisy real-valued regression and give width-independent bounds under their stated likelihoods. The Lévy family has finite variance but a strong continuous sparsity bias and a non-Gaussian wide limit. These are not extensions at the unchanged original scales; see [Question 41](#41-can-nnbayes-compete-with-the-best-small-network-without-a-realizable-target).

<a id="21-what-about-relu-sigmoid-gelu-or-other-activations"></a>
<a id="37-what-about-relu-sigmoid-gelu-or-other-activations"></a>

## 29. What about ReLU, sigmoid, GELU, or other activations?

**At fixed depth, the positive learning theorem extends to every fixed globally Lipschitz activation, including ordinary sigmoid and softplus.** The [unified activation theorem](works-in-progress/unbounded-activations/paper.pdf) covers activations vanishing at zero, including tanh, ReLU, exact GELU, SiLU, and centered sigmoid or softplus. [Appendix A of the general-activation paper](works-in-progress/unified-activation-polynomial-depth/paper.pdf) removes the zero-at-zero assumption. Both results give a polynomial sample bound throughout the mean-field-or-stronger Gaussian regime, $\gamma\ge1$, at every learner width above the specified teacher width. They use the original global-margin conditioning and need no additional robustness restriction.

**The setting.** The input domain is the Boolean cube, and the readout is linear. A teacher of depth $L$ and width $C$ uses the same activation as the learner and has signed output margin strictly greater than $1/2$ at every input. Write $B$ for its weight bound; the earlier theorem uses $B=C$, while the offset extension counts $B$ separately. The learner uses independent Gaussian weights with variances

$$
\frac{t^2}{d},\qquad \frac{t^2}{N},\qquad \frac{t^2}{N^2}
$$

in the first layer, internal layers, and readout, respectively, with $0<t\le1$. Its prior is conditioned on the real output $`z_w(x)`$ satisfying $`|z_w(x)|>1/2`$ at every Boolean input; training then conditions on exact noiseless labels.

**The guarantee.** For any common iid training and test distribution on the cube, a sufficient sample bound is

$$
n\ge\frac{p_{L,\lambda,b}(d,C,B,\log(1/\varepsilon))+O(\log(1/\delta))}{\varepsilon},
$$

where $\lambda\ge1$ bounds the activation's Lipschitz constant and $b$ bounds $|\phi(0)|$. For a fixed activation these are constants. With probability at least $1-\delta$, posterior average sign error is at most $\varepsilon$, simultaneously for every $N\ge C$ and every $0<t\le1$. Taking $t=N^{(1-\gamma)/2}$ recovers the layer variances of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings), so the bound covers **all $\gamma\ge1$, including deep mean field**, with no deterioration as $\gamma$ approaches one. Using $\varepsilon/3$ gives correct-label posterior probability strictly greater than $2/3$ on all but an $\varepsilon$ fraction of test inputs. The polynomial is large, and its degree depends on depth.

**Vanishing at zero is a convenient normalization, not a necessary learning condition.** Ordinary sigmoid and softplus do not satisfy it. Writing $\phi(u)=\psi(u)+c$ with $\psi(0)=0$ creates a hidden bias $cW\mathbf 1$ in the next layer. That bias depends on the random weights, so centering an activation does not preserve the Bayesian learner. The appendix instead treats the uncentered prior directly, retaining constant features in its reconstruction and controlling the activation offsets.

For shallow bounded-weight teachers, separate [logistic and softplus results](works-in-progress/shallow-logistic-softplus/) also control growing learner depth without a robustness restriction. Logistic has polynomial sufficient samples; softplus has a quasipolynomial bound once learner depth exceeds the stated squared-logarithmic threshold. Both hold at every eligible finite width in the strong-prior limit and at each fixed $\gamma>1$, with degrees depending on the gap above one. Neither proves the critical $\gamma=1$ case or covers arbitrary deep teachers.

**Unbounded activations require extra control.** Tanh bounds each hidden activation by one; ReLU and GELU allow individual neurons to contribute arbitrarily much. The proof bounds the total contribution of large neurons and retains an approximation to it. A product-of-layer-norms bound controls the number of low-energy, globally margin-separated functions independently of width. At small prior scales, spectral truncation removes matrix components with small operator norm. At mean field, a covariance reconstruction replaces that step and separately retains rare large contributions. Keeping those contributions matters because conditioning on a target can make an ordinarily rare event significant.

**ReLU's rescaling identity helps, but GELU does not need to share it.** For $a>0$, ReLU satisfies $\mathrm{ReLU}(au)=a\,\mathrm{ReLU}(u)$, which allows a simpler norm argument in the [earlier ReLU paper](works-in-progress/relu-learning/). GELU does not satisfy this identity. The common proof instead allows its *auxiliary counting networks* to have different Lipschitz activations at different neurons; the capacity bound controls all those choices uniformly. The actual Bayesian learner always uses its original fixed activation. Thus the generic theorem is a learning guarantee. It is not a claim that the auxiliary reconstruction uses the same activation, nor a converse comparing smallest fixed-activation implementations with prior probability.

**Boolean circuits supply the required teachers for ReLU and GELU.** Layered NOR/COPY/NOT circuits have exact ReLU implementations. An exact two-neuron GELU identity implements each gate at the same depth, with hidden width at most twice the Boolean circuit width and weights bounded by four. Constant wires and any compilation from another gate basis must be counted. For a general activation, the theorem assumes the specified teacher exists; it does not infer such an implementation merely from universal approximation.

**One common restriction gives polynomial depth for the whole activation class.** The [general-activation paper](works-in-progress/unified-activation-polynomial-depth/) restricts the prior to networks admitting balanced neuron populations whose averaging changes clipped predictions by at most `1/16`, with population count `q≤1+N‖v‖²`. It works for every globally Lipschitz activation, including nonzero offsets, every `N≥C`, and every `0<t≤1`. Its comparator is an actual bounded-weight neural teacher, not just a compiled Boolean circuit. With `H=L−1`, one conservative sufficient bound is

```text
n ≥ (K/ε)[(2+d+C+H+B+λ+b+log(4/ε))^13 + log(1/δ)],
```

for a universal constant `K`. This controls posterior-average test failure at signed output `≤1/4`, after conditioning on signed training output `>1/2`; replacing `ε` by `ε/3` gives strict `>2/3` posterior confidence. The global absolute-margin restriction is optional for this theorem. Exponential amplification through depth makes the teacher neighborhood and the coding grid smaller, but the argument pays only the logarithm of their required precision.

This is a **structural restriction** on the prior. It uses the balanced-population condition alone, without the earlier optional internal-noise condition, and its count budget is not invariant under readout rescaling. It differs from the ReLU/GELU paper's arbitrary-size, output-normalized population condition. Neither condition is established as typical of gradient-trained networks.

**Sharper activation-specific bounds remain useful.** The [ReLU/GELU neuron-merging paper](works-in-progress/relu-gelu-polynomial-depth/) gives quadratic teacher-width dependence up to logarithms and polynomial depth dependence for every $\gamma\ge1$. Every eligible Boolean circuit has a positive-mass implementation satisfying its population condition. An [alternative theorem](works-in-progress/robustness-alternatives/internal-noise.md) uses internal-noise stability and bounded noisy hidden activity; it covers ReLU/GELU in the strong-prior limit and at every $\gamma\ge2$, with roughly sixth-power width dependence and polynomial depth. [Question 25](#25-what-does-the-neuron-merging-restriction-assume-and-what-bounds-does-it-give) gives the merging condition and polynomial, and [Question 27](#27-are-there-more-natural-alternatives-to-neuron-merging-stability) compares the alternatives.

**Smoothness alone cannot give an unrestricted polynomial-depth theorem.** An [engineered activation](works-in-progress/analytic-activation-depth-lower/) gives exponential-depth sample lower bounds at every fixed $\gamma\ge1$. One fixed activation can be odd, increasing, concave on positive inputs, analytic and 1-Lipschitz, with every derivative globally bounded, while remaining arbitrarily close to tanh in any prescribed finite number of derivative norms. The construction stores difficult truth tables at fine scales; polynomial-time or polynomial-size numerical evaluation is impossible at the relevant precision. It rules out a theorem based only on these smoothness conditions, but supplies no such lower bound for tanh, ReLU, GELU or other standard efficiently evaluable activations.

**Depth remains activation-sensitive.** For ordinary tanh, the [conditional impossibility theorem](works-in-progress/conditional-nonpolynomial-learning/) rules out a blanket teacher-polynomial, all-width guarantee under the circuit-complexity conjecture stated in [Question 19](#19-is-exponential-depth-dependence-necessary-without-any-robustness-restriction). It does not automatically extend to ReLU, GELU, sigmoid, or softplus. Their unrestricted arbitrary-teacher polynomial-depth questions remain open here. The tanh $\gamma<1$ lower bounds ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)) and its unrestricted-depth constructions ([Questions 20](#20-without-a-robustness-restriction-which-targets-have-polynomial-learner-depth-bounds-above-mean-field) and [21](#21-without-a-robustness-restriction-what-depth-dependence-does-the-critical-gamma1-prior-have)) also require separate analysis for other activations. Hard thresholds fail the Lipschitz assumption.

**Approximate real-valued targets and noisy labels admit a common activation argument too.** The [Gaussian approximation theorem](works-in-progress/agnostic-common-activations/paper.pdf) covers every globally Lipschitz activation with the raw Gaussian likelihood and raw posterior mean, at every finite mean-field-or-stronger scale. Its rates depend on depth and count teacher coefficients as well as width. With a different, independent sparse prior, the [Lévy theorem](works-in-progress/agnostic-levy-fanin/paper.pdf) gives a nearly $K/n$ expected-risk remainder for every such activation, using a bounded output link in the likelihood. Here $K$ is polynomial jointly in formula size and depth; sharing a computation can increase its formula size. These are squared-loss results with separate conventions, detailed in [Question 41](#41-can-nnbayes-compete-with-the-best-small-network-without-a-realizable-target).

The main zero-at-zero learning statements, GELU compiler, and separate ReLU/GELU population-merging theorem have [Lean proofs with specified scope](lean/review/BatchTwo-coverage.md). The offset appendix, general-activation polynomial-depth theorem, shallow logistic/softplus results, and engineered-activation lower bound have conventional proofs. Their review status does not extend the formal certification.

<a id="can-we-bound-the-total-number-of-mistakes-during-learning"></a>
<a id="can-we-bound-total-mistakes-and-recover-circuit-complexity-from-them"></a>
<a id="38-can-we-bound-the-total-number-of-mistakes-during-online-learning"></a>

## 30. Can we bound the total number of mistakes during online learning?

**Yes, for uniform inputs and a broader class of structured distribution shifts in the strong-prior, fixed $\gamma>1$, and mean-field ($\gamma=1$) regimes.** The [online-learning paper](works-in-progress/online-mistakes/upper/) proves expectation and high-probability bounds for these Bayesian learners, whose Gaussian priors are conditioned on a global output margin and then on exact labels ([Questions 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here) and [8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)). At fixed depth, total mistakes are polynomial in teacher complexity and input dimension, independently of learner width. The statistical argument also applies to the [unified activation theorem](works-in-progress/unbounded-activations/) of [Question 29](#29-what-about-relu-sigmoid-gelu-or-other-activations), including deep ReLU and GELU throughout $\gamma\ge1$.

**Adaptive switches between input environments also work for the unchanged Gaussian learner.** The [neural function-prior paper](works-in-progress/online-mistakes/neural-function-priors/paper.pdf) extends the tanh result to arbitrary adaptive switching or mixing among $K$ fixed distributions, each uniform on any subset of the cube. These subsets may be disjoint; the learner need not know their identities, and the number of switches is unrestricted. At fixed depth, total mistakes are polynomial in target complexity, input dimension, and $K$, independently of learner width. The result includes expectation and logarithmic-confidence bounds for posterior sampling, majority, and strict $>2/3$ correctness. It makes no assumption about ties or comparable probabilities among surviving functions. Fixed finite pools and nonuniform-source versions are also given. The sources are fixed before the process; new adversarial sources cannot be introduced without counting them. This extension has conventional proofs and independent AI-agent review, not Lean formalization.

The key additional step is that a posterior tail of mass at most $\beta$ can cause errors only on first appearances. Its contribution to cumulative posterior error is at most $\beta 2^d$ over the entire stream, even when that stream is infinite. Taking $\beta=2^{-d}$ costs only polynomial complexity in the existing neural estimates. The small-width branch uses the direct prior-mass bound instead.

**The online protocol.** The learner sees an input, predicts its label, and then receives the true label, even when its prediction was correct. It conditions on every revealed label. The bound counts mistakes over the **entire** learning process, including mistakes on rare inputs first encountered much later. A fixed-sample accuracy guarantee alone does not bound this total; on the cube, the trivial upper bound is still $2^d$ mistakes.

On a finite domain, exact conditioning makes every repetition of a previously revealed input correct. An infinite uniform iid stream therefore has the same total-mistake law as one uniformly random permutation of the whole cube. Both sampling protocols are covered.

**Which notion of mistake?** Let $`p_j`$ be the posterior probability of the correct answer at round $j$, and let $`S=\sum_j(1-p_j)`$ be cumulative posterior error. The theorem bounds $S$ and the actual number of errors made by posterior sampling, with separate expectation and high-probability guarantees. Two other prediction conventions follow directly:

- Posterior-majority mistakes, with any tie rule, are at most $2S$.
- Failures of the criterion “the correct label has probability strictly greater than $\theta$” are at most $S/(1-\theta)$, for every fixed $0<\theta<1$.

Thus the strict `>2/3` criterion costs a factor of three. These statements allow arbitrary mixtures of tied minimizers. The pointwise inequalities above concern $S$; an actual sequence of posterior-sampling errors additionally requires the sampling concentration argument in the paper.

**Why does the sample-complexity argument extend?** Suppose a fixed relevant family contains the target, has log cardinality at most $h$, and the prior mass outside it is at most $\beta$ times the target's prior mass. The posterior then keeps at least $1-\beta$ of its mass in that family after every noiseless history. On a domain of size $M$, the expected number of posterior-sampling mistakes in random order is at most

$$
1+2(h+1)H_{M-1}+M\beta,
$$

where $`H_r=\sum_{j=1}^r1/j`$. On the cube, $M=2^d$ and $`H_{M-1}=O(d)`$. Choose $\beta=2^{-d}$: the neural compression theorems pay only polynomially for $\log(1/\beta)$, so $h$ and the resulting total-mistake bound remain polynomial. High-probability bounds add only polynomial dependence on $\log(1/\delta)$. Some earlier small-width branches use the direct Bayesian log-prior bound instead.

**Width and depth.** These cumulative probability statements concern each fixed learner, with constants independent of its width. They do not assert one event controlling the sampled predictions of every width simultaneously. In the original strong-prior argument, the sufficiently small variance is chosen separately at each width, and that one choice works for the entire stream.

The neuron-merging restrictions on the prior ([Questions 25](#25-what-does-the-neuron-merging-restriction-assume-and-what-bounds-does-it-give) and [26](#26-how-natural-is-the-neuron-merging-restriction)) also give polynomial **depth** dependence for layered Boolean-circuit teachers, counting constant wires and compilation overhead. The weaker internal-noise restriction of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence) is not yet covered: its present approximate-compression proof does not establish that cumulative polynomial-depth extension.

**The input-order assumption is substantive.** For a nonuniform iid distribution on a finite support, an expected bound depends on $`\log(1/p_{\min})`$, where $`p_{\min}`$ is the smallest positive input probability. It stays polynomial when that logarithm does. A finite family with sufficiently unequal prior weights can nevertheless make many mistakes in an adverse order, or under a sufficiently nonuniform distribution. These abstract examples refute an arbitrary-order inference from class cardinality alone. The ordinary [ReLU](works-in-progress/online-mistakes/isotropic-relu-allwidth/paper.pdf) and [tanh](works-in-progress/online-mistakes/isotropic-tanh-allwidth/paper.pdf) strong-prior learners also have explicit counterexamples at every sufficiently large fixed width. Their mistake counts are respectively `exp(Ω(√C))` and `exp(Ω(√C/log C))` in a displayed bounded-weight shallow teacher width. Both use a fixed nonrepeating order with a large calibration history. [Question 32](#32-why-expect-occam-learning-to-transfer-out-of-distribution) gives the conventions, formalization status, and positive results for structured orders.

**A different sparse prior permits arbitrary input order.** For the [independent Lévy weight prior](works-in-progress/agnostic-levy-fanin/paper.pdf), a margin-separated target formula has actual prior mass at least $e^{-K}$, with $K$ polynomial in its formula resources and independent of learner width. If training conditions on each revealed sign, the cumulative log loss is at most $K$ on every input sequence, including adaptive sequences. Majority prediction therefore makes at most $K/\log2$ mistakes; the corresponding confidence and posterior-sampling bounds follow as well. A [neuron-gated prior](works-in-progress/agnostic-neuron-gates/paper.pdf) extends the joint-polynomial depth cost to shared circuits. These are substantive changes to the prior, not consequences for the original Gaussian learners. Their sign-conditioning online rule is also different from the Gaussian-likelihood regression rule used elsewhere in the same papers.

The core cumulative theorem, its original neural applications, and the listed nonuniform-input and activation/support extensions have [Lean proofs in the completed coverage record](lean/review/coverage-completion-2026-11-15.txt). The later adaptive-source and function-prior results have their own, separate verification status. For the converse question, whether few mistakes imply that the target has a small circuit, see [Question 31](#31-does-making-few-mistakes-imply-that-the-target-has-a-small-circuit).

<a id="does-making-few-mistakes-imply-that-the-target-has-a-small-circuit"></a>
<a id="39-does-making-few-mistakes-imply-that-the-target-has-a-small-circuit"></a>

## 31. Does making few mistakes imply that the target has a small circuit?

**For specified circuit-induction rules, yes. For NNBayes, the available converses depend on the prediction rule and input protocol.** The setting is the online protocol of [Question 30](#30-can-we-bound-the-total-number-of-mistakes-during-online-learning): the learner predicts each input's label, then sees the true label, and we count its mistakes over the whole process. That question bounds the total for the Bayesian neural-network posteriors (NNBayes) in their good regimes, when inputs arrive uniformly at random; a converse asks whether a small total forces the target to be simple.

**Why assumptions are needed.** A converse needs assumptions about both the learner and which inputs are eventually revealed. An arbitrary learner can hard-code a complicated target and make no mistakes. Even an informative learner's success on a small observed subset says little about the target elsewhere.

**Circuit induction has precise converses.** In the [circuit-converse paper](works-in-progress/online-mistakes/circuit-converse/), $C(f)$ counts NAND gates with unrestricted depth. After the full input domain is revealed:

- A learner that always predicts with a smallest consistent circuit satisfies $C(f)\le(3d+3)B$, where $B$ is its actual total mistake count.
- For Bayesian posterior sampling with a geometric prior on gate count and uniformly random wiring conditional on that count, expected total mistakes $m$ imply $C(f)=O(dm\log(d+dm))$.
- An explicit prefix circuit language with a short exception constructor improves the latter bound to $O(dm+1)$.

The first argument is particularly simple. A correct prediction leaves the smallest compatible circuit size unchanged. After a wrong prediction, the current circuit can be repaired at that single input with at most $3d+3$ new gates. Summing those increases bounds the final circuit size. For Bayesian sampling, the analogous proof must also control the probability cost of repairs; injectivity of the description repair and the prior's length tail matter. Merely saying that the prior favors small circuits is insufficient.

The two Bayesian circuit converses use **expected posterior-sampling errors**. They do not assert the same converse for posterior majority, or for one run with unusually lucky sampled predictions. All three results allow arbitrary reveal order with complete coverage. An infinite iid stream with full support supplies that coverage; on a smaller support the circuit conclusion concerns an extension agreeing with the target there.

**A distribution-universal neural converse has no depth factor.** The [arithmetic-formula paper](works-in-progress/tanh-arithmetic-formulas/) and its [online corollary](works-in-progress/tanh-arithmetic-formulas/research-notes/online-depth-independent-circuit-converse.md) concern the original globally margined tanh prior, with no internal robustness restriction. Suppose expected total failures of strict $`>2/3`$ posterior confidence, or expected total posterior-sampling mistakes, are at most $M$ **for every iid input distribution**. At fixed $`\gamma>1`$ and a sufficiently large width chosen before the distribution, or in the stated strong-prior limit, the target then has a Boolean circuit of size $`\mathrm{poly}(d+M+1)`$, with no learner-depth factor. More precisely, it has a polynomial-size, logarithmic-depth integer arithmetic circuit whose output sign gives the label—the class called nonuniform PNC¹. The proof averages the first $O(M+1)$ prediction times and combines the resulting weak approximations for every distribution into an exact circuit. It proves existence, not efficient reconstruction. The width threshold may depend on depth. A bound only for the uniform cube distribution, one complete reveal order, or deterministic-majority errors does not meet its assumptions. This corollary has a conventional proof, not a Lean proof.

**A different neural converse allows arbitrary complete reveal orders, in the strong-prior-then-width limit.** At each fixed learner width, first let the Gaussian prior variance tend to zero; then let width tend to infinity. The limiting predictor is supported on functions of minimum compatible limiting energy. Here a function's energy is the infimum weighted squared parameter norm of a network realizing it with the prescribed margin; it governs prior probability ratios ([Question 2](#2-can-we-bound-the-prior-probability-of-a-function)). The predictor can sample from these minimizers, select one, or use a posterior majority or confidence threshold. Ties are allowed. The full domain must eventually be revealed, but its reveal order can be arbitrary.

Here complexity $`C_L(f)`$ means the smallest width of a tanh network of depth $L$ realizing $f$ with signed margin greater than $1/2$ and with every weight bounded by that width. This differs from the NAND gate count above. Let $m$ be the actual or expected total mistakes under the selected neural prediction rule. The [neural converse note](works-in-progress/online-mistakes/nn-converse.md) proves, under the original global-margin support (the prior conditioned on $`|z_w(x)|>1/2`$ at every input; [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here)),

$$
C_L(f)\le\mathrm{poly}_L(d)\exp(O_L(m)).
$$

Adding a fixed output cap $`|z_w(x)|<U`$, with $U>1$, makes the converse polynomial in $d,U,m$ at each fixed depth. The cap matters because correcting a very large wrong output can otherwise cost a great deal of energy. These neural statements cover actual or expected total mistakes under the specified minimum-energy prediction rules, including sampling, majority, and failures of any fixed confidence threshold.

**An additional control on internal amplification gives polynomial dependence on depth.** The [polynomial-depth converse](works-in-progress/online-mistakes/depth-polynomial-converse/) keeps the output cap and requires a certificate bounding how finite internal disturbances reach the output. It is a condition on the network weights, independent of the target, training sample, and mistake count. Requiring every internal matrix to have operator norm strictly below one is sufficient; the certificate also allows some expansions compensated by later layers.

For fixed cap $U>1$ and certificate parameter $\Lambda>1$, put

$$
K=1+P(d,L,U)(m+1)^2,
\qquad P=O\!\left(d^3\log^2(2+d)+L(U+1)^2\right).
$$

The target then has a tanh network of the same depth, with width and individual weights bounded by

$$
\left\lceil65536\Lambda^2K\bigl[1+(L-1)K\bigr]
\bigl[d+\log(400L)\bigr]\right\rceil.
$$

The leading dependence on mistakes is fourth power; the polynomial degree and implicit constants are independent of depth. The proof repairs a new label with an exact singleton correction, increasing the square root of minimum energy by only a polynomial-depth additive cost. Every strict increase in minimum compatible energy forces a mistake under each of the stated prediction conventions. A deterministic compressor then turns the resulting energy bound into a small network.

**Scope.** This is a converse for the **strong-prior-then-width limit**, not for every fixed realizable learner width or for the finite-exponent mean-field posterior. It does not remove the output cap or prove that every small deep Boolean circuit has a cheap implementation satisfying the amplification certificate. The reconstructed small network need not itself satisfy the prior restriction. The circuit-converse and gain-restricted neural-converse main results are Lean verified in the [second batch](lean/review/BatchTwo-coverage.md), with the scope recorded there.

<a id="why-expect-occam-learning-to-transfer-out-of-distribution"></a>
<a id="40-why-expect-occam-learning-to-transfer-out-of-distribution"></a>

## 32. Why expect Occam learning to transfer out of distribution?

**There are rigorous positive results for structured distribution shifts, exponential counterexamples for circuit Occam learning, and superpolynomial counterexamples for ordinary ReLU and tanh under the unchanged isotropic Gaussian prior in the strong-prior limit at every sufficiently large width.** The [circuit Occam paper](works-in-progress/online-mistakes/occam-distribution-shift/paper.pdf) treats noiseless online learning: predict a label, receive the true label, and retain every observation. Its statements concern total mistakes with continuing feedback, rather than training once and transferring without labels.

**The AND counterexample really uses globally smallest circuits.** Let the target be the AND of all $d$ input bits. For every deterministic rule that selects one smallest consistent circuit from the previous history, some permutation of the cube forces at least

$$
2^d-d-2
$$

mistakes. With arbitrary two-input gates, or AND/OR/NOT gates, the target's minimum gate count is $d-1$. With only NAND gates, it is $2d-2$, and the same mistake lower bound holds. Thus failure is exponential in minimum gate count. In a literal gate-list description of length $b=\Theta(d\log d)$, this is $2^{\Omega(b/\log b)}$.

The proof reveals the positive all-ones input first, followed by increasing Hamming-weight levels. From Hamming weight two onward, once all lower levels have been labeled zero, the smallest consistent functions in the AND-containing bases are exactly the surviving conjunctions of the current size. Querying the selected conjunction's support causes a mistake and eliminates only that conjunction. The NAND extension proves exact minimality through a positive-certificate argument. The all-binary-gate result was already present in the [Solomonoff operator-induction manuscript](../solomonoff-operator-induction/paper/main.pdf); the circuit Occam paper gives a shorter proof and the separate NAND argument.

The bad permutation may depend on the deterministic tie rule, although it can be fixed before the run. This does not assert one ordering that defeats all rules. Nor does it cover selecting a minimum circuit using the current query, or inspecting a fresh private random circuit before choosing that query.

**Fresh uniform ties give polynomial mistakes on every allowed order.** If each round uses a fresh uniformly random smallest consistent circuit description, then for a target with $s$ gates,

$$
\mathbb E M_\infty=O(s^2\log(d+s)).
$$

There is also a logarithmic-confidence bound over the infinite horizon. Inputs may depend on the full past, but the next input must be chosen before the current fresh circuit draw. Majority voting within the minimum-size class gives a deterministic bound of the same order; it can be implemented by choosing a minimum circuit after seeing the query. Each current size has a finite budget of logarithmic candidate eliminations. Summing these budgets up to the target size proves the result. This differs from Bayesian averaging across all circuit sizes, which has its own log-prior bound.

**Structured shifts also work with any history-based tie rule.** Keep the AND example's increasing-weight progression, but independently shuffle the inputs inside each weight level. Every deterministic history-based minimum-circuit selector in the AND-containing bases then has $\Theta(d^2)$ expected mistakes. This changes only the order within each level, while retaining the systematic movement between different regions.

More generally, let inputs come from any $K$ fixed distributions, each uniform on an arbitrary subset of the cube. The subsets may be disjoint. The source may be selected, switched, or mixed adaptively from the past, without any bound on the number of switches; the learner need not know the sources. Every consistent history-based circuit selector whose size never exceeds the target's size $s$ has

$$
\mathbb E M_\infty=O\bigl(K(s+1)\log(d+s+2)(d+1)\bigr).
$$

The paper gives high-probability bounds, nonuniform-source versions through their smallest positive disagreement probabilities, and finite pools randomly permuted within each source. A bounded number of arbitrary inserted inputs adds at most that many mistakes. These are explicit sufficient classes of input processes; they do not assert that most real-world shifts belong to them.

**Continuing drift needs a coverage condition.** If the conditional input laws stay between $a$ and $b$ times a fixed reference law, a similar polynomial expectation bound holds, with a $b/a$ factor and a logarithmic positive-disagreement-gap factor. By contrast, merely staying close to uniform in total variation is insufficient. For deterministic minimum-circuit prediction, the paper constructs an adaptive process producing at least $2^{d/2}$ mistakes while every conditional law is within $\exp(-d/8)$ of uniform. For a fixed circuit ranking, even the total successive distribution drift is exponentially small. This construction uses repetitions and an exponentially long horizon: it continually withholds most of the remaining rare counterexamples. The earlier permutation counterexample needs no repetitions.

**Unequal neural masses require a separate argument.** Fresh uniform circuit ties work partly because gate count has only polynomially many levels below the target's size. Neural energies can have many distinct levels, and equal energy does not force equal Gaussian function probabilities. Symmetries create some exact ties, but do not fix this general problem. The preceding structured-source theorem transfers to the actual Gaussian NNBayes posterior because it permits arbitrary relative weights inside its finite relevant class; it does not establish arbitrary-order learning.

For arbitrary input orders, the [neural function-prior paper](works-in-progress/online-mistakes/neural-function-priors/paper.pdf) proves a result after changing the prior on functions. Rank all supported functions by their original NN probability **before seeing labels**, assign weights proportional to $1/[r(r+1)]$, and average these weights within tied groups. This preserves every strict preference and every tie. Then condition this fixed new prior normally. If $R_f$ is the number of functions originally ranked at least as highly as the target, total expected posterior-sampling mistakes are at most $\log[R_f(R_f+1)]$, with corresponding majority and confidence bounds. Existing neural results give $\log R_f=\mathrm{poly}(d,C)$ at fixed depth in the three good regimes, independently of learner width.

This construction needs no exact ties and does not know the target. It changes the probability ratios, generally destroys Gaussianity and coordinate independence of the parameter prior, and is not ordinary temperature adjustment. Function-MAP choices remain unchanged; the guarantee concerns averaging or sampling from the posterior. The transformation must be fixed before learning, rather than recomputed on each surviving set. A second modified rule uniformly samples distinct functions from the least nonempty geometric energy budget; this allows approximate, rather than exact, energy ties and also has a polynomial bound. Both constructions change the learning rule. The ordinary-activation counterexamples below concern the unchanged Gaussian prior. These function-prior results are not Lean formalized.

**There is an arbitrary-order positive theorem for ordinary tanh when only training margins are imposed.** At canonical shallow mean-field scaling with fixed positive prefactor, omitting the initial margin restriction on unobserved inputs gives a polynomial total-mistake bound at all sufficiently large widths. The [mean-field online paper](works-in-progress/online-mistakes/meanfield-without-global-support/paper.pdf) covers the actual posterior confidence and sampling rules, uniformly over adaptive input orders; at fixed teacher weight bound and prefactor, its count is `O(d⁴+C⁴)`. [Question 5](#5-can-we-drop-the-global-margin-condition-imposed-on-every-input-before-training) explains the changed likelihood/support conventions. This is not a result for the globally conditioned strong-prior learner discussed next.

**Ordinary ReLU and tanh have all-large-width counterexamples under the original Gaussian strong prior.** The [ReLU paper](works-in-progress/online-mistakes/isotropic-relu-allwidth/paper.pdf) proves at least $\exp(\Omega(\sqrt C))$ designated mistakes, and the [ordinary-tanh paper](works-in-progress/online-mistakes/isotropic-tanh-allwidth/paper.pdf) proves at least $\exp(\Omega(\sqrt C/\log C))$. Both use one hidden layer, a linear readout, the usual constant input coordinate, and independent Gaussian weights isotropic within each layer. Here $C$ is the width of a displayed same-depth teacher with margin at least one and every coefficient bounded by $C$. It is not the Boolean gate count or a claim that this teacher has minimum possible width.

The learner conditions first on $|F(x)|>1/2$ at every input of the full Boolean cube, then on $y_iF(x_i)>1/2$ for each revealed label. The output's real value remains free. In the papers' notation, incoming coordinates, including the bias, have variance $N\sigma^2/d$ and readout weights have variance $\sigma^2/N$. At fixed $N$, setting $t=\sqrt N\,\sigma$ gives the usual variances $t^2/d$ and $t^2/N^2$. There is no covariance asymmetry, activation perturbation, or extra readout penalty.

Writing $m$ for logical dimension, both constructed families have $\exp(\Omega(m))$ designated mistakes and Boolean circuits with $O(d)$ gates. The ReLU construction has $d=\Theta(m)$ and $C=\Theta(m^2)$; the tanh construction has $d=\Theta(m\log^2m)$ and $C=O(m^2\log^2m)$. Thus the ReLU count is fully exponential in the displayed Boolean gate count, while its dependence on the displayed shallow neural teacher width is the square-root exponent above. The same ReLU paper also proves the square-root lower bound for standard softplus, with comparable teacher resources.

One fixed nonrepeating input order works at every sufficiently large learner width. It starts with a large calibration set and reveals entire remaining input classes between designated queries. For each fixed $N\ge N_0$, the actual posterior probability of the correct label tends to zero at every designated query as $\sigma\downarrow0$. At sufficiently small positive scales, posterior majority is wrong at all those queries, strict $>2/3$ correctness fails, and fresh posterior sampling makes all designated mistakes simultaneously with probability arbitrarily close to one. For ReLU, an explicit sufficient threshold is $N_0=2^{m+d+1}$, with logical dimension $m=6k+4$, $d=(8k+4)(2R+4)$, and fixed $R=2^{1024}$. The tanh and softplus width thresholds are existential. These are all-large-width results, not claims for every $N\ge C$; the scale is chosen after fixing $N$, and no common scale threshold over all widths is asserted.

The proofs control the full Gaussian posterior. Sharp weighted Fourier norm bounds and stability estimates exclude every cheaper nonlinear completion, including scores that vary inside a logical input class. Physical calibration and rounding identify the uniquely cheapest surviving wrong score, and strict cost ordering makes its exceptional class the next query. Finite-width neural witnesses and Gaussian probability comparisons then give the posterior conclusions. No choice of a minimum-energy representative or tie-breaking rule is assumed. The long calibration history and prescribed order are essential to the statement: this is an adversarial online lower bound, not an IID sample-complexity lower bound or a claim about typical distribution shifts.

The main ReLU, standard-softplus, and tanh theorems, including their actual Gaussian posteriors, teacher-width exponents, and finite-scale prediction consequences, are **Lean verified**. The softplus theorem uses the same target and input sequence as ReLU; the ReLU extension to arbitrary positive layer variances is also formalized. The [ReLU/softplus verification record](works-in-progress/online-mistakes/isotropic-relu-allwidth/verification/README.md) and [tanh verification record](works-in-progress/online-mistakes/isotropic-tanh-allwidth/verification/README.md) link the proofs and result-by-result coverage inventories. The ReLU width threshold is explicit; the softplus and tanh thresholds are existential. All numbered mathematical results in these two papers have checked coverage; the inventories explicitly exclude illustrative decimal approximations and intermediate proof identities that the formal proofs bypass.

**Earlier fixed continuous activations give exponential dependence on neural teacher width.** The [monotone-activation paper](works-in-progress/online-mistakes/isotropic-monotone-allwidth/paper.pdf) uses the fixed, strictly increasing, 1-Lipschitz activation `ψ(t)=(2t+τ(t))/3`, where `τ` is the odd period-four triangle wave. A target on `d=Θ(m⁶)` inputs has a width-`8m−4`, unit-weight teacher, yet a fixed nonrepeating order forces `2^(m−4)` designated mistakes under the same global-margin and exact-label conventions. Its actual correct-label posterior tends to zero at every sufficiently large fixed width in the strong-prior limit. The [bounded triangle-wave version](works-in-progress/online-mistakes/isotropic-triangle-allwidth/paper.pdf) has teacher width `2m−1` and the same qualitative conclusion.

These nonstandard activations give an exponent linear in their displayed neural teacher width. Their calibration occupies `15/16` of the cube and their sufficient width is unquantified. Ordinary ReLU and tanh are covered by the separate results above, with the stated weaker dependence on neural teacher width. Both triangle-wave papers have independent mathematical reviews and are not Lean formalized.

**Exact isotropy does not prevent exponential online mistakes.** The [selector–comparator paper](works-in-progress/online-mistakes/isotropic-exponential/paper.pdf) uses the unchanged Gaussian tanh prior, global absolute output margin, and exact label conditioning. On `d=2k+1` input bits, the target is positive exactly when a selector bit is negative and one `k`-bit integer is at least another. Its ordinary Boolean circuit size is `Θ(k)`. After `O(k)` calibration examples, a fixed input permutation forces at least `2^k-k-1` mistakes. Each round has a unique minimum-energy function, so this is a result about the actual posterior, including sampling, majority, and confidence. All specified sampled mistakes occur with arbitrarily high probability at every sufficiently small positive scale.

The learner has one neuron per hidden layer. At depth `L=2k+2`, the target has a same-width implementation with every weight at most two and Gaussian energy `O(k)`. Its IID sample complexity is polynomial: the whole scalar hypothesis class consists of affine thresholds. **The remaining width qualification is important:** our convention gives this teacher `C_L=2`, while the learner has `N=1`. That scalar construction therefore does not give the all-large-width, fixed-depth result proved by the different tanh construction above. The paper's separate identity-activation appendix does prove the exponential lower bound at every sufficient width for deep linear networks; that changes the activation.

**A bounded threshold activation with a residual gives the counterexample at every width.** The [residual-threshold paper](works-in-progress/online-mistakes/isotropic-residual-threshold/paper.pdf) uses the fixed activation `sign(t)+c tanh(t)`, for any fixed `0<c≤1`, and the unchanged isotropic Gaussian prior. A size-`Θ(k)` Boolean target has a width-one teacher with every weight at most one, yet one fixed input permutation produces `2^k−k−1` designated mistakes after only `O(k)` calibration examples. At every fixed `N≥1`, each wrong-label posterior probability tends to one in the strong-prior limit. Thus the theorem covers every width above the teacher complexity, not just sufficiently large widths. It also holds directly at every fixed `γ>1` for sufficiently large width; one sufficiently small positive mean-field prefactor works at every width. Unit-prefactor `γ=1` is not asserted.

The threshold jump supplies a signed output of magnitude one even when incoming weights are tiny. The residual then makes a positive incoming scale preferable, and an exact inequality over **all** wide networks shows that the minimum energy is a strictly increasing function of the affine margin norm. The explicit next wrong comparator always has a smaller such norm than every fit of the next correct label. This concerns the actual posterior, with no choice among tied minimizers. The same learner has IID confidence-error sample complexity `O((d²+log(1/β))/ε)`, independently of width. Both `sign+tanh` and the simpler `sign+t` are covered. These activations are discontinuous; their every-width guarantee is distinct from the ordinary-tanh all-large-width result above. The paper has independent mathematical reviews, not Lean formalization.

**The activation can be uniformly arbitrarily close to tanh.** The [small-jump paper](works-in-progress/online-mistakes/isotropic-small-jump-tanh/paper.pdf) uses `φ(t)=tanh(t)+ε sign(t)` for any fixed `ε>0`. For sufficiently large `k` depending on `ε`, the unchanged isotropic prior makes `2^k−k−1` designated mistakes at every width in the strong-prior limit. The target has a size-`Θ(k)` Boolean circuit and a teacher of width `ceil(1/ε)` with unit-bounded weights. The fixed input permutation has `O(k²)` initial calibration and `O(k)` intervening examples per designated query. A covariance certificate and an energy gap uniform in width exclude every nonlinear competitor; a separate compression argument gives IID sample complexity `O_ε((d³+log(1/β))/η)`. Direct `γ>1` and sufficiently small mean-field prefactor versions also hold. The jump remains nonzero. The ordinary-tanh result above has a separate proof and is not obtained by interchanging the activation, dimension, and prior limits. The paper is independently reviewed, not Lean formalized.

**Exactly isotropic Gaussian threshold networks have an all-large-width counterexample.** The [threshold-network paper](works-in-progress/online-mistakes/isotropic-threshold-allwidth/paper.pdf) uses the fixed activation `sign`, an appended constant input, one hidden layer, the global output margin, and exact label conditioning. A target with Boolean circuit size `Θ(k)` and a width-one, weight-one threshold teacher incurs `2^k−2` mistakes on one fixed input permutation, with arbitrarily high probability at every sufficiently large learner width. This holds in the strong-prior limit, directly at every fixed `γ>1`, and at `γ=1` with a sufficiently small fixed scale. The calibration prefix and sufficient width can be exponential; this is not a claim for every `N≥1`.

The mechanism concerns the actual posterior. In the strong-prior limit, a threshold function with Gaussian angular probability `π(g)` receives weight proportional to `π(g)^N`. An explicit calibration leaves exponentially many threshold functions with strictly decreasing angular probabilities. High width makes the learner strongly prefer the next wrong function. The same learner has polynomial IID sample complexity on this target. The activation is discontinuous, and its angular-probability argument differs from the ordinary ReLU and tanh proofs above.

**Ordinary tanh has an all-large-width counterexample with an arbitrarily slowly stronger readout prior.** The [tanh readout paper](works-in-progress/online-mistakes/isotropic-tanh-readout/paper.pdf) uses one hidden layer and independent Gaussian weights with

$$
\mathrm{Var}(W_{ai})=\frac{\tau^2N^{1-\gamma}}{d},\qquad
\mathrm{Var}(v_a)=\frac{\tau^2N^{-\gamma-1}}{A_N},\qquad A_N\longrightarrow\infty.
$$

Here every first-layer coordinate, including the constant input, has the same variance. For every fixed `γ≥1` and `τ>0`, **any** diverging `A_N` suffices, however slowly it grows; for example, `A_N=log log(N+e^e)`. A size-`Θ(k)` Boolean comparator circuit has a same-depth tanh teacher of width `O(k⁴)` with every weight at most one, yet a fixed order forces at least `2^(k−1)` mistakes after only `O(k)` calibration examples, at all sufficiently large widths. Sampling, majority prediction, and strict `>2/3` correctness are all covered. The same priors need only `O((d²+log(1/β))/ε)` IID examples for confidence-error mass at most `ε`, with training probability at least `1−β`.

The extra divisor changes the prior even when it leaves its power-law exponents unchanged. The proof shows that sufficiently strong readout regularization makes the minimum-energy fit a replicated minimum-norm affine separator, excluding all wider nonlinear competitors. The unchanged-prior tanh result above covers `A_N≡1` in the strong-prior limit through a different mechanism. It does not by itself give this readout theorem's conclusion at every fixed positive `τ` and fixed `γ≥1`. The threshold and readout papers have conventional proofs and independent AI-agent mathematical reviews; they are not Lean formalized.

**An arbitrarily small covariance asymmetry gives a standard-tanh counterexample at every width.** The [all-width majority paper](works-in-progress/online-mistakes/anisotropic-allwidth/paper.pdf) uses one hidden layer and the ordinary majority target on an odd number of bits. Its teacher has one neuron and unit weights, so `C₂=1`; every `N≥1` is eligible. Unequal first-layer coordinate variances, as close to equal as desired, give a fixed input permutation with `exp(Ω(d))` mistakes. One construction uses only `O(d)` calibration examples and an explicit inverse-polynomially small perturbation. The lower bound controls every nonlinear competitor and the actual posterior, including posterior sampling, majority prediction, and strict `>2/3` correctness. It uses the original Boolean domain, global output margin, and exact labels; the changed assumption is coordinate equality of the Gaussian variances.

There is one sufficiently small positive mean-field scale that works at every width. At each fixed `γ>1`, the corresponding prior without an extra small scale gives the lower bound at every sufficiently large width; the mean-field case at unit scale is not covered. The same priors have IID confidence-error sample complexity `O((d⁴+log(1/β))/ρ)`, independent of width, so this is a separation between IID learning and learning on a prescribed order. The variance asymmetry is substantive: at exactly equal variances, the relevant majority functions have equal full prior masses, and posterior averaging gives only a logarithmic expected error count while that group of candidates survives. Taking zero asymmetry before the strong-prior limit can therefore change the conclusion. The paper has independent mathematical reviews, not Lean formalization.

A [generality companion](works-in-progress/online-mistakes/anisotropic-allwidth/GENERIC-VARIANCES.md) permits independent continuous coordinate-precision perturbations in `[1,1+η]` for any fixed `0<η<1`. Almost surely, one infinite covariance profile supplies counterexamples in every dimension of the stated form, without shrinking `η` as dimension grows. The fixed input order is chosen for the known prior. This version uses `2^q` calibration inputs followed by `9^((q+1)/2)` forced mistakes; the linear-calibration theorem instead uses the explicitly smaller perturbation. Thus a special dyadic coefficient pattern is not needed for the all-width phenomenon.

**There are nonlinear all-width examples, with explicit qualifications.** The [nonlinear-variants paper](works-in-progress/online-mistakes/wide-nonlinear-variants/paper.pdf) proves exponential mistakes at every `N≥C_L=2` for two models. The first retains the constant input coordinate and a nonlinear activation in every hidden layer, but the activation must approach the identity as the target grows. Examples are leaky ReLU with negative slope approaching one and a smooth mixture of the identity and tanh. The second uses a fixed standard activation—GELU, SiLU, ReLU, leaky ReLU, or softplus—but only in the first hidden layer; subsequent hidden layers are linear and there are no biases. Both have linear-size Boolean targets and bounded-weight teachers at linear depth. The conclusions concern the actual posterior, including mixtures, at each fixed finite width. The required small prior scale may depend on that width.

The first model also has an IID sample bound of order `(d²+log(1/η))/ε`, independent of width and depth, at sufficiently small prior scale: with probability at least `1−η`, the fraction of test inputs failing strict `>2/3` correctness is at most `ε`. Thus its exponential online lower bound is a separation between sampling protocols. Those constructions do not give the ordinary one-hidden-layer ReLU or tanh results above. Widening introduces a real obstacle for their scalar argument: a two-feature tanh classifier depending on only three input bits fits the scalar construction's entire calibration and query sequence, and for large enough dimension costs less energy than its scalar witnesses. A separate exact certificate gives a cheaper wide implementation of the true target itself in a small instance. Neither comparison identifies the wider posterior's prediction. These results have independent mathematical reviews, not Lean formalizations.

**Ordinary ReLU has an exact finite example with almost every prediction wrong.** In the [four-input paper](works-in-progress/online-mistakes/relu-fourbit-mistakes/paper.pdf), every fixed width `N≥16` makes fifteen near-certain mistakes after the first query on a specified ordering of all sixteen inputs. The first prediction is balanced by symmetry, so the limiting expected sampled mistake count is `15.5`. The target has a unit-bounded sixteen-neuron teacher in the stated canonical coordinates. Exact rational and algebraic certificates compare all 65,536 Boolean functions; no optimizer's numerical answer is assumed in the verification. This is a finite theorem, not an exponential family as dimension grows, and is not Lean formalized.

**For ordinary ReLU, a small specified sample identifies AND at all sufficiently large widths.** The [exact AND paper](works-in-progress/online-mistakes/relu-and-energy/paper.pdf) computes its minimum shallow Gaussian energy and proves that, after the positive all-ones point and its `d` negative single-bit neighbors, every globally margin-valid energy minimizer has the entire AND sign function. The actual strong-prior posterior therefore concentrates on AND. The sufficient width is `N≥1+binom(d,2)` for `d≥3`; the target has a width-`d+1` teacher with unit-bounded weights. This does not bound mistakes before those examples arrive, so the arbitrary-order question for the ordinary big-AND target remains separate from the ReLU counterexample family above. The proof is independently reviewed, not Lean formalized.

**There are also subexponential upper bounds for the exact isotropic prior.** The [companion paper](works-in-progress/online-mistakes/isotropic-subexponential/paper.pdf) bounds cumulative posterior error on every nonanticipating order. A scalar tanh learner at any fixed depth has bound

$$
\exp\!\bigl(O(K^{1/3}\log(K+1))\bigr)[1+K\log(d+2)],
$$

where `K` is the target's minimum squared affine norm with unit margin on the whole cube. This gives `exp(O(d^(2/3) log(d+2)))` for AND, and `exp(O(d^(1/3) log(d+2)))` for targets with scalar implementations whose weights are at most one. Thus the big AND cannot force `exp(Ω(d))` mistakes in the scalar architecture. For one hidden layer, every **fixed** learner width `n` and every target with `C₂=1` have bound `exp(O_n(d^(n/(n+2)) log⁴(d+2)))`. These results cover expected sampled mistakes, majority, and confidence, with corresponding high-probability statements. They do not prove polynomial mistakes or give a guarantee uniform in growing width. Both companion papers have conventional proofs and independent AI-agent reviews, not Lean formalizations.

**What about the big AND beyond the scalar strong-prior learner?** The [AND note](works-in-progress/online-mistakes/and-gaussian/paper.pdf) proves two contrasting results for the actual Gaussian prior at $\gamma=0$. At fixed depth, AND has at most $O(d^4(\pi/2)^{L-1})$ expected total sampled mistakes on **every** input order, in the Gaussian-process limit and at all sufficiently large finite widths; majority and confidence failures have corresponding bounds. At depth $L=O(d)$, the same prior instead gives at least $(2/5)2^d$ expected sampled mistakes on **every** ordering of the cube, and every new query fails strict $>2/3$ confidence. The latter does not prove majority-prediction errors. Both width thresholds are unquantified. Neither result is a counterexample for the strong-prior or $\gamma\ge1$ cases.

**What does the small-asymmetry result say specifically about AND?** The [AND note](works-in-progress/online-mistakes/and-gaussian/paper.pdf) gives at least $2^{\lfloor d/8\rfloor}$ strong-prior mistakes for a one-hidden-neuron tanh learner after an arbitrarily small unequal perturbation of input-weight variances. It also treats a unit-weight majority target. The all-width result above uses majority and a different calibration argument; it does not prove an all-width AND lower bound. At exactly equal variances, the scalar AND upper bound controls all energy levels and rules out `exp(Ω(d))` mistakes, though a polynomial scalar bound and the general-width AND question remain open. These results are not Lean formalized.

**The genericity heuristic remains another possible explanation.** If the selected simplest predictor's errors are sufficiently representative of the surviving descriptions no longer than the target's, each mistake often removes a substantial fraction of them. There can only be logarithmically many such reductions. The argument below makes this premise precise. The paper's positive environment results prove polynomial mistakes without assuming this premise, but do not show that it holds on typical real-world data. The structured-source argument extends to the unchanged Gaussian neural posterior as described in [Question 30](#30-can-we-bound-the-total-number-of-mistakes-during-online-learning). The genericity premise itself has not been established for that posterior.

**A conditional counting argument.** Suppose the target $f$ has a description of length $b$ bits. Let $`V_t`$ contain all descriptions of length at most $b$ still consistent with the labels observed before round $t$, and predict with a shortest consistent description. Include descriptions of the same length as the target so that ties are covered. The target's description always survives. Write $`M_0=|V_0|`$; for binary descriptions, $`M_0<2^{b+1}`$.

Suppose that among the first $m$ mistakes, at least $\beta m$ of them each eliminate at least an $\alpha$ fraction of the **current survivors**. Then

$$
1\le |V_{\mathrm{after}}|\le M_0(1-\alpha)^{\beta m},
\qquad
m\le\frac{\log M_0}{\beta\log(1/(1-\alpha))}
\le\frac{\log M_0}{\alpha\beta}.
$$

For example, the 10%/10% condition ($\alpha=\beta=0.1$) gives fewer than $66(b+1)$ mistakes. If such a condition, which we call the genericity premise, continues to hold as the sequence grows, it bounds the total number of mistakes. A circuit over a fixed finite gate basis has description length polynomial in its width, depth, and input dimension, so this gives the desired polynomial bound **conditional on the genericity premise**. Counting wrong hypotheses in the original pool would not suffice: they may already have been ruled out.

**A probabilistic version.** One probabilistic formulation makes the intended typicality explicit. Let $`Z_t`$ indicate that the simplest survivor is wrong, and let $`q_t`$ be the fraction of current survivors wrong on that same input. The condition

$$
\mathbb E[q_t\mid Z_t=1,\text{past observations}]\ge c>0
$$

says that, conditional on a mistake by the simplest survivor, a uniformly sampled surviving description also has a nonnegligible chance of being wrong. It implies an expected total mistake bound of $`\log M_0/c`$: revealing a label decreases $`\log|V_t|`$ by $`-\log(1-q_t)\ge q_t`$, and the total available decrease is at most $`\log M_0`$. This is a precise version of the heuristic that the simplest predictor's errors are not usually exceptional among the other low-complexity candidates. Approximate independence of the two error events would suffice if the comparison candidate's error probability were also bounded below; independence alone does not supply that lower bound.

**Changing input distributions.** The counting step needs no iid assumption. It allows inputs from changing or previously unseen regions, provided the genericity premise continues to hold and the true label is revealed after each prediction. This is why the argument is relevant to out-of-distribution learning. It gives an **online mistake bound with feedback**, rather than a guarantee for a predictor trained once and then tested without further labels under an arbitrary shift.

**What remains heuristic.** Whether the genericity premise holds for relevant tasks, representations, and input sequences remains open. The AND ladder shows how a sequence can repeatedly expose errors peculiar to the current simplest hypothesis. The structured-sequence theorems identify sufficient conditions for good behavior, but do not establish a general typicality principle or transfer it to a Gaussian NNBayes posterior. The circuit Occam paper also proves a high-probability version of the conditional genericity theorem. These new results have conventional proofs and independent AI-agent reviews; they are not Lean formalized.

<a id="24-do-the-good-generalization-results-survive-a-small-amount-of-label-noise"></a>
<a id="41-do-the-good-generalization-results-survive-a-small-amount-of-label-noise"></a>

## 33. Do the good generalization results survive a small amount of label noise?

For arbitrary bounded noise when training errors are allowed, see the agnostic regression results in [Question 41](#41-can-nnbayes-compete-with-the-best-small-network-without-a-realizable-target). The answer below concerns the separate requirement of exactly fitting every corrupted binary label.

**Yes in the strong-prior limit, for distinct uniformly sampled inputs and a noise rate small enough relative to the target resources.** The [noisy-interpolation theorem](works-in-progress/noisy-interpolation/README.md) bounds clean error for tanh networks that exactly fit every training label, including flipped labels. Its noise tolerance is inverse-polynomial in dimension, depth, and the teacher's output bound, with large unoptimized constants. The proof has independent AI-agent mathematical reviews and is not Lean verified.

The learner is the original model of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here): a Gaussian prior on tanh-network weights, conditioned on output margin $`|z_w(x)|>1/2`$ at every Boolean input $x$ and then exactly on the training labels. The theorem takes the **strong-prior limit**: the prior variance $\sigma^2$ tends to zero at each fixed learner width $N$ ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)). Without noise, that limit needs only polynomially many samples at fixed depth.

**Sampling and conditioning conventions.** The sampling convention matters: choose $n$ distinct points uniformly from the Boolean cube, flip each label independently with probability $\eta$, and evaluate against the underlying clean function. Because the learner conditions exactly on the observed labels, the clean target itself is excluded when any label flips; the proof constructs a different, inexpensive network that fits all the corruptions.

**The bound.** Suppose the clean target has an implementation of depth $L$ and width $C$ with weights bounded by $C$, margin above $1/2$, and output magnitude at most $U\ge1$. At every sufficiently large learner width $N$, the strong-prior limit satisfies a bound of the form

$$
\limsup_{\sigma\downarrow0}R_{\mathrm{clean}}(N,\sigma)
\le P(d,L,U)\eta+
\frac{B_L(d,C,U)+P(d,L,U)\log(2/\delta)}{n}
\quad\text{with probability at least }1-\delta.
$$

Here $`R_{\mathrm{clean}}`$ is posterior average error against the clean function on the full cube. The function $P$ is a polynomial jointly in its arguments; $`B_L`$ is polynomial in $d,C,U$ at each fixed depth, with potentially bad depth dependence. Constants are absorbed into these two functions.

Every bounded-weight target has $U\le C^2$, so this covers the original target class. A layered Boolean circuit can instead be implemented with $U=1$, counting constant wires and compilation overhead: **for these targets the coefficient of the noise rate is independent of circuit width**, although the sample overhead still depends on it.

**Learner width.** The learner must accommodate the corruptions: a sufficient width threshold is $`O(C+U^2d^2[\eta n+\log(2/\delta)+1])`$. The theorem holds at **every** width above it, with prior variance tending to zero separately at each fixed width. The noiseless condition $`N\ge C_L(f)`$ alone is insufficient: a network just large enough for the clean target may be unable to interpolate arbitrary noisy labels. The strong-prior posterior concentrates on consistent functions of minimum energy, the weighted squared parameter cost of [Question 2](#2-can-we-bound-the-prior-probability-of-a-function). The proof controls all of them, including mixtures of tied minimizers.

**Adversarial corruptions.** The stronger statement allows **any** $s$ corrupted labels, even chosen after seeing the sample. At every width above a threshold $`W_s=O(C+U^2d^2(s+1))`$, its strong-prior clean-error bound is

$$
\frac{B_L(d,C,U)+P(d,L,U)s+8\log(1/\delta)}{n}.
$$

The corruption coefficient can be taken of order $`U^2d(d+1)(d^2+L^2)`$, so the allowed number of corruptions can be proportional to $n$. For accuracy $\varepsilon$, the independent-flip result gives polynomial sample complexity at fixed depth when $\eta$ is smaller than $\varepsilon$ divided by this resource polynomial. For error on unseen inputs when $n<2^d$, multiply the whole-cube bound by at most $2^d/(2^d-n)$; this costs at most two when $n\le2^{d-1}$. Failure to assign the correct label probability strictly above $q<1$ costs a further factor $1/(1-q)$, hence three for the usual $2/3$ criterion ([Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23)).

The displayed constants are conservative: even a single corruption can make the bound vacuous in small dimensions. They do not identify a sharp noise threshold for the learner.

**What remains open:** can we replace the resource-dependent noise term by $\rho(\eta)$, where $\rho(\eta)\to0$ as $\eta\to0$ independently of input dimension and target complexity, after paying a polynomial sample overhead? The proved bound can become vacuous at a fixed numerical noise rate as dimension grows. It does not establish such a dimension-independent guarantee or arbitrarily accurate clean recovery at a fixed positive noise rate.

**Why the proof works.** As in the noiseless case ([Question 2](#2-can-we-bound-the-prior-probability-of-a-function)), the proof is an Occam argument: it counts the functions whose energy is at most that of one network fitting the observed labels. Here that network is the clean implementation **plus a correction that fits the flips**. Polynomial equivalence between circuit complexity and neural prior complexity alone does not control the cost of this correction sharply enough: raising a cost proportional to $s\simeq\eta n$ to a power greater than one can destroy the sample bound. The proof matches two exponents. With $H=L-1$ hidden layers, the clean implementation plus correction has energy at most $`K_0+K_1(s+1)^{1/H}`$, where $`K_1`$ depends on $d,L,U$, $`K_0`$ also on $C$, and neither on $s$. The logarithm of the number of globally margin-separated functions of energy at most $K$ grows at most like a resource factor times $(K+1)^H$. Their combination gives the required bound linear in $s$.

There is a precise limitation to improving this particular counting argument. Our common energy budget contains the target with **every possible set of $s$ cube labels flipped**, so its function class has at least $\binom{2^d}{s}$ members. Its log-cardinality is therefore at least $s\log(2^d/s)$, which carries a dimension factor when $s$ is polynomial in $d$. This is a limitation of using that entire class in one union bound, not evidence that the learner itself generalizes badly.

**Possible improvements.** One promising next step is to make the correction cheaper by allowing it to change some unseen labels. Approximate-membership constructions used in circuit learning trade a controlled amount of off-sample error for a shorter description. Obtaining a corresponding sharp neural-energy bound could help; alternatively, a more selective counting argument might avoid paying for all those almost-correct functions. Neither improvement has yet been proved for this posterior.

**Allowing a noisy likelihood changes the answer.** The [approximation results](#41-can-nnbayes-compete-with-the-best-small-network-without-a-realizable-target) learn a small regression function despite nonzero noise. For independent label flips at rate $\eta<1/2$, the regression function is $(1-2\eta)f(x)$. Learning it to squared error $\varepsilon$ gives clean sign error at most $\varepsilon/(1-2\eta)^2$. Thus the likelihood-based theorems give polynomial clean-learning guarantees for the small implementations they cover. The raw hierarchical-prior theorem also controls posterior-average squared error, which yields posterior-sign confidence guarantees. These learners accept training residuals; they do not resolve the requirement to fit every flipped label exactly.

**Scope.** These conclusions are specific to the stated sampling and interpolation conventions. Repeated inputs with contradictory labels would make exact conditioning impossible. If we instead allow training errors, ordinary finite-class noisy-error minimization has standard clean-learning guarantees, but that is a different learner. Replacing exact fit by a positive noisy likelihood also needs care in the **strong-prior-first limit**: its likelihood ratios are at most $((1-\eta)/\eta)^n$, whereas a fixed gap $\Delta\kappa$ between the prior energies of two functions contributes $\exp[-\Delta\kappa/(2\sigma^2)]$. At fixed $n$, the prior gap wins as $\sigma\to0$. The noisy-interpolation theorem uses the exact-fit likelihood throughout. [Question 34](#34-do-the-polynomial-bounds-survive-the-likelihood-based-setup-used-in-singular-learning-theory) discusses smooth likelihoods.

<a id="do-the-polynomial-bounds-survive-the-likelihood-based-setup-used-in-singular-learning-theory"></a>
<a id="42-do-the-polynomial-bounds-survive-the-likelihood-based-setup-used-in-singular-learning-theory"></a>

## 34. Do the polynomial bounds survive the likelihood-based setup used in singular learning theory?

**Yes when Gaussian observation variance shrinks with the prior scale. A fixed smooth likelihood does not automatically preserve the theorem.** The [supporting note](works-in-progress/slt-likelihood/README.md) proves polynomial sample bounds in the strong-prior limit and at every fixed finite exponent $\gamma\ge1$, including mean field. It also gives counterexamples for fixed Gaussian and logistic likelihoods. These concern the learner itself; [Question 35](#35-does-singular-learning-theory-already-give-comparable-generalization-bounds) compares the tools used to bound its error. The note has conventional proofs and independent AI-agent checks, not Lean proofs.

The main classification papers use a different likelihood: after conditioning a Gaussian weight prior on a global output margin, they require exact agreement with noiseless training labels ([Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here)). Their positive bounds are polynomial in the resources of a teacher implementing the target, independently of learner width above teacher width, at fixed depth and the prior scales of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings).

**The SLT setup.** Singular learning theory (SLT) studies a broad class of statistical models, rather than specifying one neural-network prior. Its usual Bayesian setup is

$$
Q_{\beta,S}(dw)\ \propto\ \pi(dw)\prod_{i=1}^n p_w(Y_i\mid X_i)^\beta.
$$

Here $\pi$ is the prior and $`p_w`$ the model's likelihood. The inverse temperature $\beta=1$ is ordinary Bayes; other temperatures give a power posterior. For example, Gaussian regression uses a likelihood proportional to $`\exp[-(y-z_w(x))^2/(2s^2)]`$, and binary logistic classification uses $`(1+e^{-yz_w(x)})^{-1}`$. These give positive weight to imperfect fits. Our main papers instead impose hard training constraints, assigning zero likelihood to violations. See [Watanabe's definition of the posterior and predictive distribution](https://jmlr.org/papers/volume11/watanabe10a/watanabe10a.pdf), equations (1)–(2). Nothing about that definition fixes how network width, weight variance, observation variance, and sample size should scale together.

**Why a fixed smooth likelihood can fail with our shrinking priors.** Under the raw Gaussian prior in our finite-exponent models, without margin conditioning, the bounded hidden activations and readout variance give

$$
\mathbb E[z_w(x)^2]\le N^{-\gamma}.
$$

For every $\gamma>0$, all scores at a fixed finite set of inputs therefore approach zero as width grows. At a fixed sample size and temperature, the Gaussian or logistic likelihood approaches a positive constant under this prior. Reweighting by it barely changes the prior: the posterior approaches the prior in total variation. Consequently latent-sign confidence approaches $1/2$, and logistic posterior-predictive confidence does too, **even for the constant target**. This rules out our width-independent confidence guarantee for the raw prior with that likelihood. The same argument applies at fixed width as the prior variance tends to zero. It does not prove failure of the sign of the posterior mean: a vanishingly small positive bias could still have the right sign.

**Keeping the global margin.** The original global-margin restriction also does not automatically rescue the strong-prior theorem. There is an explicit two-bit XOR counterexample: at depth two and every fixed width $N\ge3$, the least-energy globally margined functions are constants and signed coordinates. Each has error $1/2$ against XOR. A fixed positive Gaussian or logistic likelihood cannot overcome their strict prior-energy advantage as the prior variance tends to zero, for any fixed finite training sample. Mixtures still have Gibbs error $1/2$, the error of a random posterior draw ([Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23)). XOR itself has an exact width-three, bounded-weight real-output implementation, so lack of representation is not the issue. This example takes the **strong-prior limit after choosing the sample size**; it does not say that more data cannot eventually overcome a fixed prior.

**A positive result with an ordinary Gaussian likelihood.** Let the prior density be proportional to $`\exp[-\kappa_N(w)/(2\sigma^2)]`$, where $`\kappa_N(w)`$ is the weighted squared parameter norm that defines the energy of [Question 2](#2-can-we-bound-the-prior-probability-of-a-function). Choose Gaussian observation variance $\sigma^2$ as well. For clean observations $`Y_i=f(X_i)`$, ordinary Bayes then gives

$$
Q_{\sigma,S}(dw)\ \propto
\exp\left[-\frac{\kappa_N(w)+\sum_{i=1}^n(z_w(X_i)-f(X_i))^2}{2\sigma^2}\right]dw.
$$

At every fixed depth, this learner has a sample bound polynomial in input dimension, teacher width $C$, teacher weight bound, inverse accuracy, inverse output tolerance, and log inverse failure probability, **independent of every learner width above teacher width**. With high probability over training data, the posterior assigns probability above $2/3$ to $`|z_w(x)-f(x)|\le\tau`$ outside a test set of probability at most $\varepsilon$. Inputs can have any distribution on a compact subset of the unit ball, or the coordinate cube. No global-margin conditioning is needed. There are two versions:

- **Strong-prior limit:** choose a sufficient sample size and a finite learner width, then take $\sigma\to0$. The required small variance may depend on both; this version alone supplies no uniform positive variance threshold over all widths.
- **Finite exponents:** for every fixed $\gamma\ge1$, use our finite-exponent weight prior and Gaussian observation variance $N^{-\gamma}$. A separate argument gives the polynomial bound at **every $`N\ge C`$**, with no limit required. The polynomial may depend on fixed depth and fixed $\gamma$; the mean-field endpoint $\gamma=1$ is included.

Both versions observe clean labels from the teacher. They do not assert the same bound for data corrupted by fixed positive observation noise.

**How the proofs work.** For the strong-prior version, a replicated teacher, cloned to the learner's width, has bounded energy independent of learner width. So the posterior concentrates on networks whose **energy plus total squared training error** is bounded by the teacher's energy. Our compression argument covers all such bounded-energy networks with a finite collection of size independent of learner width. A sampling bound then rules out appreciable test error. The finite-exponent proof instead combines the existing teacher-neighborhood mass estimates and covers of most prior outputs with a bound on posterior training loss; it does not assume that typical mean-field networks have bounded total energy. The [note](works-in-progress/slt-likelihood/README.md) spells out both arguments.

A Boolean sign teacher gives positive variants of both Gaussian results after adding one tanh layer to approximate its labels; a logistic analogue works when its inverse temperature grows together with prior strength. These are explicit changes of scale, not a claim about the unchanged fixed-likelihood model.

**A fixed Gaussian likelihood can give an all-width theorem under a different weight prior.** The [independent Lévy prior](works-in-progress/agnostic-levy-fanin/paper.pdf) places enough absolute mass near small formula implementations for a fixed observation variance to suffice. With a bounded network output inside the likelihood, its ordinary final posterior mean has a coefficient-one expected-risk oracle with a nearly `K/n` remainder, including conditionally sub-Gaussian noise. This is an explicit positive example of the likelihood-based setup; it does not transfer that conclusion to shrinking Gaussian priors. [Question 41](#41-can-nnbayes-compete-with-the-best-small-network-without-a-realizable-target) separates the models and prediction conventions.

The [raw shrinkage-prior theorem](works-in-progress/agnostic-raw-priors/paper.pdf) also gives a correctly specified example: with a small bounded regression function and Gaussian observation noise, the actual likelihood can use the true noise variance. Posterior-average squared error then converges at a polynomial teacher-resource rate, uniformly over larger finite learner widths. Neither outputs nor predictions are clipped. This uses a continuous hierarchical prior with a normalized Gaussian readout, not the original shrinking Gaussian weight prior.

**What about the usual fixed-likelihood setup?** At fixed architecture and fixed prior, standard prior-mass arguments do give sample upper bounds. They pay for the negative log prior mass of a small neighborhood of the teacher. Our available neighborhood estimate grows like $N^\gamma$ in the finite-exponent models with fixed $\gamma\ge1$. This yields polynomial bounds when learner width is itself polynomially bounded by teacher resources, but not the arbitrary-width guarantee of the main papers. The preceding sparse-prior theorem is an example in which better absolute mass estimates do give an all-width result. Calling a model “SLT” alone supplies neither that prior-mass bound nor an all-width learning theorem. [Question 37](#37-can-prior-scaling-force-direct-prior-mass-bounds-to-depend-on-width-or-target-complexity) discusses when such direct prior-mass costs must grow with width.

**Still open here:** a smooth-likelihood theorem with joint polynomial dependence on depth under the robustness restriction of [Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence). The required prior mass and cover estimates within that support remain to be checked. Without robustness, the hard-conditioning results of [Question 19](#19-is-exponential-depth-dependence-necessary-without-any-robustness-restriction) do not automatically settle this different likelihood. Without rescaling the likelihood, the counterexamples above already prevent a blanket transfer of the main guarantees.

**Prediction conventions must match.** Logistic posterior-predictive confidence is $`\mathbb E_Q[(1+e^{-yz_w(x)})^{-1}]`$, whereas our classification papers use $`Q(yz_w(x)>0)`$. A score margin of $1/2$ gives only about $0.622$ logistic label probability, even if the parameters are known exactly. A $2/3$ predictive guarantee therefore needs a suitable link scale or a larger score margin. The Gaussian result above controls proximity of the latent output to the clean teacher; a future noisy observation is a separate random quantity.

<a id="does-slt-already-give-comparable-generalization-bounds"></a>
<a id="43-does-singular-learning-theory-already-give-comparable-generalization-bounds"></a>

## 35. Does singular learning theory already give comparable generalization bounds?

**Standard singular learning theory (SLT) asymptotics do not give these finite-sample learning guarantees, and finite-sample generalization has not been reduced to the learning coefficient and other local asymptotic quantities.** Prior scale and the mass near accurate predictors can delay learning even when the leading coefficients are known exactly. Finite-sample Bayesian bounds can nevertheless exploit a small teacher inside a much larger learner; their full constants must be controlled in terms of teacher resources, learner width, and prior scaling.

Here a *teacher* is a small network implementing the target. The NNBayes results of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings) give fixed-depth sample bounds polynomial in its resources, independently of arbitrarily larger learner width, under specified prior, likelihood, and limit conventions. [Question 34](#34-do-the-polynomial-bounds-survive-the-likelihood-based-setup-used-in-singular-learning-theory) asks which smooth likelihoods preserve such guarantees; this question compares the bounds themselves.

**What the asymptotic formulas establish.** Under the appropriate realizability and regularity assumptions, ordinary Bayes at a fixed model and prior satisfies

$$
\mathbb E[B_n]-L_0=\frac{\lambda}{n}+o(1/n),
\qquad
\mathbb E[G_n]-L_0=\frac{\lambda+\nu}{n}+o(1/n).
$$

Here $`B_n`$ is posterior-predictive test log loss, $`G_n`$ averages test log loss over individual posterior draws, and the expectations include the training sample. The baseline $`L_0`$ is optimal log loss; $\lambda$ is the learning coefficient and $\nu$ the singular fluctuation at inverse temperature one. See [Watanabe's equations of states](https://arxiv.org/abs/0712.0653), Corollary 3. These are leading large-sample expansions. They give neither a numerical error bound at a specified sample size nor uniform control as architecture and prior scale vary.

**The claimed reduction and its scope.** [Daniel Murfet's comment](https://www.lesswrong.com/posts/ALJYj4PpkqyseL7kZ/my-criticism-of-singular-learning-theory?commentId=KYT7aPu5LhktFQ6LR) describes generalization questions in terms of $`L_0,\lambda,\nu`$. These quantities determine the displayed leading fixed-model asymptotics under the theorem's assumptions. For finite-sample overparameterized generalization, a reduction to these quantities has not been supplied: they alone cannot determine a sample threshold uniform in prior scale and architecture, as the example below demonstrates. The comment acknowledges asymptotic applicability and the separate gap between Bayesian posteriors and SGD. Using a [local-posterior expansion](https://arxiv.org/abs/2308.12108v1) to explain global-posterior generalization additionally requires an argument that the global posterior selects the neighborhood being analyzed.

**Identical coefficients can accompany arbitrarily delayed learning.** Take observations from $\mathcal N(1,1)$, model $\mathcal N(\theta,1)$, and prior $\theta\sim\mathcal N(0,1/a)$. Every fixed prior precision $a>0$ has $\lambda=\nu=1/2$. Yet the exact expected Gibbs excess log loss is

$$
\mathbb E[G_n]-L_0=\frac{a^2+2n+a}{2(n+a)^2}.
$$

This is at least $1/8$ for every $n\le a$, although its asymptotic leading term is always $1/n$. Thus the same coefficients allow arbitrarily delayed learning. Calling the prior-dependent contribution “lower order” describes a limit with $a$ fixed; it says little when $a$ is large relative to the available data.

There is a stronger version: smooth positive priors can agree exactly near the truth, with identical local asymptotic constants, while their useful neighborhoods shrink and learning is arbitrarily delayed. The [review record](verification/slt-bounds-comparison-2026-10-19.md#identical-local-information-does-not-give-a-uniform-sample-threshold) gives a construction. Quantitative neighborhood radii and masses detect this problem; local asymptotic invariants alone do not.

**Finite-sample bounds require additional information.** For example, [Wang–Yang (2026)](https://arxiv.org/abs/2604.17219), Theorem 5, gives a high-probability PAC-Bayes bound involving the full population integral $\int e^{-c n R(w)}\pi(dw)$ under a moment condition. Replacing that integral by an SLT expression introduces an uncontrolled additive constant. Their neural-network specialization does not quantify that constant uniformly in width. This is useful additional finite-sample analysis, but it does not make the local coefficients sufficient.

**A teacher-sized leading term can hide a parameter-sized volume cost.** [Nagayasu–Watanabe (2023)](https://arxiv.org/pdf/2303.15739v3), Theorem 3.1, gives a free-energy upper bound for a realizable Gaussian-noise ReLU teacher on bounded input support, under their embedding and prior-support conditions. Its coefficient of $\log n$ is half the teacher parameter count; its additive constant is not controlled uniformly in learner architecture. In their concrete neighborhood construction, all incoming weights to redundant neurons in an internal layer have specified negative signs. Under independent centered Gaussian priors, for learner width $N$ and active teacher width $C$, that sign event alone costs at least

$$
-\log\pi(\text{neighborhood})\ge (N-C)N\log 2.
$$

That particular certificate therefore retains a quadratic width cost, regardless of the Gaussian variances. A teacher-sized asymptotic coefficient does not remove it. This is a limitation of that construction, **not** a lower bound on the learner or on every possible SLT-inspired proof. Moreover, a cumulative predictive-loss bound cannot simply be differenced to bound the final predictor.

**A finite-sample variational argument can improve on parameter counting.** [Question 36](#36-what-does-a-finite-sample-variational-bound-give-for-the-standard-fan-in-gaussian-prior) gives such a calculation for the standard fan-in Gaussian prior: its final-posterior guarantee needs $O(N)$ samples at learner width $N$ for a fixed teacher, accuracy and confidence, which in some regimes is far fewer than the number of parameters, but it is not uniform in width.

**Which bounds are useful where?**

| Bound | What must be controlled | Relevant regime and limitation |
|---|---|---|
| Parameter-counting PAC bounds | Capacity of the whole learner class, with activation-dependent factors. | Often useful for a modest-size learner; typically uninformative when that capacity greatly exceeds sample size. |
| Standard SLT expansions | Local coefficients **and a justified asymptotic regime**. | Describe leading learning curves at fixed model and prior; do not alone certify finite-sample error. |
| Quantitative prior-mass or variational bounds | The full cost of a good neighborhood or comparison distribution. | Can work with many more parameters than samples; width and prior-scale costs must actually be calculated. |
| This collection's all-width NNBayes upper bounds | Teacher resources and the specified prior, likelihood, and limit conventions. | Polynomial teacher-complexity bounds at fixed depth, independent of arbitrarily larger learner width; generally unoptimized constants. |

Having fewer samples than parameters does not invalidate every classical bound. Norm, margin, compression, and PAC-Bayes bounds can use other complexity measures; for example, [spectral norm and margin bounds](https://arxiv.org/abs/1706.08498). Nor is a fixed finite Boolean domain a useful way to separate bounds indefinitely as width grows: its finite support supplies another capacity ceiling. The variational argument of [Question 36](#36-what-does-a-finite-sample-variational-bound-give-for-the-standard-fan-in-gaussian-prior) also permits continuous inputs.

<a id="44-what-does-a-finite-sample-variational-bound-give-for-the-standard-fan-in-gaussian-prior"></a>

## 36. What does a finite-sample variational bound give for the standard fan-in Gaussian prior?

**An explicit variational calculation gives a final-posterior guarantee from $O(N)$ samples at learner width $N$, for fixed teacher resources, accuracy and confidence.** Its dependence on depth is polynomial, and some regimes need far fewer samples than parameters. The bound still grows with learner width. The [supporting note](works-in-progress/slt-finite-sample/README.md) has independent AI-agent mathematical checks and is not Lean verified.

The learner is a tanh network of depth $L\ge3$ on inputs in $[-1,1]^d$, which need not be Boolean. Its standard independent Gaussian fan-in prior has variance $1/(d+1)$ in the first layer and $1/N$ in subsequent layers, including the readout. This is the usual neural-network Gaussian process (NNGP) scaling of [Question 12](#12-can-we-classify-all-tuples-of-layerwise-scaling-exponents), which is not on the one-parameter $\gamma$ line. The likelihood is Gaussian with fixed variance.

The teacher has the same depth, hidden width $C\le N$, and weights bounded by $B$. Use a product Gaussian comparison distribution whose mean is the zero-padded teacher. Only the weights **entering the teacher's neurons**, and the readout, need smaller variances. There are

$$
Q=C(d+1)+(L-2)CN+N
$$

such coordinates. The other hidden weights retain their prior distribution; bounded tanh activations control their influence. Both the teacher's mean-shift cost and this variance-shrinkage cost are linear in $N$ at fixed teacher resources.

**This comparison distribution is broad in parameter space.** When the learner is much wider than the teacher, most hidden weights retain their full prior fluctuations; the distribution is not concentrated in a small ball around the teacher. The proof uses independent, centered perturbations of incoming weights, whose variances add within each neuron's weighted sum. This bounds expected **squared** output error at each input; errors are not canceled across training inputs. An entropy inequality then lower-bounds the posterior's normalizing integral. The comparison Gaussian is an auxiliary distribution, not a claimed description of the posterior.

The guarantee applies to clean real-valued teacher outputs and gives greater than $2/3$ posterior probability of an accurate latent output on most test inputs. It uses explicit moment and relative-entropy estimates. SLT can also integrate along redundant parameter directions, but its local asymptotic coefficients alone do not supply these finite-sample estimates ([Question 35](#35-does-singular-learning-theory-already-give-comparable-generalization-bounds)). For genuinely Gaussian-noisy observations, the note proves a different conclusion: an expected averaged-predictive log-loss bound with the same width scaling.

The full parameter count is

$$
P_N=N(d+1)+(L-2)N^2+N.
$$

For fixed teacher resources, the certificate therefore grows linearly with width while the parameter count grows quadratically. Its constants are unoptimized, and it gives no guarantee uniform over arbitrarily large width at fixed sample size. [Question 37](#37-can-prior-scaling-force-direct-prior-mass-bounds-to-depend-on-width-or-target-complexity) discusses obstructions to removing width dependence from direct prior-mass certificates.

<a id="can-prior-scaling-obstruct-a-width-independent-log-prior-bound"></a>
<a id="45-can-prior-scaling-force-direct-prior-mass-bounds-to-depend-on-width-or-target-complexity"></a>

## 37. Can prior scaling force direct prior-mass bounds to depend on width or target complexity?

**Yes. Direct raw-prior-mass and relative-entropy certificates can incur an unavoidable width or target-complexity cost. These are obstructions to those certificates, not sample-complexity lower bounds.** Write $`\pi_N`$ for the weight prior at learner width $N$, before global-margin conditioning. A direct proof pays a cost such as $`-\log\pi_N(G)`$ for a set $G$ of predictors approximating a prescribed real-valued target; a variational proof pays the relative entropy of an accurate comparison distribution. The [supporting analysis](works-in-progress/slt-finite-sample/PRIOR-MASS-OBSTRUCTIONS.md) separates three cases.

Teacher resources mean the width, depth, and weight bound of a small network implementing the target. The finite-exponent priors use the width scalings of [Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings). These distinctions matter when comparing the SLT and variational bounds of [Questions 35](#35-does-singular-learning-theory-already-give-comparable-generalization-bounds) and [36](#36-what-does-a-finite-sample-variational-bound-give-for-the-standard-fan-in-gaussian-prior) with the globally conditioned model of [Question 1](#1-what-is-the-basic-model-and-what-does-a-circuit-prior-mean-here).

**Shrinking output scale forces a width cost.** If the prior output tends to zero, its probability of approximating a fixed nonzero value tends to zero. In our Gaussian finite-exponent priors, bounded hidden activations and readout variance $N^{-\gamma-1}$ give a particularly strong statement. For any input distribution, approximating the constant function $1$ within root-mean-square error $\rho<1$ has raw prior cost at least

$$
-\log\pi_N\big(\lVert z_w-1\rVert_{L^2}\le\rho\big)
\ge\frac{(1-\rho)^2}{2}N^\gamma.
$$

The same lower bound holds for the relative entropy of any comparison distribution whose expected squared prediction error is at most $\rho^2$. Thus allowing a broad comparison distribution does not remove this obstruction when $\gamma>0$.

**Growing output scale also costs probability when a bounded amplitude is required.** For a centered Gaussian output of standard deviation $`s_N\to\infty`$, hitting a fixed bounded interval has probability $`O(1/s_N)`$ and hence a cost at least $`\log s_N-O(1)`$. The interval probability also tends to zero for Gaussian readout mixtures when their conditional variance diverges in probability; a quantitative rate requires quantitative concentration. Diverging unconditional variance alone is insufficient: rare large outputs can inflate variance while most prior mass remains at a useful scale.

**An order-one Gaussian-process limit has a different obstruction: target complexity.** Suppose the raw function prior converges to a centered Gaussian process (GP) $F$ on the Boolean cube, with average output variance at most $V>0$, and that the limiting law is invariant under coordinate permutations. For every parity $`\chi_S`$ on $k$ coordinates and every $0<\rho<1$,

$$
-\log\Pr\big(\lVert F-\chi_S\rVert_{L^2}\le\rho\big)
\ge\frac{(1-\rho)^2}{2V}\binom dk,
$$

where $L^2$ uses the uniform input distribution. The proof is a Fourier variance budget: the total variance of all parity coefficients is at most $V$, and the $\binom dk$ coefficients of a given degree have equal variance. Approximating a parity requires its coefficient to be close to one. When $V$ is bounded or grows at most polynomially in $d$, taking $k$ near $d/2$ gives an exponential log-prior cost, although parity has a small circuit and can be approximated by a shallow tanh teacher with polynomially bounded resources. Without permutation symmetry, a related argument still finds at least one hard parity. These are bounds on raw good-function mass, not posterior sample-complexity lower bounds.

Output variance of order one **does not by itself imply a GP**. There is a concrete independent-coordinate counterexample: the [Lévy fan-in prior](works-in-progress/agnostic-levy-fanin/paper.pdf) has finite variance of order `1/F` per coordinate at fan-in `F`, an order-one initialization output scale, and width-independent prior mass near small formulas. Its wide limit is non-Gaussian. Rare order-one weights persist as fan-in grows, so the usual Gaussian central-limit argument does not apply. The distributional shape changes with fan-in; this is not merely a different scaling of one fixed standardized law.

The supporting Gaussian analysis proves a restricted classification for one hidden tanh layer with independent Gaussian weights and power-law variance scalings. For that family, direct raw-prior certificates incur either a width cost or a nonpolynomial teacher-complexity cost. It does not classify every deep architecture, coordinate family, or scaling tuple.

**The distinction from the main learning theorems is essential.** Sign-only predictions are unchanged by positive output rescaling, and conditioning the prior on global margins changes the probabilities being compared. A common amplitude penalty can cancel between numerator and denominator. Our positive results use additional structure, including relative prior costs, posterior concentration, and compression ([Question 2](#2-can-we-bound-the-prior-probability-of-a-function)). A diverging raw log-prior penalty therefore does not contradict those theorems or prove that the actual learner needs more samples. For the Gaussian families covered by these obstructions, a successful width-independent, teacher-polynomial proof must use information beyond a direct raw-mass certificate.

<a id="23-which-original-open-problems-have-been-resolved-and-which-remain"></a>
<a id="46-which-original-open-problems-have-been-resolved-and-which-remain"></a>

## 38. Which original open problems have been resolved, and which remain?

**The original questions now have positive theorems, conditional obstructions, and remaining gaps.** The table distinguishes guarantees under a changed prior from those for the original learner, and proved lower bounds from complexity-theoretic implications. The directions come from [Dmitry and Kaarel's slides](https://kaarelh.github.io/ai/nnbayes-generalization.pdf), from which this collection started.

| Original direction | Current status |
|---|---|
| Improve the polynomial | **Partly resolved.** The [new original-support bounds](works-in-progress/entropy-metric-compression/paper.pdf) are $\widetilde O(C^4L^9)$ for every $\gamma\ge1$, $\widetilde O(C^4L^8)$ for $\gamma\ge7/4$, and the width–depth tradeoff $\widetilde O(\min\{C^4L^7,C^{9/2}L^6\})$ at stronger scales, including a positive scale ceiling common to all learner widths. [Question 23](#23-what-are-the-explicit-sample-complexity-polynomials-and-are-practical-sample-bounds-close) also gives literal $O(dC+LC^2)$ under a strong digital-population restriction. Quadratic width for the unchanged original restriction and near-description-length guarantees remain open. |
| Remove bad depth dependence | **Positive under robustness; conditionally impossible in full generality without it.** The robust prior gives one polynomial jointly in circuit width and depth ([Question 15](#15-what-robustness-condition-gives-polynomial-depth-dependence)); substantial target classes also have unrestricted positive bounds ([Questions 20](#20-without-a-robustness-restriction-which-targets-have-polynomial-learner-depth-bounds-above-mean-field) and [21](#21-without-a-robustness-restriction-what-depth-dependence-does-the-critical-gamma1-prior-have)). For the original Gaussian tanh prior, $\mathsf{P}/\mathrm{poly}\ne\mathsf{TC}^1$ rules out a universal width-independent polynomial jointly in teacher resources ([Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction)). An unconditional exponential lower bound for that Boolean model remains open. Such bounds are proved for continuous-output regression and for a Boolean model with mean-field variance prefactor above one ([Question 19](#19-is-exponential-depth-dependence-necessary-without-any-robustness-restriction)). |
| Lower-bound log prior mass | **Partly resolved.** The strong-prior rate is polynomially equivalent to bounded-weight network complexity; finite-variance target-mass bounds also exist ([Question 2](#2-can-we-bound-the-prior-probability-of-a-function)). Sharp absolute-mass formulas remain open. |
| Classify scaling regimes | **Partly resolved on a particular one-parameter line** ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)). The three positive learning regimes also extend to the non-Gaussian family in [Question 28](#28-do-independent-non-gaussian-weight-priors-give-the-same-results). General exponent tuples ([Question 12](#12-can-we-classify-all-tuples-of-layerwise-scaling-exponents)), mixed regimes, and non-Gaussian subcritical behavior remain open. |
| Out-of-distribution learning | **Proved for specified learners and input processes.** The unchanged Gaussian neural learner has polynomial total mistakes under adaptive switching among finitely many fixed input environments. Function-prior flattening preserves NN rankings and gives arbitrary-order bounds for a modified prior. Circuit Occam results distinguish deterministic, randomized, and majority selection. Genericity on realistic tasks remains open. Ordinary tanh and ReLU have superpolynomial arbitrary-order counterexamples at every sufficiently large width in the strong-prior limit ([Question 32](#32-why-expect-occam-learning-to-transfer-out-of-distribution)). |
| Online mistake bounds | **Proved for uniform inputs and structured distribution shifts.** All three positive tanh NNBayes regimes have polynomial expected and high-probability total mistake bounds under adaptive switching among finitely many fixed uniform-subset sources, independent of learner width. Circuit-induction converses are proved for specified rules; the original fixed-width neural polynomial converse remains open. Arbitrary-order polynomial guarantees fail for ordinary tanh and ReLU at all sufficiently large fixed widths in the strong-prior limit. See Questions [30](#30-can-we-bound-the-total-number-of-mistakes-during-online-learning) and [31](#31-does-making-few-mistakes-imply-that-the-target-has-a-small-circuit). |
| Other architectures | **Open here.** CNN weight sharing, recurrence, attention, normalization, and residual structure need their own prior and complexity accounting. |
| Gradient descent | A [structured Gaussian initialization](../gd-circuit-growth/gaussian-initialization/) gives a two-sided comparison to circuit size and $O(S\log(d+C+2))$ online hinge violations for a layered circuit with $S$ gates and width $C$. All parameters train, but the sufficient width is exponential and the useful detectors are already present. For ordinary IID Gaussian ReLU networks, [negative log initialization mass](../gd-circuit-growth/gaussian-margin/) bounds hinge violations and tracks kernel margins. With squared loss and neural tangent scaling, [an exponential lower bound for parity](../gd-circuit-growth/gaussian-parity/) applies to actual sign error at large finite width. These results leave open learning arbitrary small circuits in a conventional feature-learning regime. [Other architectures and initializations](../gd-circuit-growth/README.md). |

The [appendix audit](side-results/strong-prior-appendix-audit/paper.pdf) checks every appendix of the slides in turn. In particular, the original depth example is a capacity/proof obstruction rather than a sample lower bound; the scaling classification is not exhaustive; the kernel-to-classification inference needed repair; and some online-learning claims were false under their stated conventions. These qualifications are part of the current account, not claims silently inherited from the slides.

<a id="25-what-other-questions-matter-before-interpreting-this-as-an-explanation-of-practical-deep-learning"></a>
<a id="47-what-other-questions-matter-before-interpreting-this-as-an-explanation-of-practical-deep-learning"></a>

## 39. What other questions matter before interpreting this as an explanation of practical deep learning?

**Several gaps separate these theorems about exact Bayesian posteriors from practical deep learning.** The results in this FAQ concern exact Bayesian posteriors over neural networks, under specified priors, limits, and prediction rules. The largest missing links to practice are:

- **Finite width in the negative regimes.** The exponential parity results for the subcritical scalings $\gamma<1$ ([Question 8](#8-what-is-known-for-the-one-parameter-family-of-prior-scalings)) take $N\to\infty$ at fixed dimension, depth, and sample. They do not provide a useful width threshold uniform in growing dimension $d$, parity size $k$, and sample size $n$. The positive all-width theorems have a stronger finite-width quantifier.
- **Orders of limits.** Fixing width and shrinking variance, taking width first at a specified scaling, and growing dimension and width together can give different answers. Theorems should specify which is being taken.
- **Computational cost.** Exact posterior conditioning and sampling may be intractable. Polynomial sample complexity does not imply polynomial computation, and no theorem here identifies SGD's output law with that posterior. The conditional obstruction in [Question 22](#22-can-the-exponential-dependence-on-the-teachers-depth-be-removed-without-a-robustness-restriction) allows unlimited inference computation; it is a statistical limitation of the stated learner.
- **Noisy or misspecified data.** The strong-prior exact-interpolation theorem has resource-dependent noise tolerance. [Question 33](#33-do-the-good-generalization-results-survive-a-small-amount-of-label-noise) explains its scope; dimension-independent fixed-noise tolerance and broader misspecification remain open.
- **Typical data and architectures.** Uniform parity is a useful separation, not a model of all natural data. Which other targets are hard for the subcritical learners is a separate question ([Question 14](#14-for-gamma1-is-the-bad-sample-complexity-specific-to-parity)). Exact certificates establish specified properties of saved networks; they do not show that ordinary training usually produces those properties or establish a theorem for modern large-model training.
- **Prediction rules.** Gibbs draws, posterior majority, mean-score prediction, and confidence-threshold success are different losses ([Question 6](#6-what-changes-if-correctness-means-posterior-probability-above-12-rather-than-23)). A statement about one should not be relabeled as a statement about another.
- **Selection of examples.** Passive iid sample lower bounds need not hold for active learning, teaching sets, or adversarially selected informative inputs. They are also usually stated for each specified sample size, not on one common event for every prefix of an infinite stream.

<a id="26-how-much-of-this-is-formally-verified"></a>
<a id="48-how-much-of-this-is-formally-verified"></a>

## 40. How much of this is formally verified?

**The formal work covers central results in 22 of the 173 catalogued manuscripts.** These are the original five, the ten in the second batch, the conditional lower bound, two adversarial online lower bounds and four approximation papers. The [Paper-to-Lean review](verification/correspondence-2026-12-15.md) records exact qualifications, fixes and open gaps. The [theorem index](verification/paper-statements.tsv) lists statements in the sources, including those with no known formal counterpart.

Lean checks that a proof establishes its formal statement. To check whether the statement is the one in a paper, a reader also has to compare the definitions and quantifiers. An omitted output bias, for instance, can shrink the comparison class even when the proofs check and the printed widths agree. The [Lean overview](README.md#lean-verification) links the theorem files and dated records.

The completed work includes the original robust theorem's counted-width convention and small-width cases; the improved original-support paper's literal target-mass and sample-budget formulas, including its leading $16/\varepsilon$ factor, $C^6\log^{13}(2+C)$ rate and degree-46 envelope; actual continuous-regression posterior limits and listed classification consequences; the online theorem's recorded extensions; and the circuit converse's executable prefix coding. The [literal-budget record](lean/review/manuscript-literal-target-correspondence-2026-11-15.txt) documents the numerical correspondence.

The [conditional impossibility theorem](works-in-progress/conditional-nonpolynomial-learning/lean/ClosedConditionalImpossibility.lean) uses nonuniform $\mathsf{P}/\mathrm{poly}\ne\mathsf{TC}^1$ as its sole conjectural premise. Its actual Gaussian posterior ceiling and the required circuit constructions are proved. The current coverage includes the fixed-hard-family and arbitrary-confidence extensions. Its positive-scale learner is distinct from a separately defined zero-temperature limit.

**Coverage is specific to the theorem.** The later population, sequential-quantization and entropy-metric improvements, including the literal $C^2 L$ bound, have conventional proofs. The same applies to most of the approximation results in [Question 41](#41-can-nnbayes-compete-with-the-best-small-network-without-a-realizable-target), including the Lévy-prior and Gaussian depth papers. Experiments and interval calculations have separate checks.

The [verification guide](lean/VERIFICATION.md) identifies the theorem gates, source-build records and transitive axiom checks. Numerical interval certificates are not Lean proofs. Nor does a completed formalization constitute external peer review or verify every informal calculation in a manuscript.


## 41. Can NNBayes compete with the best small network without a realizable target?

**Yes, with an additive estimation error. There are results for the original Gaussian priors, and stronger rates for priors that favor continuous sparsity.** The true regression function need not be a small network; a small network need only approximate it well. Every learner below has one prescribed dense architecture. None places a prior over network sizes.

Write

$$
R(f)=\mathbb E(f(X)-Y)^2,\qquad
f_0(x)=\mathbb E[Y\mid X=x],\qquad
R_0=\mathbb E(Y-f_0(X))^2.
$$

Then $R(g)=R_0+A(g)$, where $A(g)=\mathbb E(g-f_0)^2$ is approximation error. Below, $C,h$ denote comparison width and hidden depth, and $N,H$ denote learner width and hidden depth. Probability and expectation statements concern IID training samples from the test distribution.

**The original Gaussian priors already give a qualified version of the conjecture.** The [Gaussian raw width-only theorem](works-in-progress/agnostic-gaussian-raw-width-only/paper.pdf) retains the independent Gaussian weights at every mean-field-or-stronger scale. At fixed teacher depth and a suitable fixed learner depth, there are explicit positive exponents $u,v$ such that, with high probability,

$$
R(\widehat f_S)\le
\inf_{\substack{g\text{ is a ReLU network of depth }h\\
\operatorname{width}(g)\le n^u}} R(g)
+\widetilde O(n^{-v}).
$$

This holds simultaneously at every $N\ge n$ and every finite $\gamma\ge1$, including mean field. Teacher coefficients are unrestricted. The learner has tanh hidden activations, uses all observations, and keeps its raw output in both the likelihood and posterior mean. Its likelihood variance is selected by an explicit evidence criterion and scales with the weight prior; it is not a claim for a fixed observation variance. Labels may be marginally sub-Gaussian. Inputs may have any law on the Boolean cube, or satisfy the continuous density/slab conditions, including sphere inputs. Learner depth remains fixed as $n$ grows; the polynomial is poor, especially on continuous domains. The Boolean finite-sample bound is polynomial jointly in $d$ and $C$ at fixed depths.

The likelihood scaling matters even for very simple targets. For the tanh model without a separate output bias, take one input point with label one. Conditional on the hidden weights, the prior output variance is at most $\nu/N$. At a fixed Gaussian observation variance $\sigma^2$, the posterior mean after $n$ examples is therefore at most $n\nu/(\sigma^2N+n\nu)$. It tends to zero when $N/n$ grows, although a width-one network represents the constant target. Width-uniform learning cannot simply retain a fixed observation variance under this prior scaling.

For the shallow Gaussian results below, $\lambda$ is defined by the posterior density proportional to $\exp[-N\widehat R/(2\nu\lambda)]$ times the prior. Here $\widehat R$ is mean training squared loss and $0<\nu\le1$ is the Gaussian scale prefactor. The physical observation variance is $n\lambda\nu/N$.

**For shallow tanh networks, a simpler polynomial works under any input law.** Let the comparison class contain all width-$C$ networks with coefficients bounded by $B$, with no output cap. Assume only $\mathbb E Y^2\le M_2<\infty$. With probability at least $1-\delta$, the original Gaussian raw learner has risk at most the best comparison risk plus

$$
\widetilde O\!\left(
\sqrt{\frac{(M_2+1)(d+1)\,[C^2B^2+(d+1)^2B^2]}{n\delta}}
\right).
$$

The input law can be arbitrary on the cube. This covers tanh, sigmoid, and hardtanh at every mean-field-or-stronger scale, **at every learner width $N\ge C$**. At fixed $d,B,M_2,\delta$, the sample count is $\widetilde O(C^2\varepsilon^{-2})$. The exact resource uses the average squared incoming-row norm and $C\sum_i c_i^2$, where $c_i$ are the teacher's readout coefficients. It can be smaller than the displayed coefficient-cap bound. The theorem controls posterior-average risk and hence ordinary posterior-mean risk. This finite-variance theorem is a confidence guarantee, not a claim about expected risk over training samples. A separate sub-Gaussian-label theorem gives logarithmic confidence dependence and expected-risk bounds at its stated larger-width threshold.

For a concrete growing-class version, fix $d,B$, take any $N\ge\lfloor n^{1/4}\rfloor$ and the likelihood schedule $\lambda=n^{-3/4}$, and compare with all coefficient-capped teachers of width at most $n^{1/4}$. Then

$$
R(\widehat f_S)\le\inf_g R(g)+\widetilde O(n^{-1/4})
$$

at any fixed confidence, assuming only a finite second label moment. The schedule uses sample size without knowing that moment or the teacher. These results retain coefficient control; they do not replace the coefficient-free theorem above. Any constant neuron used for an output bias is counted in the teacher width.

**A ReLU learner also has an arbitrary-input-law guarantee.** Define the scaled path variation of a shallow comparison network by

$$
P_g=\sqrt d\sum_j |v_j|\sqrt{\|a_j\|_2^2+b_j^2}.
$$

The original Gaussian ReLU learner, at every mean-field-or-stronger scale and **every width that can contain the comparison**, has a leading-coefficient-one confidence oracle with remainder

$$
\widetilde O_{M_2,\delta}\!\left[
(n^{-1/2}+d/n)(P_g+d)\right].
$$

Only $\mathbb E Y^2\le M_2<\infty$ is required, and the input law can be arbitrary on the cube. The subscript indicates dependence on the label moment and confidence; those are held fixed in this display. For width $C$ and entrywise coefficient cap $B$, one has $P_g\le2d(C+1)B^2$. Every $N\ge C+1$ works, or $N\ge C$ when the teacher has no output bias. Thus the fixed-$d,B,M_2,\delta$ sample count is again $\widetilde O(C^2\varepsilon^{-2})$. A deterministic likelihood schedule depends on the declared moment and confidence, but not on the teacher's width, coefficients, or risk. Another schedule, using only $n,d$, eventually works for every fixed finite-variance label law: it competes with width-$n^{1/4}$, coefficient-capped teachers at gap $\widetilde O(n^{-1/4})$, already for every $N\ge\lfloor n^{1/4}\rfloor+1$. Its onset may depend on the unknown label law. The actual observations, likelihood outputs, and returned predictions are all untruncated.

The proof places a Gaussian comparison distribution around an energy-balanced implementation of the teacher. Gaussian relative entropy controls posterior energy, while a joint bound on empirical loss and energy controls the raw squared-loss process. This works without an input-density assumption or a minimum width proportional to sample size. Under marginally sub-Gaussian labels, a separate calibration gives logarithmic confidence dependence and an **expected-risk** oracle with the same polynomial rates, also at every eligible width. Under only a finite second moment, the claim remains a confidence guarantee. The [geometry companion](works-in-progress/agnostic-relu-path-geometry/paper.pdf) explains the relation to convex path-penalized regression and why bounded training labels alone do not ensure bounded posterior predictions on unseen inputs.

The calibrated shallow Gaussian learners are also universally risk-consistent **in probability** on a compact cube: for every fixed input law and label distribution with a finite second moment, their risk approaches the Bayes risk along any prescribed width sequence $N_n\to\infty$, however slowly. Use the tanh schedule above or the paper's eventual ReLU schedule. This follows by comparing with successively accurate finite neural approximations. It supplies no uniform rate for arbitrary regression functions, and it does not turn the finite-variance confidence theorem into an expected-risk theorem.

**A better rate is available in one input dimension.** Suppose the input density on an interval is bounded above and away from zero. For a declared comparison-width budget $1\le C\le n$, a shallow ReLU learner with the original independent Gaussian prior satisfies, at every $N\ge n$,

$$
R(\widehat f_S)\le
\inf_{g\in\mathcal G_{C,1}}R(g)
+\widetilde O\!\left(
(C+1)^{4/7}n^{-4/7}+(C+1)^{4/5}n^{-3/5}\right).
$$

The guarantee holds with high probability, simultaneously over eligible widths and mean-field-or-stronger scales. Comparison coefficients are unrestricted, and labels may be marginally sub-Gaussian. A sufficient sample count for additive error $\varepsilon$ is

$$
\widetilde O\!\left(
C\varepsilon^{-7/4}+C^{4/3}\varepsilon^{-5/3}\right).
$$

This likelihood schedule uses a declared comparison-width budget. A schedule independent of $C$ gives $\widetilde O(Cn^{-4/7})$; other prescribed schedules give a vanishing power-rate gap for any fixed comparison-width exponent below $3/4$. The proof compresses a midpoint's predictions on the training sample into at most $n$ neurons and uses that construction in the Gaussian variational comparison. The learner itself remains the full Bayesian posterior.

At smaller widths, the same paper retains an oracle with remainder $\widetilde O(C^{2/5}n^{-3/10})$ for every $N\ge6C+6$. Triangular-wave targets show sharpness of the width exponents for the paper's named universal likelihood schedules; they do not rule out better schedules. With only an upper density bound, a weaker $C n^{-1/4}$ estimate remains available.

**Shallow tanh networks also have a sharp oracle, with different comparison assumptions.** On the same one-dimensional input distributions, let the teacher have width $C$, coefficients bounded by $B$, and output bounded by one. For fixed $B$, the original Gaussian raw learner has high-probability excess over the teacher's risk at most

$$
\widetilde O\!\left(C^{4/5}n^{-4/5}+C^{4/3}/n\right).
$$

The learner must satisfy the explicit threshold $N\lambda\ge c$; the schedule is chosen from the teacher-resource bound. A sufficient sample count is $\widetilde O(C\varepsilon^{-5/4}+C^{4/3}\varepsilon^{-1})$. The theorem covers every mean-field-or-stronger scale; unlike the ReLU comparison above, it retains the teacher's coefficient and output bounds. Its proof replaces a random subset of posterior neurons by independent comparison neurons. Product-prior entropy and the squared-loss midpoint identity preserve a positive penalty on disagreement. A marginally sub-Gaussian label extension uses a rescaled version of the width threshold. Related bounded activations, including sigmoid and hardtanh, are also covered.

The following different priors give substantially better rates and depth dependence.

**Can a fully raw learner attain a nearly $1/n$ oracle remainder?** Yes, with a different, very light-tailed readout prior. Give each hidden neuron a gamma gate shared by its outgoing weights, with independent Student factors, and take

$$
v_j=P_j\operatorname{arsinh}(G_j),\qquad
G_j\sim N(0,1),\qquad
P\sim\operatorname{Dirichlet}(\kappa/N,\ldots,\kappa/N),
$$

and use an independent $\operatorname{arsinh}(G_0)$ output bias. This prior still has full support on the dense network's weights. It is fixed independently of sample size; the likelihood uses the unbounded raw output, and prediction is the ordinary raw posterior mean. The scalar law $\operatorname{arsinh}(G)$ is a standard sinh-normal distribution; using its unusually light tails as a neural-network readout prior is a substantive modeling choice. The argument also works for a class of two-sided doubly exponential tails, rather than depending on this one transformation.

With $T_n\asymp\log^2 n$, a comparison implementation with bounded readout variation has expected remainder $\widetilde O(K/n)$. The digital compiler gives coefficient-free comparisons with arbitrary real-weight ReLU networks. For a numerical compiler exponent $b$, at fixed $d,h$, on the same Boolean and regular continuous domains,

$$
\mathbb E_S R(\widehat f_S)
\le \inf_{g\in\mathcal G_{C,h}}R(g)
+\widetilde O\!\left(\frac{C^{2bh}+H}{n}\right)
+\frac{\exp(O(\sqrt{\log n}))}{n}.
$$

Here $\mathcal G_{C,h}$ is the raw ReLU class with width at most $C$ and hidden depth $h$, and labels need only a marginal sub-Gaussian envelope. The final term is $n^{-1+o(1)}$, not a logarithmic factor; it can be omitted when the conditional mean is bounded by one. In particular, $C_n=n^{1/(4bh)}$, $H\le\sqrt n$ and every prescribed $N\ge n$ give an expected gap $\widetilde O(n^{-1/2})$. Boolean inputs permit fixed learner depth; the continuous compiler still needs $H\ge c\log n$. A separate deterministic choice $T_n\asymp n^{1/4}\log^2 n$ gives a high-probability version at the same growing comparison width and learner-depth range: raw posterior-average risk, and hence raw posterior-mean risk, is at most the best comparison risk plus $\widetilde O(n^{-1/4})$. The confidence can be polynomially high in $n$. Its event is for each prescribed architecture, with constants independent of learner width. The expectation result and confidence result use different likelihood schedules.

**A bounded final hidden layer gives a simpler joint polynomial.** There is also an architecture variant that avoids the coefficient-free compiler. Let a depth-$h$, width-$C$ comparison network have coefficient cap $B$ and any fixed globally Lipschitz hidden activation, including ReLU, GELU or tanh. Add one final hidden layer using hardtanh or ReLU6 before the unbounded raw readout. A comparison implementation can then compute a clipped version of the teacher using one active neuron in that layer. The actual dense learner still has unrestricted weights and an unbounded output.

With the continuous neuron-gate prior and sinh-normal readout, the expected estimation remainder is nearly

$$
\frac{[(d+1)C+hC^2]\,[h\log((d+C+2)(B+2))+\log n]}{n},
$$

plus the same $n^{-1+o(1)}$ term for general marginally sub-Gaussian labels. The latter term is unnecessary for a bounded conditional mean. This holds for **any input law on the cube**, every $N\ge C$, and learner depth $h+1$. It is polynomial jointly in teacher width and depth, with logarithmic coefficient dependence. The extra bounded hidden layer and changed weight prior are part of the theorem; it is neither a pure-ReLU architecture result nor a coefficient-free bound over arbitrary input laws. The same architecture with a normalized Gaussian readout gives a slower nearly $K/\sqrt n$ oracle.

**A normalized Gaussian readout gives another raw-output theorem.** The [same paper](works-in-progress/agnostic-raw-width-only/paper.pdf) also studies Gaussian readout factors, which have heavier tails and a different statistical rate. At fixed input dimension and teacher depth $h$, there is a numerical exponent $b$ such that, with

$$
C_n=\left\lfloor n^{1/(8bh)}\right\rfloor,
\qquad H\le n^{1/4},\qquad N\ge n,
$$

the learner satisfies

$$
\mathbb E_S R(\widehat f_S)
\le\inf_{\substack{g\text{ is a ReLU network}\\
\operatorname{width}(g)\le C_n,\ \operatorname{depth}(g)=h}}R(g)
+\widetilde O(n^{-1/4}).
$$

Teacher coefficients and raw output magnitudes are unrestricted. Labels have a known marginal sub-Gaussian envelope. Inputs may be Boolean, or satisfy quantitative slab anticoncentration on a compact domain; this includes uniform sphere inputs and bounded densities relative to sphere surface measure. On Boolean inputs, learner depth can be fixed at a sufficiently large multiple of $h$. The continuous-input construction requires $H\ge c\log n$, with the stated fixed-resource dependence of $c$. The polynomial degrees are conservative.

This learner has tanh hidden activations, a raw affine readout, a Gaussian likelihood with denominator $T_n=t_0\sqrt n$ in $\exp(-\sum_i(z_w(X_i)-Y_i)^2/T_n)$, and prediction equal to the **ordinary raw posterior mean trained on all observations**. Thus the observation variance is $T_n/2$. No output clipping, holdout, or selected checkpoint is part of this learner.

**What changes in this prior?** Keep the same hidden gamma gates and Student factors, and use the readout

$$
(P_1,\ldots,P_N)\sim\operatorname{Dirichlet}(\kappa/N,\ldots,\kappa/N),
\qquad v_j=\sqrt{P_j}\,G_j,
$$

with independent Gaussian $G_j$ and a Gaussian output bias. This allocates a fixed conditional variance budget among readout coordinates. Weights and outputs still have unbounded support. The prior is fixed once the architecture is prescribed, independently of sample size. It is a hierarchical shrinkage prior: outgoing weights are dependent, and it is a substantive change from independent Gaussian coordinates.

The [underlying theorem](works-in-progress/agnostic-raw-priors/paper.pdf) compares directly with a same-depth tanh teacher at every $N\ge C$. Its expected remainder is $\widetilde O(K(g)/\sqrt n)$, where, writing $B$ for a teacher coefficient cap and $V$ for its readout absolute-weight sum including the bias, one may take a resource of the form

$$
K(g)\lesssim [(d+1)C+HC^2]
 [H\log((d+C+2)(B+2))+\log(Hn+2)]+V^2.
$$

There is no exponential depth factor. The coefficient-free theorem compiles arbitrary ReLU comparisons into bounded raw tanh computations. On continuous inputs it first converts coordinates into binary digits, which costs logarithmic depth and avoids putting a separate neuron in every small grid box. Restoring digital gates make extra learner depth cost nearly linearly.

**Can the likelihood variance be fixed?** Yes in the noisy-realizable case. If a bounded regression function is represented by a small comparison network and the noise is conditionally sub-Gaussian, the same raw learner at a sufficiently large **fixed** Gaussian likelihood variance has nearly $K^2/n$ excess risk. Both expectation and high-probability bounds are proved, including a bound on posterior-average risk and hence on the raw posterior mean. The coefficient-free companion extends this to bounded regression functions represented by arbitrary-coefficient ReLU networks on the stated input domains.

If the noise is exactly Gaussian with known variance, a further theorem uses **that exact observation variance**, rather than an inflated one. It gives high-probability and expected raw posterior-average risk bounds that are polynomial jointly in teacher resources and depth and independent of learner width. The conservative fixed-depth resource powers are $K^4/n$ for Student hidden factors and $K^3/n$ for Gaussian hidden factors, up to logarithms. The proof combines prior mass near the teacher, a finite approximation dictionary for typical prior draws, and Gaussian tests. It is a realizable result, not a fixed-variance agnostic oracle.

With a bounded conditional mean and conditionally sub-Gaussian noise, a separate calibrated theorem for genuinely approximate comparisons gives

$$
\mathbb E_S R(\widehat f_S)
\le R(g)+\widetilde O\!\left(
\frac{K^2}{n}+K\sqrt{\frac{A_0}{n}}\right),
$$

when $A(g)\le A_0$ and the learner is supplied with declared complexity and approximation-error budgets. The irreducible noise floor is excluded from $A_0$. The corresponding temperature is of order $K+\sqrt{nA_0}$, with noise and logarithmic terms. This is not a claim that the fixed-variance learner automatically adapts to an unknown approximation error. The general all-data theorem above uses the predetermined $\sqrt n$ schedule.

**Other raw-output priors.** A factor density proportional to $\exp(-|G|^p)$ and weights $P_j^{1-1/p}G_j$ give rate $n^{-p/(p+2)}$ for each fixed $p>1$, with a comparison penalty containing the $p$th power of readout variation. At the other endpoint, a hard readout-variation cap gives a nearly $K/n$ raw oracle at fixed likelihood variance, but restricts prior support. These are separate alternatives to the full-support inverse-hyperbolic-sine readout.

Independent variance-gamma weight coordinates give a raw $n^{-1/3}$ theorem with formula-based comparison complexity. A mixed independent prior—heavy-tailed hidden coordinates and a variance-gamma readout—can preserve shared computations instead, paying a $\log N$ factor. Its digital compiler gives a raw width-only oracle at polynomial learner widths, and a fixed-variance noisy-realizable bound of nearly $K^3/n$. That estimate is not uniform over arbitrarily large learner widths.

**What if labels only have a finite second moment?** The normalized-Gaussian-readout prior still admits a slower raw-output oracle. The [raw width-only companion](works-in-progress/agnostic-raw-width-only/paper.pdf) uses $T_S=n^{5/6}(1+n^{-1}\sum_iY_i^2)$ and compares against arbitrary-coefficient ReLU width $n^{1/(24bh)}$ with remainder $\widetilde O((1+\mathbb E Y^2)n^{-1/12})$ plus $\mathbb E[Y^2\mathbf1_{\lbrace |Y|>n^{1/24}\rbrace}]$. Here $N\ge n$, $H\le n^{1/36}$, and the continuous case still requires logarithmic depth. Both terms tend to zero whenever $\mathbb E Y^2<\infty$. Only the proof truncates comparison outputs; observations and actual predictions remain unmodified. The likelihood calibration uses the empirical label second moment.

**A faster bounded-output alternative with independent coordinates.** The [Lévy width-only paper](works-in-progress/agnostic-levy-width-only/paper.pdf) uses a bounded output inside the Gaussian likelihood. With a bounded conditional mean and conditionally sub-Gaussian noise, its all-data final posterior mean obeys, on Boolean inputs,

$$
\mathbb E_S R(\widehat f_S)
\le\inf_{\operatorname{width}(g)\le C}R(g)
+\widetilde O\!\left(
\frac{(1+\sigma^2)[C^2(d+1)^2+H]}{n}\right),
\qquad N\ge C+1,
$$

for shallow ReLU comparison functions with bounded final output and arbitrary real coefficients. There is a continuous-input version with explicit slab-regularity parameters. In one input dimension, and for an unknown single-index spline $g(x)=q(u\cdot x)$, the width factor improves to linear in $C$, with a constant-factor width allowance. Extra learner depth has an additive, nearly linear cost.

For each fan-in $F$, a weight is an independent time-$1/F$ increment of a symmetric Lévy process. One example has jump intensity proportional to $du/[|u|(1+|u|)^p]$, $p>2$. Every coordinate is atomless, has full support and finite variance; most weights are tiny, with rare larger weights. The law changes shape with fan-in, rather than rescaling one fixed standardized variable. The network is dense almost surely. Poisson jumps describe scalar coordinate distributions, not a random choice of architecture.

**Only a finite second label moment is also enough.** Put $C_n=M_n= n^{1/8}$, rounding width down. With every prescribed $N\ge C_n+1$ and $1\le H\le n^{1/4}$, use likelihood mean $M_n\operatorname{clip}_{[-1,1]}(z_w(x))$ and observation variance $128n^{1/4}$. This external output factor is part of the learner. On Boolean or slab-regular continuous inputs,

$$
\mathbb E_S R(\widehat f_S)
\le\inf_{\substack{g\text{ has one ReLU hidden layer}\\
\operatorname{width}(g)\le C_n}}R(g)
+O(n^{-1/2}\log^2 n)
+5\mathbb E[Y^2\mathbf1_{\{|Y|>n^{1/8}\}}].
$$

Here the teachers have raw outputs and arbitrary coefficients, and observed labels are unchanged. The tail term tends to zero under only $\mathbb E Y^2<\infty$, without a conditional noise model. The same prior also gives universal squared-risk consistency on any compact input law at every prescribed width sequence tending to infinity, under the stated depth and output-range schedules. That consistency result does not give a uniform width-only rate on arbitrary input distributions.

**How do deeper comparisons and shared computations enter?** The [independent-coordinate theorem](works-in-progress/agnostic-levy-fanin/paper.pdf) works for every globally Lipschitz activation, including nonzero values at zero. Its complexity is polynomial jointly in formula size, depth and input dimension, and logarithmic in coefficient magnitude. A formula counts each use of an intermediate computation separately. Unrolling a dense width-$C$, depth-$h$ network can cost $\sum_{j=1}^hC^j$, so this is polynomial in width at fixed depth, not jointly polynomial in arbitrary shared circuit size and depth.

The [shared-circuit companion](works-in-progress/agnostic-levy-shared-circuits/paper.pdf) avoids unrolling by paying an additional $(E-V)\log N$ for a graph with $V$ hidden vertices and $E$ internal/readout edges. It gives joint-polynomial circuit/depth guarantees at polynomial learner widths. The [neuron-gated prior](works-in-progress/agnostic-neuron-gates/paper.pdf) instead removes that learner-width cost, by sharing a continuous gate across all outgoing edges of a neuron. With a bounded output likelihood it gives a nearly $K/n$ remainder, with $K$ polynomial jointly in shared circuit size and depth. Both papers also give actual function-prior statements, beyond learning upper bounds.

For arbitrary-coefficient, fixed-depth ReLU teachers, the independent Lévy paper gives a fixed-likelihood width-$\operatorname{poly}(n)$ oracle at every $N\ge n$. A separate deterministic all-data schedule covers intermediate polynomial widths; its existence construction may use an extremely small, nonexplicit likelihood variance. Formula-shaped ReLU teachers with biases only in the first layer admit a stronger same-width, joint-polynomial width/depth comparison. These qualifications matter when comparing results.

**Expectation and high probability are different.** The unrestricted bounded-output priors give coefficient exactly one on comparison risk in expectation. Their high-probability bounds have the form

$$
R(\widehat f_S)\le R_0+(1+\eta)A(g)
+\widetilde O\left(
\frac{(1+\sigma^2)[K(g)+\log(1/\delta)]}{\eta n}\right).
$$

The factor $1+\eta$ applies only to approximation error. A [different, readout-restricted prior](works-in-progress/agnostic-sharp-high-probability/paper.pdf) gives a coefficient-one high-probability oracle for shallow tanh teachers with readout absolute-weight sum at most one. Its remainder is nearly $C(d+1)\log(B+2)/n$ when $N\ge\max(8C,\sqrt n)$; a slower guarantee holds at every $N\ge C$. Incoming coefficient caps can be removed under the stated input regularity. A [deep row-restricted extension](works-in-progress/agnostic-deep-sharp-high-probability/paper.pdf) retains finite-width midpoint and sharing costs. Neither is a sharp high-probability theorem for the unrestricted priors.

**What survives for the original Gaussian priors?** Raw-output oracle bounds hold at every finite mean-field-or-stronger scale, every width above comparison width, and every fixed globally Lipschitz activation. The likelihood variance is calibrated with the weight prior; the weight prior itself is unchanged. Comparison resources generally include both width and a coefficient cap. Suppressing logarithms and fixing the remaining resources gives:

| Setting | Positive comparison risk | Zero comparison risk |
|---|---|---|
| Shallow tanh or ReLU, every $\gamma\ge1$ | $n^{-1/2}$ | $n^{-1}$ |
| Tanh, $H\ge2$, every $\gamma\ge2$ | $n^{-1/H}$ | $n^{-1}$ |
| Bounded smooth activations, every $\gamma\ge1$ | $n^{-1/v_H}$ | $n^{-1/(2H)}$ |
| General Lipschitz activations, every $\gamma\ge1$ | $n^{-1/[2H(H+1)]}$ | $n^{-1/(2H)}$ |

Here $v_H=\max(4H,H^2+2H-2)$ in the smooth row, and the last two rows assume $H\ge2$. Thus the smooth mean-field exponents are $1/8,1/13,1/22$ at hidden depths two, three and four. Input dimension enters polynomially in these two rows. See [adaptive calibration](works-in-progress/agnostic-adaptive-calibration/paper.pdf), [smooth activations](works-in-progress/agnostic-smooth-activations/paper.pdf), and [the common Lipschitz argument](works-in-progress/agnostic-common-activations/paper.pdf). A shallow ReLU refinement counts path variation $P$ and gives sufficient samples $\widetilde O((P^2+d)(R(g)/\varepsilon^2+1/\varepsilon))$.

The [raw Gaussian width-only theorem](works-in-progress/agnostic-gaussian-raw-width-only/paper.pdf) removes coefficient caps by compiling comparisons into bounded **raw** tanh functions and then applying this raw-posterior analysis. The earlier [Boolean](works-in-progress/agnostic-width-only-boolean/paper.pdf) and [regular-domain](works-in-progress/agnostic-width-only-regular/paper.pdf) treatments use their own bounded-output conventions. An unrestricted width-only theorem on every possible input law does not follow: arbitrarily close inputs and huge coefficients can defeat it. The [temperature-obstruction paper](works-in-progress/agnostic-temperature-obstruction/paper.pdf) gives noisy laws on which every Gaussian likelihood temperature fails.

**How much does Gaussian learner depth cost?** For a shallow tanh teacher of width $C$ and fixed coefficient cap, the [depth upper bound](works-in-progress/agnostic-shallow-depth/paper.pdf) gives, at fixed input dimension, accuracy and confidence,

$$
\operatorname{poly}(C)\exp\!\left(O(\sqrt H+(1-Ns)H)\right)
$$

samples at every $H\ge1$, $N\ge C$, and $0<s\le1/N$. It uses raw outputs throughout and allows sub-Gaussian observations. Extensions cover fixed smooth strongly log-concave coordinate laws and finite Gaussian mixtures with common positive component variance. At canonical mean field, $Ns=1$, the depth factor is subexponential; a fixed gap below one makes it exponential.

The [lower bound](works-in-progress/agnostic-all-scale-depth-obstruction/paper.pdf) gives one noisy law requiring $\exp(\Omega(\sqrt H+\Delta H))$ samples uniformly over $0<Ns\le1-\Delta$ and every likelihood temperature, at sufficiently large finite widths polynomial in the sample count. Constants are uniform in $0\le\Delta<1$. This identifies a crossover at $\Delta\asymp H^{-1/2}$. The target is shallow and small, but the lower construction increases input dimension with depth. It is not a matching fixed-dimension lower bound and is separate from the noiseless Boolean-depth question.

**What are the main limits?** Changing the prior or prediction rule can matter decisively. An [explicit Student-prior tanh example](works-in-progress/agnostic-raw-heavy-tail-obstruction/paper.pdf) has raw posterior-mean risk at least a constant times $n^{1/3}$ with constant probability and in expectation, while the zero comparator's risk is at most $n^{-1/3}$. This uses sample-size-dependent input laws with a fixed prior and likelihood variance. Even a comparison law with KL $O(\log n)$ is insufficient there. Thus bounded-output proofs cannot simply be relabeled as raw-prediction theorems. For the original Gaussian priors, a [soft internal-gain penalty](works-in-progress/agnostic-soft-gain-priors/paper.pdf) improves joint width–depth rates, but reweights the prior and counts stable implementation resources; it is not an unconditional bound for arbitrary small circuits.

Lean developments cover the main results on [adaptive calibration](works-in-progress/agnostic-adaptive-calibration/), [the sharp ReLU threshold](works-in-progress/agnostic-relu-sharp/), [Gaussian width-only comparison](works-in-progress/agnostic-gaussian-raw-width-only/) and [raw width-only comparison](works-in-progress/agnostic-raw-width-only/). The [statement review](verification/correspondence-2026-12-15.md) records which auxiliary claims are covered. The remaining approximation results here have conventional proofs. These guarantees concern the predictions obtained by exact Bayesian inference.
