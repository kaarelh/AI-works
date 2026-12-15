# Learning from the initial probability of a small circuit

[Paper](paper.pdf) · [Training and prior](source/paper.tex) · [Deep Boolean targets](source/boolean.tex) · [Smooth random initialization](source/smooth.tex)

A single network has many parallel units or blocks. Each block has a trainable scalar gate and a trainable readout. Gradient descent updates both factors and all internal weights simultaneously on hinge loss. In the coordinates given by the sum and difference of the factors, squared amplitudes grow multiplicatively. This allows a rare set of useful blocks to acquire substantial weight in a short time.

For a fixed initialization, draw $l$ signed units independently in proportion to their initial squared amplitudes. Write $r$ for the probability that their average gets every label right at margin $\gamma$. Subject to an explicit condition on how spread out the useful units are, the online mistake bound at step $\gamma/8$ is

$$
O\left(\frac{\log(1/r)/l+\log(2/\gamma)}{\gamma^2}\right).
$$

This prior concerns small networks at initialization. It gives no formula for the law of the final predictor. The comparison network has fixed size, and the trained network has a single prescribed architecture.

## Learning a Boolean circuit

Let the teacher use $S$ NAND, copy and constant gates in $L$ nonempty stages, with width $C$. Count all delays. Let $d$ be the input dimension. Each block has the same depth and width $W\ge C$. For repeated passes in a fixed order, the sufficient IID sample count is $O((J+\log(1/\delta))/\varepsilon)$ at confidence $1-\delta$ conditional on a high-probability initialization event.

| Initialization | Sufficient $J$ |
| --- | --- |
| Sparse nominal weights with continuous perturbations | $S\log(d+C+2)$ |
| Independent Gaussian coordinates with a row-dependent variance profile | $(dC+SC)\log(d+C+2)$ |
| Standard normal internal weights, balanced signed output factors | $S(d+W+2)\log(d+W+2)$ |

Under the sparse law the negative log probability of a correct signed block lies between a constant times ordinary NAND size minus an additive constant and a constant times the first budget above. Full-batch training also has a polynomial sample bound. The proof relies on exponentially many blocks supplying useful functions in advance. Their Boolean signs stay fixed throughout the proof. The sparse law deliberately favors small ancestral graphs. The Gaussian variance profile also favors particular connections.

## Parity and the cost of linearization

* A tanh model with a single hidden layer and sparse initialization makes $O(k^3\log d)$ online mistakes on a $k$-bit parity at a sufficient width of $d^{O(k)}$. The lower bound for its initial linearization concerns raw squared loss and normalized correlation.
* The cosine examples give a **classification** separation. With independent Gaussian coordinates, a sufficient number of units is exponential in $d\log d$. At $n=d^6$ the nonlinear learner has vanishing test error while gradient descent on its affine linearization has error tending to one half. This comparison uses high initial frequencies and the joint width and dimension range specified in the appendix.

## Verification

The paper has a conventional proof and AI-agent mathematical reviews. There is no Lean formalization. Run `bash build.sh` to regenerate the PDF. The [numerical check](verification/check_updates.py) verifies the gated updates, small tanh examples and a Walsh tangent-kernel identity. It uses selected seeds and exact replication of units, so it cannot estimate the probability of success at random initialization. [Recorded output](verification/check_updates.json).

```sh
OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 python verification/check_updates.py
```
