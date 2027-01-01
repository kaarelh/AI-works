# A fourth-root threshold for learning perturbed majorities

[Paper](paper.pdf) · [Statements](source/paper.tex) · [Learned kernel](source/kernel.tex) · [Obstruction](source/negative.tex) · [Exact deadline](source/positive.tex)

Consider a majority on any growing subset of the $d$ fair input signs. Change its labels on any fraction of inputs tending to zero. Let $\mu$ be the mean of the new signed labels.

**A polynomial number of gradient updates suffices for vanishing test mean squared error exactly when** $|\mu|\le d^{-1/4+o(1)}$. This means that for every fixed $\delta>0$, eventually $|\mu|\le d^{-1/4+\delta}$. No symmetry of the changes is required. The same statement holds for any regular halfspace whose largest absolute coefficient tends to zero after Euclidean normalization.

With $T=\lfloor d^\tau\rfloor$ updates, the additional condition is

$$
\frac{T}{d}\max\left(1,\frac{1}{\sqrt d(\mu^2+1/d)}\right)\longrightarrow\infty .
$$

| Absolute label mean | Exact range of successful powers |
|---|---|
| $O(d^{-1/2})$ | $\tau>1/2$ |
| Of order $d^{-a}$ with $1/4\le a<1/2$ | $\tau>3/2-2a$ |
| At least $d^{-1/4+\delta}$ for fixed $\delta>0$ | None |

The last row reflects a general restriction. At those means, **an arbitrary signed Boolean target** can be learned to vanishing squared error in polynomially many updates exactly when it approaches a Boolean function of a bounded number of bits.

## Why the mean matters

The first gradient update produces random sign features. As the mean grows, the common offset aligns with the slope along the target's linear part in the space of Gaussian coefficients. Only the perpendicular component of the slope efficiently changes signs. Its size relative to the spread from individual bit effects sets the fourth-root scale.

## Training and checks

The learner is the fully connected tanh network of [What a deep network learns at a bottleneck](../raw-bottleneck/paper.pdf). It has any fixed number of hidden layers from four up, Gaussian fan-in initialization, one much narrower hidden layer, ordinary squared loss on one reused sample and a single learning rate on all physical parameters. The [training rule](source/paper.tex) gives the precise normalization and polynomial resource thresholds. The sample and width exponents can be large compared with the update exponent. The negative result concerns squared error, leaving open classification by the sign of a small output.

The proof extends the [bounded-junta criterion](../raw-diffuse/paper.pdf) and uses the angular kernel method of the [hidden block-count cutoff](../raw-blocks/paper.pdf). Run `bash build.sh` to rebuild the PDF. With NumPy, run `python3 verification/check.py` for the [finite checks](verification/check.txt) of the projected slope, score rescaling and Gaussian polynomial approximation. There is no Lean formalization.
