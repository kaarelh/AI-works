# Two sample thresholds for a tree learned in one gradient step

[Paper](paper.pdf) · [Theorem and setup](source/paper.tex) · [Thresholds](source/limits.tex) · [Voting with uncertain answers](source/transfer.tex) · [Joint tail estimates](source/rare.tex) · [Root error](source/global.tex) · [All sample sizes and noise](source/all.tex)

**One gradient step has different sample thresholds for vanishing test error and for correct signs on every input.** This paper computes both limiting curves for the network in [One gradient step learns a tree of votes](../one-step-tree/README.md) when the upper gates are signed majorities. Its sign error formulas hold at every positive sample size, with independent training label flips allowed, for any spatial arrangement of the bottom gates.

Apply arbitrary unknown odd gates to disjoint triples of independent uniform signs. Above them take $H$ levels of signed majorities of fixed odd arity $q \ge 3$. The learner knows the grouping and receives only the final labels. The tanh network uses independent Gaussian matrices, widening layers toward the input and one small initial scale. A single ordinary step on empirical squared loss uses rate $1/m$ on every entry. The results hold for all sufficiently large polynomial widths and also for hard tanh.

## Homogeneous trees

Let $\rho$ be the probability of a tie among $q-1$ independent fair votes, and let $n$ be the number of examples. Allow a fixed independent label flip probability $0\le\epsilon<1/2$, measuring test errors against the clean teacher. With bottom gates all of the same kind, a constant $I>0$ depends only on the activation and gate kind. The two transitions have bounded windows in $I n(1-2\epsilon)^2\rho^{2H}$ centered at

| Criterion | Center |
| --- | --- |
| Vanishing test error | $H\log(q\rho)-\frac12\log H$ |
| Correct signs on the whole cube | $H\log q-\frac12\log H$ |

Below the first window by a diverging amount, test sign error tends to one half. MSE tends to two there when $n/(q\rho)^{2H}\to\infty$. Between the windows, at diverging distance from each, both test errors vanish but some inputs are still wrong with high probability. Above the second window by a diverging amount, the step predicts all signs correctly with high probability. The [corollary](source/limits.tex) gives the exact limiting curves inside the windows.

## Mixing gates

At every majority choose a random subset of children, with probabilities the squared Fourier coefficients of majority. Starting at the root, iterate through the selected children. Test error depends on the local failure probabilities at the sites this branching process reaches. Whole-cube success depends on all sites.

For example, put parities at a vanishing fraction of the bottom sites and use a single input elsewhere. At a suitable sample size, clustering all the parities in one subtree gives limiting test sign error zero. Spreading the same number evenly through the tree gives limiting test sign error one half.

## What any algorithm needs

The sharp thresholds concern the specified one-step procedure. A separate [lower bound](source/all.tex) applies to any learner when the bottom signs are hidden and chosen uniformly. With $n=o(d)$ and $d=3q^H$, no fixed advantage over guessing is possible with high probability, even if the local gates before those sign changes are known. For the gradient step, sign symmetry extends this small-sample bound to every fixed teacher.

## Reproduction

Run `bash build.sh` with pdfLaTeX. Run `python3 verification/check.py` with Python 3 and NumPy and compare with [recorded output](verification/check.txt). The [checks](verification/check.py) evaluate the local constants, clean and noisy shared-label moments, overlaps between sign orientations, Fourier branching identities, ambiguity bound and example of gate placement. They use numerical quadrature for the activation kernels. They do not simulate training at the theorem's width thresholds. There is no Lean formalization.
