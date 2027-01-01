# When does gradient descent improve on the linear part of a Boolean junta?

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Escape test and examples](source/test.tex) · [Numerical checks](verification/check.py)

For a Boolean function of any fixed number of unknown input bits, **the first and third levels of its Fourier expansion determine whether a tanh network beats the best linear prediction by a constant** on this training window. An ordinary differential equation in the number of relevant bits gives the transition time. The result concerns test mean squared error. The best linear prediction uses no intercept.

## The test

Take independent fair sign inputs $X$ and a Boolean label $Y$. If $\mathbb E[YX]=0$, there is no gain over the linear prediction on this window. Otherwise write $\mathbb E[YX]=pe$, with $p>0$ and $e$ a unit vector. For a standard normal $G$ and $\phi=\tanh$, put $a=p/\mathbb E[\phi'(G)]$ and

$$
P(v)=\mathbb E[\phi'''(G)]\sum_{i<j<k}\mathbb E[Y X_i X_j X_k]v_i v_j v_k,\qquad
F_0(v)=e^\top v+4aP(v).
$$

Use only the relevant coordinates. Run the equation

$$
D'=\frac14(D+F_0(D)\nabla F_0(D)),\qquad \lim_{t\to-\infty}\exp(-t/2)D(t)=e.
$$

If the solution grows without bound at a finite time $t_*$, the network improves on linear prediction. Equivalently, $|F_0(D)|>|D|$ somewhere along the trajectory. If $\nabla P(e)=0$ there is no gain. If $P(e)\ge 0$ and $\nabla P(e)\ne0$ there is a gain, including when the equation turns toward a bit absent from the linear prediction. For negative $P(e)$, even a single nonzero cubic coefficient can give either outcome. In a [family of selectors](source/overlap.tex) the deciding factor is the fraction of squared linear signal on the three bits of that coefficient. The network gains exactly when this overlap exceeds a universal threshold, numerically about $0.87642$.

## Training window

The network has one hidden layer of width $m=\lceil d^{2-\epsilon}\rceil$ for sufficiently small fixed $\epsilon>0$, independent Gaussian fan-in weights, a linear readout and no biases. Gradient descent on half the mean squared error trains all entries at a common small inverse polynomial step size using one sufficiently large polynomial sample. Elapsed time equals step size times the number of updates.

At elapsed time $\tau m/\log d$, for fixed $\tau>0$, the test mean squared error converges to $1-p^2$ below the threshold $\tau_*=\exp(t_*)/(4-2\epsilon)$ and beats it by a constant above. Set $\tau_*=\infty$ if there is no escape. The theorem leaves the value at the transition open. No predictor in the initial affine tangent space can obtain such a constant improvement with high probability.

| Rule | Approximate value of $(4-2\epsilon)\tau_*$ |
|---|---|
| Three-bit majority | 1.71 |
| Five-bit majority with the answer reversed when the sum has magnitude one | 387.43 |
| Choose between two bits by the parity of a disjoint pair | Infinite |
| [Seven-bit selector](source/test.tex) whose cubic term turns a row toward a new bit | 11.77 |

The [three-bit majority theorem](../majority/paper.pdf) proves vanishing error in its special case. The general result here only guarantees a first nonlinear gain and uses enough samples to fit cubic polynomials directly. Rules with no linear signal can exhibit [a later transition](../cubic-direction/paper.pdf).

## Reproduction

Run `bash build.sh` to rebuild with pdfLaTeX. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy to reproduce the [checks](verification/check.txt). These compare the ODE with the scalar transition formula and evaluate the selector examples. They do not verify the asymptotic theorem. There is no Lean formalization.
