# Learning every level with one constant step size in a hard-tanh convolutional network

[Paper](paper.pdf) · [Architecture and theorem](source/paper.tex) · [Local signals](source/scale.tex) · [Finite widths and samples](source/finite.tex) · [Learning a majority](source/gates.tex) · [Proof and tangent lower bound](source/completion.tex)

**One rate, one reused sample and one squared loss teach all levels.** On independent uniform signs, each bottom site computes its own arbitrary odd rule on three bits, possibly parity. Take signed majorities of disjoint groups of these answers, then signed majorities of the answers above them, and repeat until one bit remains. The learner knows the groups but sees only the final bit.

The network uses separate bottom filters and a shared stride filter at each higher level. All activations are hard tanh, all trainable parameters start as independent fan-in Gaussians, and there are no shortcuts or separate training phases. With polynomial resources, the learner recovers every internal bit exactly up to sign and gives arbitrarily small inverse-polynomial error uniformly on the whole cube. At polynomial widths, even unrestricted linear combinations of the initial prediction and its derivatives have mean squared error near one or worse.

## What makes it work

Lower levels have more channels and learn faster. The gradient reaches them through upper sites that are still almost linear. When the upper sites start making substantial changes, they see the recovered bits. A majority can learn even its rarest patterns quickly because the last patterns to saturate also correct any imbalance among the coefficients.

The fan-in and number of majority levels are the same growing odd integer $q$, so the dimension is $3q^q$. The theorem uses small gains $q^{-8}$ at specified layers and large geometric width ratios. The exponents are large. The sample threshold is polynomial in input dimension and independent of width above a polynomial minimum. The theorem does not establish this behavior for bounded fan-in, equal widths or unknown wiring.

## Verification

Run `bash build.sh` for the PDF. With NumPy installed, `python verification/check.py` runs the [finite checks](verification/check.py) for the bottom kernel, majority dynamics and gradients of a smaller shared convolution. Compare the [recorded output](verification/check.txt). The checks are illustrations of separate proof steps. They do not train an asymptotic-size network or certify the proof. There is no Lean formalization.
