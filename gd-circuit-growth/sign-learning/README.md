# How small can a reliable sign be in a wide tanh network?

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Fluctuation proof](source/variance.tex) · [Test using low-order moments](source/criterion.tex) · [Examples](source/examples.tex)

A limiting prediction can have all the right signs and still be useless at polynomial width. Pure parity illustrates the problem. A single population gradient step on the readout gives the correct sign on every input, but the score can be exponentially small.

We study the same Gaussian two-layer tanh network as in the [squared error and squared hinge paper](../tanh-class/). On a uniform sample of labeled bit strings, train all parameters once by gradient descent on squared loss. Freeze the hidden layer and keep training the readout on that sample. Count only wrong signs, with any fixed tie convention.

## The criterion

Let $U$ be the population prediction just after the first step and $K$ the corresponding feature kernel with the uniform measure. After $T$ readout steps the population prediction is

$$
S=f-(I-K)^T(f-U).
$$

For bounded polynomial schedules, vanishing expected sign error at every sufficiently large width and sample size with polynomial thresholds is equivalent to an inverse-polynomial signed margin $f(x)S(x)$ on all but a vanishing fraction of inputs. An analogous criterion holds separately for each requested inverse power of dimension as the error rate. For this test one may compute $U,K$ from bounded-degree label moments and keep only polynomially many readout correlations with the full labels.

The key is the converse. Each initial neuron introduces a small random perturbation. We [differentiate the trained score](source/influence.tex) with respect to the distribution of initial neurons, including the effect of the random initial output on the first gradient. The variance of this first-order effect is at least inverse polynomial. At some polynomial widths above any proposed threshold, those fluctuations can reverse an excessively small score with constant probability.

- **Parity** is efficiently learnable by sign exactly for bounded degree. Changing the labels on the two central levels of odd parity makes the task easy even for squared error.
- **The sign of a sum of products** of disjoint bit pairs, with an odd number of pairs, is easy for signs. For any fixed polynomial bounds on width and total absolute readout weight, every single-hidden-layer tanh network has mean squared error bounded away from zero on this task.

The theorem leaves open a benefit confined to a particular finite width or sample ratio. It also leaves open what happens with many hidden updates.

Run `bash build.sh` to rebuild the PDF and `python3 verification/check.py` with NumPy for [finite differences and exact majority identities](verification/check.txt). No Lean formalization is included.
