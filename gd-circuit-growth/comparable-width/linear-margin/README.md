# A linear margin test across sample sizes

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Concentration on the cube](source/features.tex) · [Noise calculation](source/noise.tex) · [Checks](verification/check.py)

When can a network with two hidden layers learn an arbitrary signed Boolean function $f$ on independent fair bits? For the [large first update](../overlap-fluctuations/) studied here, the answer across a range of sample sizes depends only on $p=\mathbb E[Xf(X)]$ and the distribution of its signed vote.

The following three conditions are equivalent.

1. The signed vote $d^{1/4} f(X)p^\top X$ tends to positive infinity in probability.
2. At **both** sample sizes $\lceil d^{3/2}\rceil$ and $d^2$ some iterate through step $\lfloor d^{1/100}\rfloor$ has vanishing test mean squared error.
3. At any sample size between those endpoints, every iterate from step two through the same deadline has vanishing test mean squared error, uniformly in time.

The times in condition 2 can differ and can even minimize the true test error after seeing the whole run. A majority of any odd number of input bits passes the test. Parity on two or more bits fails.

At one sample size a [different criterion](../scalar-law/) applies. A nonlinear function of the noisy vote can sometimes recover the label even when the vote has the wrong sign on most inputs.

## Why test at two sample sizes?

With $n$ examples, the empirical linear vote has noise of order $\sqrt{d/n}$. If $\sqrt{n/d}\,\lVert p\rVert_2\le d^{1/10}$, even the best iterate through the deadline has test error at least the mean squared error of the optimal estimator of $f(X)$ from

$$
p^\top X + \sqrt{d/n}\,Z,\qquad Z\sim N(0,1)
$$

up to a vanishing error, with $Z$ independent of $X$. If $p=0$ the lower bound strengthens to $1-o(1)$ even for unbalanced labels. This uses the odd symmetry of the network.

Success at the smaller sample size therefore forces enough signal at the larger one to apply a second argument. This rules out learning a rule with a vote that frequently has the wrong sign. The two-size statement does not assert that the margin test is necessary for success by a late deadline at one particular sample size.

## Training and reproduction

Both tanh layers have the same sufficiently large polynomial width $m$. There are no biases. The first matrix has independent Gaussian fan-in entries. The second matrix has independent standard Gaussian entries and a fixed factor $1/\sqrt m$ in the forward pass. The readout starts with independent standard Gaussian entries and carries a factor $1/(mL)$ with $L=m^{300}$. Every entry receives the same step $mL^2$ on the average half squared error on the same training sample. The very small initial output and large common step drive both layers into saturation.

Run `bash build.sh` to rebuild the PDF and `python3 verification/check.py` with NumPy and SciPy for the [finite calculations](verification/check.txt). They check the signed margin on exact truth tables, the empirical vote covariance and bounds from the Gaussian noise experiment. These are consistency checks. The proof has no Lean formalization.
