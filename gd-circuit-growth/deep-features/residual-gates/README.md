# How a tanh residual network learns a tree of nonmonotone gates

[Paper](paper.pdf) · [Theorems and network](source/paper.tex) · [Filters](source/features.tex) · [Training dynamics](source/dynamics.tex) · [Sample bound](source/criterion.tex) · [Five-bit threshold](source/five.tex) · [Nearly linear family and shallow lower bound](source/near.tex)

Take the product of five signs and reverse the answer when their sum is $1$ or $-1$. A linear threshold cannot compute this rule. Now apply it to groups of five bits, then to groups of five answers, and repeat until one bit remains.

**A tanh residual network learns the whole circuit from final labels.** It uses the same training sample, squared loss and fixed gradient step size on every parameter. It takes one step per tree level. The network knows which inputs are grouped. Each node has separate trainable weights. Its hidden channels compute the corresponding teacher bit up to signs, uniformly over the entire cube. The argument allows independent label flips of probability up to $1/4$.

* For a tree of height $L$ of the five-bit gates, allowing arbitrary negations, the sample threshold is of order $16^L\log d$, where $d=5^L$. Below a small constant times this scale, for odd sample size, the final sign error tends to $1/2$. Above a large constant times the scale, every predicted sign is correct.
* More generally, every gate can have its own unknown odd truth table. For bounded arities, each child above the bottom must correlate with its parent's answer. The bottom gates can even be pure odd parity.
* In a family with growing gate sizes, $d^{1+o(1)}$ examples suffice at every width above a polylogarithmic minimum. Any learner needs at least order $d$ examples to recover the exact function. In both explicit families, a one-hidden-layer network with monotone units bounded by one needs total absolute output weight at least $\exp(d^{1/2-o(1)})$ for a constant improvement over predicting zero in mean squared error.

## How one level becomes active

Each channel splits into two parts. Small values travel almost entirely through a linear branch. Values close to a sign travel almost entirely through a nonlinear branch. This split uses fixed affine maps and tanh. A level that receives recovered bits can now learn its local rule, while the levels above it pass the gradient backwards through the linear branch.

The construction has independent Gaussian weights, a very small initial scale on the last matrix of each nonlinear branch, and a large learning rate. The width, sample and numerical bounds have large constants. The theorem assumes the tree wiring is known and uses a particular residual connection.

## Verification

Run `bash build.sh` to rebuild the PDF. The [finite checks](verification/check.py) use Python 3 and NumPy to verify the five-bit gate statistics, compare all gradients to finite differences, and train a small network on the whole nine-bit cube. The two-level example uses bottom parity and top majority. It illustrates the recovery of the signs and the size of the random readout factor at small width. [Recorded output](verification/check.txt). The proofs have no Lean formalization.
