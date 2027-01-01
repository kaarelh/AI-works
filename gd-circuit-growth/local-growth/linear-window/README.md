# How long does a wide tanh network predict a linear function?

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Trajectory comparison](source/comparison.tex) · [Checks](verification/check.py)

On uniform independent bits, a trained tanh network with a single wide hidden layer predicts the best linear approximation to the labels over an entire interval of training. Write $m$ for width, $n$ for sample size and $d$ for dimension. Suppose $d^{1+\delta}\le m\le d^{3-\delta}$ and $n\ge m d^\delta$ for fixed $0<\delta<1$. From any diverging elapsed time up to

$$
\frac{\min(n/d,\ m^2/d^2,\ d^2)}{(\log d)^A}
$$

for a sufficiently large fixed $A$, the difference tends to zero in test mean square. No earlier iterate gains a constant over the linear fit. The label distribution can depend arbitrarily on the input with values between minus and plus one. Training uses all parameters, independent Gaussian fan-in initialization and a single small learning rate on one fixed sample.

The proof controls the effect on the entire trajectory of omitting any one hidden neuron. It uses the [random matrix estimates](../time-window/source/design.tex) for higher degrees. For an example of what happens at the end of this regime, see [three-bit parity](../sample-size/).

Run `bash build.sh` to build the PDF and `python3 verification/check.py` with NumPy to check the equations after deletion and some exponents in the time bound.
