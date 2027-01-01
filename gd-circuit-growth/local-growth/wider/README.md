# Which higher-degree feature does a wider tanh network learn?

[Theorem and proof](paper.pdf) · [Training setup](source/paper.tex) · [Perturbation estimate](source/relative.tex) · [Checks](verification/check.py)

Fix an odd $k\ge3$. Use a single tanh hidden layer with width **anywhere between $d^{k-1}$ and $d^k$ with polynomial gaps**. On uniform independent signs the best absolute value of the degree-$k$ polynomial of label correlations on the unit sphere controls whether gradient descent improves by a constant over all lower odd degrees. It gives the leading time of that improvement as well. After the first neuron specializes, a population calculation determines whether the test error vanishes.

The result extends the [first-feature theorem](../first-feature/) with its stopping rule and prescription for the trained output. For example, at width $d^{4.8}$ rounded up, $d^{5+\epsilon}$ examples suffice to learn an unknown product of five signs to vanishing mean squared error with ordinary tanh. Here $\epsilon>0$ can be smaller than $0.8$. The number of examples can thus be polynomially smaller than the number of trainable parameters.

The [lower endpoint](source/endpoint.tex) also works up to constant factors. A [further extension](source/narrow-all.tex) covers all $d^{k-2+\delta}\le m\le d^{k-\delta}$ when the root mean square size of Fourier level $k-2$ is at most a constant times $m/d^{k-1}$. This includes parity throughout the range. The endpoint proof adjusts the low-degree correction in the population test.

What changes when width increases? The combined disturbance of the other neurons during one discovery can be large in the coordinates used to predict which row wins. We compare the remaining network to a run that lacked the winner from the start. The relative error estimates track its input weights on the scale of the winner's movement and its readout on the scale of the winner's contribution to the prediction.

Use `bash build.sh` to build the PDF. Run `python3 verification/check.py` with NumPy for checks of the relative-motion equations and the scaling exponents.
