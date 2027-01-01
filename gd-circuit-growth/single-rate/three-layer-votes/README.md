# How three tanh layers learn a vote

[Paper](paper.pdf) · [Main theorem](source/intro.tex) · [Initial amplification](source/amplification.tex) · [Neurons entering saturation](source/particles.tex) · [The amplitude of the label](source/fit.tex)

**Among Boolean targets with vanishing correlations with individual bits, the fastest class consists exactly of regular halfspaces up to vanishing error.** These include majority votes on any growing odd number of signed bits. The learner is given neither the participating bits nor their signs. It learns the actual values $-1,+1$ of the threshold.

The input is a vector of independent fair bits. Use three fully connected hidden layers of equal width $m$, independent Gaussian initialization of every entry with variance equal to reciprocal fan-in, and

$$
  F(x)=\frac{a^\top\tanh(V\tanh(W\tanh(Bx)))}{R L\sqrt m}.
$$

Here $R\approx1.285 d^{1/4}$ is specified exactly in the paper. Choose $L$ diverging more slowly than $d^{1/4}$, for instance $L=\log(d+1)$. Every step updates all four arrays at learning rate one on the same sample average of half squared loss. The result holds at every width and sample size above independent polynomial thresholds.

## What the network does

- **Amplification.** The readout and the matrices $V,W$ grow together, while $B$ changes little. Freezing any one of the three growing arrays prevents any fixed improvement in test MSE on this time scale. Training the initial linearization also fails.
- **Learning the threshold.** The upper neurons learn signed versions of the target. A new limiting differential equation is needed once their preactivation changes reach order one.
- **Fitting the amplitude.** After a delay of about $4.88\,d^{3/4} L$ steps for the fastest diffuse class, the network fits the amplitude over a shorter window of order $R^2 L^2$. The theorem includes the full prediction curve with a more precise delay depending on the vector of bit correlations. Fixed odd majorities, which have larger individual bit correlations, have a corresponding curve with a shorter delay.

The guarantee concerns the first transition in test MSE. It leaves open what happens on much longer runs. A vanishing score alone does not determine sign accuracy.

## Background and checks

The [leading time](../affine-blowup/) and [first learning curve](../affine-curve/) papers develop estimates for a larger output multiplier, under which the first transition fits only the linear projection. A [two-hidden-layer theorem](../tanh-escape/) has a similar fastest class with a different delay.

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with NumPy. The [finite checks](verification/check.txt) include the numerical constants, comparison slope, differential equations and readout inequalities. There is no Lean verification of this theorem.
