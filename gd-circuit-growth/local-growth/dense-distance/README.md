# Moving many neurons at once after a feature discovery

[Paper](paper.pdf) · [Theorems](source/results.tex) · [Loss comparison](source/upper.tex) · [Constructions](source/lower.tex) · [Gradient descent](source/training.tex) · [Examples](source/example.tex) · [Numerical checks](verification/check.py) · [Output](verification/check.txt)

Suppose a wide network finishes fitting one feature and starts to learn another. How much can it gain if **each neuron** can move only a distance $s$? For the ordinary tanh networks and successive discoveries considered here, gradient descent obtains a vanishing fraction of the best available improvement by the first time one neuron exhausts that budget. This remains true at small radii where even the optimal gain vanishes.

The paper gives the optimal gain at three scales. For instance, suppose $s$ is much larger than $1/\sqrt d$ and much smaller than $m^{-1/(2k)}$, with $d$ input dimension, $m$ width and $k$ the degree of the next discovery. The best reduction in training or test mean squared error is asymptotic to

$$
                 \kappa C_\infty m s^{2k}.
$$

Here $\kappa$ is an activation constant. The coefficient $C_\infty$ is the squared error in best uniform approximation of the residual degree-$k$ polynomial by specified lower degrees on the signal ball. Keeping the lower levels fitted costs nothing in this coefficient for parity. For a teacher depending on one diffuse linear combination of the inputs the coefficient is smaller than the unconstrained value by a factor $4^{k-1}$.

For a sum of equal [orthogonal tanh rules](../aggregate-directions/), the paper calculates the coefficient after every fit at $k=3$. The fraction of the unconstrained value falls from about 85% with 20 teachers left to 6.25% with just one left.

The general result uses $\ell^p$ distance over the Euclidean movements of individual neurons, including their readouts. It covers $2k\le p\le\infty$ and shrinking distances with the per-neuron scale specified in the paper. It complements the [comparison for smaller exponents](../waiting-distance/) and the [constant-gain test for local changes](../stage-optimum/). Its training application uses the assumptions of [successive discoveries](../general-discoveries/) or separate mixture recovery theorems.

Run `bash build.sh` to rebuild and `python3 verification/check.py` for the scalar calculations. The decimals have no certified rounding. The proofs have no formal verification.
