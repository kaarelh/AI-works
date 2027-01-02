# A criterion for successive discoveries in gradient descent

[Paper (PDF)](paper.pdf) · [Main theorem](source/main.tex) · [Competition](source/equation.tex) · [Application to training](source/training.tex) · [Genericity and scope](source/examples.tex) · [Check](verification/check.py) · [Output](verification/check.txt)

After a network fits a feature, is another discovery possible? At each stable fit, remove the lower odd degrees and the contribution of the fitted neurons. Test the remaining degree-$k$ correlations against powers of a unit linear form. Under the conditions of Theorem 1, the following are equivalent.

* Some such correlation has a nonzero limit.
* A local optimizer can decrease test mean squared error by a constant by moving each hidden row at most $m^{-1/(2k)}$ and freely changing readouts.
* Ordinary gradient descent gets a constant decrease within a further $O((d/\log d)^{k-1})$ time, measured in updates times step size.

**This repeats for any fixed number of discoveries.** The remaining neurons keep their earlier movements. A neuron that nearly won before can win very quickly, or a new contender can arrive much later. A population calculation using the initial projections predicts the winning neuron and feature. The proof derives a gap between arrivals, even when the limiting direction of a previous contender would lead to a saddle.

The network has one tanh hidden layer, Gaussian fan-in initialization, width slightly above $d^{k-1}$ for a fixed odd $k\ge3$ and one common small step size. Every update uses the same $n\ge d^{k+\epsilon}$ independent examples. The nonlinear target can use a fixed number of bits and dense normalized sums of bits. The theorem requires two tests on critical directions and a condition on where the neurons settle when fitted jointly. The angular tests hold for generic polynomial coefficients. The fitting condition is separate, and the genericity claim alone does not cover discrete truth tables.

See [the whole-phase gain comparison](../phase-distance/) for how close the next move is to optimal, [arbitrary bounded targets](../unrestricted-directions/) for a next-gain result under history conditions, and [orthogonal](../aggregate-directions/) and [weakly correlated](../arbitrary-overlaps/) rules for families with unconditional recovery.

Run `bash build.sh` and `python3 verification/check.py`. The check covers the rank calculation for mixed monomials in finite examples. The trajectory and probability estimates are mathematical arguments.
