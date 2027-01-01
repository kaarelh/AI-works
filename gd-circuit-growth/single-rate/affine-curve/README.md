# The first learning curve of a network with three tanh layers

[Paper](paper.pdf) · [Theorem](source/intro.tex) · [Time and profile](source/clock.tex) · [Path estimate](source/path.tex) · [Sensitivity](source/differences.tex) · [Concentration](source/tails.tex)

**The network learns the linear projection of the target on its first time scale.** On any Boolean labeling $f$ of the uniform cube write $c=\mathbb E[f(X)X]$ and $q=\|c\|$. At every update $t\le C\sqrt d$, for arbitrary fixed $C$, the predicted value on a fresh input has vanishing RMS discrepancy from

$$
 A(s_t)c^\top X,\qquad
 s_t=\left(\frac{b_*}{\sqrt d}\right)^{2/3}q^{4/3}
       \left(t-\frac{c_*\sqrt d}{q}\right).
$$

The score is asymptotically zero when $q=0$. The constants are approximately $b_*=0.385$ and $c_*=3.030$. The same curve $A$ applies to every target, increasing from zero to one over a window of order $d^{1/3}$ steps when $q$ stays bounded away from zero. For example, growing majority eventually has test MSE $1-2/\pi+o(1)$ in this interval. A parity of two or more bits has MSE $1+o(1)$ throughout.

The network reaches vanishing test MSE by a deadline in this range **if and only if** the target is a signed bit up to vanishing error and the deadline exceeds $c_*\sqrt d/q$ by $\omega(d^{1/3})$. This prediction theorem leaves open what happens at longer times. Small scores can have informative signs.

## Model and scope

Use a fully connected network with no bias, equal widths $m$ and three hidden tanh layers,

$$
  F(x)=a^\top\tanh(V\tanh(W\tanh(Bx)))/\sqrt m .
$$

Every displayed entry starts as an independent centered Gaussian of variance reciprocal to its fan-in, including $a$. The multiplier $1/\sqrt m$ on the readout is additional. All four arrays take simultaneous steps of size one on the same sample average of half squared loss. The result requires a sufficiently large polynomial width and a sufficiently large sample, with no upper bound on sample size. The sufficient exponent 400 is deliberately conservative.

The [companion paper](../affine-blowup/) gives the leading time for the fastest targets including arbitrarily large widths. Freezing any of $W,V,a$ prevents progress on this time scale. Here the proof follows their joint growth and subsequent feedback even on targets whose residual loss remains large.

## Reproduction

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with NumPy. The [finite checks](verification/check.txt) test the profile, growth directions and gradient identities used in the proof. The theorem has no Lean verification.
