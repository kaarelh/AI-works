# Gradient descent and a prior on Boolean certificates

[Paper](paper.pdf) · [Source](source/paper.tex)

A certificate fixes some input bits in a way that forces the answer. For instance, a positive input to AND has to fix every bit, whereas a negative input needs to identify just one zero. A cover supplies at least one correct certificate for every input. The leaves of a decision tree give an example.

Initialize an ordinary fully connected two-layer ReLU network on one-hot encoded bits. Each neuron starts active on a random conjunction and has a random readout sign. Use gradient descent on hinge loss, training all hidden weights and biases and all readouts simultaneously. The output is a linear combination of activations.

For a fixed realization of the starting network, let $r_\ell$ be the probability that $\ell$ neurons drawn independently with replacement give a correct cover. Put $J=-\log r_\ell+\ell\log(64\ell)$. With step $1/(16\ell)$ there are at most $32\ell J$ unit-margin violations on **any** online sequence. An alternative schedule that does not use $\ell$ gives $1024J^2$ violations.

The population prior also orders functions by the minimum total number of terms and literals in a cover of a given length, up to logarithmic factors. For a target covered by $\ell$ distinct signed terms of cost $S$ and at most $k$ literals each, the sample bound for cyclic training is

$$
O\left(\frac{\ell S\log(2d)+\log(1/\delta)}{\varepsilon}\right).
$$

The initialization needs enough width to supply the terms. A sufficient width is $\max(\ell,64(2d)^k\log(2\ell/\zeta))$ for the continuous law, with initialization failure probability $\zeta$. A second version uses bounded, independent, identically distributed hidden input weights at a larger width. Both laws are designed to favor short conjunctions. General circuits can have exponentially large covers.

**Why does it work?** On a margin violation, every neuron that certifies the input increases both its readout magnitude and its response everywhere on its term. The resulting multiplicative growth competes with a global upper bound on the sum of squared parameter changes from a reference network. The paper also gives a parity example where the affine linearization takes superpolynomially more gradient updates to attain the same unit margin. That comparison concerns optimization time.

The proof has been reviewed mathematically by AI agents and has no Lean formalization. Use `bash build.sh` for the PDF. Run `python verification/check.py` to reproduce the [small finite checks](verification/check.txt), including one sampled cover and a separate constructed parity example.
