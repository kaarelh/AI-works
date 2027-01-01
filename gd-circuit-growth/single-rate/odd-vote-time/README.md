# A learning time hierarchy for votes of hidden odd parities

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Combinatorial checks](verification/check.py) · [Finite-network theorem](../two-kernels/)

What happens if the hidden parity gates have five, seven, or more inputs? For each fixed odd $k\ge 5$, give the network $kr$ independent bits and the output of an unknown Boolean rule of $r$ disjoint hidden $k$-bit parities.

Theorem 1 computes the test prediction curve when the vector of gate correlations with the label has Euclidean norm bounded below and maximum magnitude $O(r^{-1/2})$. Individual correlations can be zero. The network learns a linear vote in which a gate's weight is proportional to **the $k$th power of its label correlation**. Its characteristic learning time is proportional to $r^{k-3}$ in effective readout units. The theorem tracks the predictor through effective time $r^{k-3+0.01}$.

For majority of these hidden parities the best test mean squared error through that deadline tends to $1-2/\pi$, even though the classification error can vanish. Corollary 2 gives the best mean squared error for regular weighted majorities. For [three-bit gates](../cubed-vote/) the readout can fit a nonlinear function of the vote on a shorter time scale. The [five-bit paper](../five-gates/) gives another proof for equal correlations and a smaller sufficient sample exponent.

**Theorem 3 rules out vanishing mean squared error at every fixed polynomial deadline** for all the gate rules in Theorem 1. Through effective time $r^\Lambda$, the predictor is close to a polynomial in the gate products whose degree can depend on $\Lambda$ but is bounded independently of $r$. No such polynomial can approximate a Boolean rule with these diffuse gate correlations to vanishing error. The result requires a sufficiently large sample for each deadline, namely $n\ge d^{100\Lambda}$ for fixed $\Lambda\ge k$. The positive error bound can depend on that exponent.

The learner is a fully connected two-hidden-layer tanh network with independent Gaussian fan-in initialization. It trains every parameter by full-batch gradient descent on squared loss with a single learning rate. The assumptions include very large, unequal polynomial widths and a large sample. For a fixed sample exponent the analysis leaves sufficiently late times and other training scalings open.

Run `bash build.sh` to rebuild the PDF and `python3 verification/check.py` for the [finite checks](verification/check.txt). They count odd set partitions and possible kernel products on small instances, test the parity cost inequalities, and reproduce limiting error examples. They do not verify the analytic estimates.
