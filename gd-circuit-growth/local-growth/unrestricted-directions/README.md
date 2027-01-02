# When can a wide tanh network improve after earlier discoveries?

[Paper](paper.pdf) · [Model and histories](source/paper.tex) · [Theorem](source/results.tex) · [Gaussian substitution](source/lift.tex) · [Growth](source/gain.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

This is the broadest next-improvement result here for a bounded response on the uniform discrete cube. Consider a stable fit of the earlier neurons, with the lower odd levels below $k$ fitted separately. Form the degree-$k$ polynomial of the remaining label correlations. Its maximum absolute value on the sphere tests whether an optimizer with the true distribution can obtain a constant gain by moving each hidden row by at most $m^{-1/(2k)}$ and choosing all readouts freely.

**Under the history conditions of the theorem this also tests whether continuing ordinary gradient descent gets a constant gain in bounded additional time on the discovery clock.** The theorem allows multiple simultaneous contenders. It requires no assumption about which feature comes next or whether it settles at another stable fit.

* For arbitrary bounded labels the equivalence holds when the remaining neurons have moved by at most a constant times $\sqrt{\log m/d}$ in input weight norm.
* For larger movements, a second version applies if the residual polynomial has a fixed limiting shape at the specified accuracy. This includes [targets using global weighted sums](../aggregate-directions/).
* A [counterexample with a weak trigger](../weak-trigger/) shows why previously amplified neurons matter when the target changes with dimension.

The result uses independent Gaussian fan-in weights, one tanh hidden layer, squared loss and one fixed training set of at least $d^{k+\epsilon}$ independent examples. Here $k\ge3$ is fixed and odd and the width $m$ is slightly above $d^{k-1}$. The [fixed set of relevant bits](../successive-degrees/) version requires less control on earlier movements. For the size of the local gain see the [variational formula](../stage-optimum/).

Rebuild with `bash build.sh`. Run `python3 verification/check.py` for finite checks of a Walsh derivative identity and exponent inequalities.
