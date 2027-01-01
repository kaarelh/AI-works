# The first nonzero Fourier level as a test for learning hidden gates

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [First update](source/bottom.tex) · [Gaussian conditioning](source/exposure.tex) · [Second update](source/upper.tex) · [Readout](source/fit.tex)

**Which Boolean functions of a bounded number of hidden bits does a two-hidden-layer network learn?** On independent fair inputs, suppose the smallest degree carrying any Fourier mass is $k\ge2$. Let $P$ be that degree of the Fourier expansion. For each input $x$, collect the coefficients of the polynomial in $y$ given by

$$
x^\top\nabla P(y)=\sum_{|S|=k-1} p_S(x)\prod_{i\in S}y_i .
$$

Group two inputs together when their coefficient vectors $p(x)$ point in the same direction, with positive proportionality. Suppose no vector is zero and at least one group has nonzero average label. **The criterion for vanishing test MSE is that each group has a single label.** In the negative case, the MSE is at least the average within-group label variance up to $o(1)$.

For example, let $A,B,C,D$ be products of disjoint hidden groups of $k$ bits. A majority of $A,B,C$ passes because its degree-$k$ terms recover every relevant bit. A majority of $A,B,CD$ fails. Its first signal sees just the bits in $A,B$, so whenever these gates disagree the deciding vote is lost. The MSE lower bound is $1/2-o(1)$.

The first gradient step learns signs of random linear functions of $p(x)$. The second makes it possible to separate the groups. The analysis tracks the part of the Gaussian matrix still available for this computation after the first update has already used it in reverse.

The [balanced groups paper](../ray-cancellation/) treats the case where all the group means vanish. The [zero projection paper](../zero-rays/) shows why points with $p(x)=0$ need a different analysis.

## Model and time ranges

Both layers have the same width $m$ and Gaussian biases. The first activation is tanh. The matrix between layers is $U/\sqrt m$. All entries start as independent standard normals except for first-layer weights of variance $1/d$. With upper features $H$, the output is $a^\top H/(mL)$. Every trainable entry takes the same step $m\eta L^2$ on half the mean squared loss, on one reused sample. The scale uses the signal degree through $\eta L=d^{(k-1)/2+\delta}$ with $0<\delta<1/2$.

For fixed $0<\eta\le1/4$, the following statements hold with high probability when the width and sample size each exceed a sufficiently large polynomial in dimension. Here $K$ is a sufficiently large constant and $\xi>0$ is sufficiently small.

| Top activation and signal | Vanishing MSE when the test passes | Lower bound when it fails |
| --- | --- | --- |
| Scaled arctangent at all fixed $k$, or tanh at $k=2$ | From $K\log d$ through $d^\xi$ | Through $d^\xi$ |
| Tanh at fixed $k>2$ | From $(\log d)^{1/8}$ through $d^\xi$ | Through $(\log d)^{1/4}$ |

For tanh and all fixed $k\ge2$, one can also use $\eta=d^{-\zeta}$ with $0<\zeta<1/40$ and adjust $L$ accordingly. Both directions then hold through $d^\zeta(\log d)^{1/4}$ steps, with success from $d^\zeta(\log d)^{1/8}$. This gives polynomially many updates with polylogarithmic accumulated readout time.

Rebuild with `bash build.sh`. Run `python3 verification/check.py` with NumPy for [finite checks](verification/check.py) of the grouping test, Gaussian conditioning, upper-layer sign patterns and small-value argument. See the [recorded output](verification/check.txt). The proof has no Lean formalization.
