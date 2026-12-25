# A threshold kernel for all-layer training after a large first step

[Paper](paper.pdf) · [Main theorem](source/paper.tex) · [Small-value estimate](source/smallball.tex) · [Examples](source/examples.tex)

Draw a standard Gaussian vector $v$. With $u_x=(x/\sqrt d,1)$ compute

$$
G_f(v)=\mathbb E_y f(y)\,u_y\operatorname{sech}^2(v^\top u_y).
$$

This gives one feature, the sign of $G_f(v)^\top u_x$ times the length of $G_f(v)$. The network learns the Boolean values to every inverse-polynomial RMS tolerance **if and only if** the target can be approximated at those tolerances by averages of these features with polynomial RMS coefficients. Equivalently, check how much of the label falls on small eigenvalues of their covariance kernel.

The model uses independent standard Gaussian parameters, two layers, tanh activation, an average of neurons, and ordinary squared loss on a single sample of independent uniform bits. Both layers train throughout. The first hidden rate is deliberately much larger than the first readout rate. The later steps use one common rate. The theorem controls the last iterate at every sufficiently large polynomial width and sample size and above.

## Examples and limitations

Every parity of bounded size passes. A label that generally follows the first bit but reverses it when two large parity blocks are both negative fails. A fixed nonzero label mean can overwhelm all other information in this regime. The result does not characterize small steps from the start.

The hidden update saturates most units on most inputs. The main technical step is to control how often the projected gradient can be extremely close to zero at a particular input, uniformly for every target with detectable bounded-degree signal. A lower bound on the margin of a single neuron over the entire cube is unnecessary.

Run `bash build.sh` with pdfLaTeX or `python3 verification/check.py` with NumPy. The [finite checks](verification/check.py) exercise the gradient projection, the saturated signs and the permutation bound on the seven-bit cube. [Recorded output](verification/check.txt).
