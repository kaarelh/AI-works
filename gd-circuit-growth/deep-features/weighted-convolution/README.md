# Recovering the hidden weights of a voting circuit by gradient descent

[Paper](paper.pdf) · [Theorem and model](source/paper.tex) · [Weighted votes](source/slice.tex) · [Hidden teaching signals](source/signal.tex) · [Finite samples and widths](source/finite.tex) · [Training dynamics](source/motion.tex) · [Strict descent](source/descent.tex) · [Tangent lower bound](source/tangent.tex)

**An ordinary squared loss on the final answer suffices to learn the intermediate bits and recover the hidden vote weights exactly.** The target applies arbitrary odd rules to disjoint triples of independent uniform signs, then takes signed, weighted majorities of groups of those answers, and repeats until one bit remains. The learner knows the groups. Each level uses one unknown vector of positive bounded integer weights. At least a constant fraction are ones, and the total is odd. Signs may vary from edge to edge.

Every activation is tanh. The learner has separate bottom filters and one shared convolution per higher level. All trainable parameters start as independent fan-in Gaussians and train simultaneously, at one constant learning rate, on one reused sample.

* Every hidden site learns to send its bit up to a fixed sign, uniformly on the cube. The final prediction has arbitrarily small inverse-polynomial error on every input.
* Normalizing and rounding the magnitudes of the final filter coefficients recovers all vote weights. Edge signs need not be identifiable.
* Empirical and population squared losses both decrease strictly at every training step.
* The sample and time bounds are polynomial in dimension and independent of width above a polynomial threshold. Polynomially bounded moves in the initial linearization leave test MSE near one or worse.

## Why votes with different weights can be learned

Lower levels learn first because they are much wider. They keep receiving gradients as higher levels train. We show that the conditional gradient reaching each lower site continues to reinforce the intended bit.

At each vote, gradient descent initially sees the average correlation of each input with the answer, which only approximately reflects its weight. Later, as the vote saturates, most of the gradient comes from close decisions. We estimate the mean and second moment of the inputs on each slice of fixed voting margin. The second moment explains how the gradient corrects errors in the direction of the learned weight vector.

The theorem uses a growing odd fan-in $q$, with $q$ levels of votes and dimension $3q^q$. The gains, width ratios and polynomial exponents are extreme. It leaves open comparable results with less disparate widths, bounded fan-in and unknown wiring.

## Verification

Run `bash build.sh` to build the paper. With NumPy installed, `python verification/check.py` runs the [finite checks](verification/check.py) and reproduces the [recorded output](verification/check.txt) up to numerical precision. These check the lower kernel gap, selected slice moments, local vote dynamics including recovery of weights one and three, and a three-level gradient. A smaller nine-bit example with equal vote weights trains on the whole cube with constant learning rate, widths 512 and 32, and much milder gains than the proof. These are illustrations. There is no Lean formalization.
