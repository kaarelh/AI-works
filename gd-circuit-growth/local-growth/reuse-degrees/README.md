# How often can a tanh network reuse an input?

[Paper](paper.pdf) · [Source](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

Consider learning a sum of tanh rules on uniform signs. If the rules share bits, the first hidden neuron that grows could combine several of them. When does the network instead learn the individual rules in sequence?

**At width just above the fourth power of input dimension**, take any fixed collection of rules using $p$ bits apiece, with $p$ sufficiently large, equal weight magnitudes within each rule and arbitrary signs. The weight vector lengths lie in a fixed positive interval. Assume positive bounded readout strengths, which can be very different.

| Maximum shared bits per pair of rules | Sufficient condition for one neuron per rule |
| --- | --- |
| 1 | No limit on reuse. |
| 2 | At most $c p^{3/2}$ uses per bit for any fixed $0<c<1$. Up to four positions per rule may be omitted from that count. |
| 3 | At most $c(p/2)^{3/2}$ uses per bit. Alternatively, each rule can have up to three shared bits with unrestricted reuse if all its other bits are private. |

The second row is sharp. There are examples immediately above $p^{3/2}$ uses, and examples with five unrestricted positions and all other bits private, where the first gain comes from a neuron mixing several rules. These are failures of rule-by-rule recovery at the predicted times. They leave open what happens with more training.

**At every fixed odd degree** $k=2\ell+1\ge5$, the learner has one hidden tanh layer, width slightly above $d^{k-1}$ on $d$ input bits, ordinary Gaussian fan-in initialization and one learning rate for all parameters. It uses full-batch gradient descent on squared loss with at least $d^{k+\epsilon}$ iid examples, reusing the same sample. The number and sizes of the supports are fixed before taking the limit in $d$. Theorem 1 allows unequal hidden weights. With equal magnitudes the key bounds generalize to unlimited reuse for $\ell-1$ shared bits per pair, and $c p^{(k-2)/2}$ uses for $\ell$ shared bits per pair, with $k-1$ exceptions per rule. The threshold on $p$ is independent of the number and relative strengths of the rules.

**Which rule comes next?** Theorem 2 gives the limiting timing and order law. Up to $k-3$ shared positions per pair, the timing fluctuations agree with independent competitions. With $k-2$ shared positions, changing signs on earlier rules can realize arbitrary prescribed sampling weights for the entire order of the final group, even when the residual function is the same. At each completed fit a constant gain through further training is equivalent to the existence of a constant gain by local optimization.

The paper uses the [empirical recursion theorem](../successive-degrees/) and [Gaussian recovery theorem](../diffuse-degrees/). For the corresponding cubic results see [shared inputs](../shared-order/) and [arbitrary discovery preferences](../history-bias/).

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with NumPy. The checks illustrate finite identities, with no claim to certify how large $p$ must be.
