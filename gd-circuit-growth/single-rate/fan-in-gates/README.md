# What a dense tanh network learns from hidden triples

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Finite checks](verification/check.py) · [Check output](verification/check.txt)

Can a dense network discover a circuit made of many hidden three-bit parities? Take $r$ disjoint triples of independent fair signs. Multiply the signs in each triple and apply an unknown Boolean rule to the $r$ products. The learner sees only the raw inputs and final label. The triples may use every input bit.

Assume the label has equal absolute correlation of order $1/\sqrt r$ with each triple product. Orient the products by the signs of these correlations and write $U$ for their sum divided by $\sqrt r$. Every rule in this class has zero correlation with each raw bit and each pair of distinct bits.

## Which rules are learned?

**Theorem 1** gives a necessary and sufficient condition for vanishing test mean squared error within $2+m^{7/8}r^{o(1)}$ updates. The label must admit approximation to vanishing mean squared error by **odd polynomials of degree $o(\log r)$ in the single variable $U$**.

- Majority of the triple products qualifies. Already after two updates the classification error tends to zero. Fitting the output magnitudes takes more updates.
- Reversing majority whenever $|U|>2$ also qualifies.
- Majority of three equal group majorities fails. The total vote loses information about its division among the groups. In the [finite calculation](verification/check.txt) with 99 triples per group, the best possible mean squared error using $U$ alone is about 0.453.
- Even a rule determined by $U$ can fail if it oscillates too rapidly. The final section gives such an example.

**Theorem 2** tracks the full predictor through effective time $\tau=(t-2)m^{-7/8}\le r^{1/100}$. The first two updates create a kernel of smooth thresholds in $U$. A deterministic linear system on its $r+1$ possible values then gives the test error curve.

## Training regime

The fully connected tanh network has two hidden layers without biases, independent Gaussian fan-in initialization and an averaged readout. Full-batch gradient descent updates every weight on squared loss at one constant learning rate. The sample size $n$ and widths $m,M$ are polynomially bounded in input dimension $d$, with very large sufficient lower bounds $n\ge d^{14}$, $m\ge n^{100000}$ and $M\ge m^{10}$. The criterion is specific to this scaling and time window.

The proof uses the [finite-network approximation](../two-kernels/). Related analyses cover [unequal gate correlations](../cubed-vote/) and [larger odd parities](../odd-vote-time/).

## Reproduction

Run `bash build.sh` to rebuild the PDF and `python3 verification/check.py` to reproduce the finite checks using the Python standard library. The script enumerates the sign changes on two triples, tests the cubic and quartic moments, evaluates the Gaussian constants and Hermite coefficients numerically, integrates an example of the scalar flow with Euler steps and computes the conditional variance for grouped majorities by exact counting. These checks do not establish the asymptotic estimates.
