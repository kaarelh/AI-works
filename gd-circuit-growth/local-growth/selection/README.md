# Which feature wins in a wide tanh network?

[Paper](paper.pdf) · [Selection law](source/law.tex) · [Examples](source/examples.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

[The first-feature theorem](../first-feature/) places the growing neuron near a direction that maximizes the polynomial of degree-$k$ correlations. When there are multiple candidates, **how is the winner distributed?** The leading preference is for high peaks. A continuous family gets an extra factor of $\sqrt{2\log m}$ per dimension at width $m$. A determinant term favors some curvatures over others. Even equally high isolated peaks can therefore have different chances.

The theorem assumes a finite set of regular peak manifolds in a bounded-dimensional subspace. Their directions may involve all input bits. The paper also gives a Gumbel time law and a prediction criterion averaging the one-neuron flow against the selection probabilities. These probabilities depend on the observed task. For an entire sequence of decisions, see [the gate order law](../choice/).

Run `bash build.sh` for the PDF. The NumPy and SciPy check integrates the one-row equation near an isolated maximum and compares its second-order time shift with the Hessian formula.
