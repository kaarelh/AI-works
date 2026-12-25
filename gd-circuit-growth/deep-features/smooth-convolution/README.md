# Gradient descent learns every level of a voting circuit in a tanh convolutional network

[Paper](paper.pdf) · [Theorem and model](source/paper.tex) · [Hidden teaching signals](source/signal.tex) · [Finite samples and widths](source/finite.tex) · [Training dynamics](source/motion.tex) · [Strict descent](source/descent.tex) · [Tangent lower bound](source/tangent.tex)

**One constant learning rate throughout training suffices for every level to learn.** The target first applies arbitrary odd rules to disjoint triples of independent uniform signs, then takes signed majorities of groups of those answers, and repeats until one bit remains. The wiring is known. Only the final bit is labeled.

Every activation is tanh. The network has separate bottom filters and one shared convolution per higher level. All trainable parameters start as independent fan-in Gaussians and train simultaneously on one reused sample. The proof uses small gains at specified layers and an architecture that gets much wider toward the input.

* Every hidden site learns to send its bit up to a fixed sign, uniformly on the cube. The final prediction has arbitrarily small inverse-polynomial error on every input.
* Empirical and population squared losses both decrease strictly at every training step.
* The sample and time bounds are polynomial in dimension and independent of width above a polynomial threshold. Polynomially bounded moves in the initial linearization leave test MSE near one or worse.

## Why earlier learning survives

Lower layers learn first because of their greater widths. With hard clipping, a learned gate can stop receiving gradients. With tanh, the gradients keep arriving from the higher levels for a much longer time. We track the conditional gradient as a function of the signed output of each learned site. It continues to reinforce the intended bit. The symmetry of near-equal vote coefficients, and how they stay balanced, are key to this argument.

The theorem uses a growing odd majority fan-in $q$, with $q$ levels of majorities and dimension $3q^q$. The gains, width ratios and polynomial exponents are extreme. It leaves open comparable results with less disparate widths, bounded fan-in and unknown wiring.

## Verification

Run `bash build.sh` to build the paper. With NumPy installed, `python verification/check.py` runs the [finite checks](verification/check.py) and reproduces the [recorded output](verification/check.txt) up to numerical precision. These check the lower kernel gap, local majority dynamics and a three-level gradient. A smaller nine-bit example trains on the whole cube with constant learning rate, widths 512 and 32, and much milder gains than the proof. These are illustrations. There is no Lean formalization.
