# Smooth-loss covering dependency

Earlier drafts of the ReLU upper bounds, the abstract adaptive oracle,
and parts of the Gaussian width-only analysis invoked the smooth-loss bound of Srebro,
Sridharan, and Tewari. Proposition 7 in the extended proof bounds the
radius-one-half empirical supremum-norm covering number of a class
with values in `{0, 1, 2}` by `1 + 2n` when its scale-two
fat-shattering dimension is one.
[Optimistic Rates for Learning with a Smooth Loss, Proposition 7](https://arxiv.org/pdf/1009.3896)

Encode a partial binary class by taking its specified zero and one
labels to zero and two, and its unspecified label to one. At
fat-shattering scale two, the two required outcomes force every
threshold to be one. Consequently, the ternary class shatters
exactly the sets shattered by the partial binary class. Each
radius-one-half cover center decodes to a binary function by
thresholding at one. The decoded function agrees with every
specified value of each partial concept covered by that center.
Lean checks both reductions in `AgnosticTernaryCover.lean`.

Alon, Hanneke, Holzman, and Moran construct partial classes of VC
dimension one whose smallest disambiguation grows superpolynomially
in the domain size. The two reductions therefore give a
counterexample to the covering proposition.
[A Theory of PAC Learnability of Partial Concept Classes, Theorem 12 in the proceedings PDF](https://web.ics.purdue.edu/~hanneke/docs/2021/A_Theory_of_PAC_Learnability_of_Partial_Concept_Classes.pdf)

The counterexample identifies a proof gap in the cited smooth-loss
argument. The replacement uses a separated packing bound with a
second logarithm in its entropy estimate and chains the paired
square losses on localized empirical classes. Lean checks the
resulting IID concentration for separable parameter classes in
`AgnosticUniformSquareLoss.lean`.

For the sharp ReLU paper, `relu_sharp_strong_upper` and
`relu_sharp_finite_upper` check the full sample events, posterior
bounds, and clipping conventions using the corrected quantitative
calibration. The capacity term in that calibration grows as
`log²(2n)/sqrt(n)`. The strict polynomial thresholds and the
rates up to logarithms use the same powers of sample size.
The ReLU mixture failure proof is independent of this dependency.

The Gaussian width-only manuscript now uses the same checked
relative square-loss result at zero labels. The ridge-hull and
unit-path-ball applications retain their fourth-power logarithmic
statistical scales. See the relative squared-norm deviation lemma
and its applications in the [Gaussian manuscript](../../works-in-progress/agnostic-gaussian-raw-width-only/source/all-d-midpoint.tex).
