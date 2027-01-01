# When an interpolating tanh network still misclassifies

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Interpolation](source/path.tex) · [Test predictions](source/mass.tex) · [Capacity of the nonlinear remainder](source/remainder.tex)

A fully connected tanh network with Gaussian fan-in initialization trains on one sample of uniform sign inputs. It has any fixed number of hidden layers, all of the same width. All weights train simultaneously at the same small step size on squared loss.

Write $d$ for the input dimension, $n \ge d$ for the sample size and $m$ for the width. Assume polynomial sizes and $m \ge n d^\epsilon$ for some fixed $\epsilon > 0$. For every Boolean target, with probability tending to one gradient descent converges to an interpolator. Yet **classification error and mean squared error on fresh inputs stay bounded away from zero at every iterate**. This includes the target that reads just one bit.

A component of the initial prediction behaves like independent Gaussian noise when computing test sign error. The [Gaussian comparison](source/compression.tex) would still allow perfect classification if the rest of the prediction grew without bound. A [description of the network on a list of inputs](source/mass.tex) rules this out. Its proof uses [linearized responses](source/frames.tex), [unbiased scalar measurements](source/measurements.tex) and [quadratic forms](source/quadratic.tex).

The appendix asks how much of the fitting capacity near initialization comes from terms beyond first order. The linear approximation already fits arbitrary labels at a parameter distance of order $(n/m)^{1/2}$. On that ball, the nonlinear remainder alone has vanishing correlation with random labels after clipping. With two hidden layers the remainder needs a larger radius of order $(n/m)^{1/4}$ to fit random labels.

The [sample-size comparison](../sample-gap/) gives a sharper one-layer prediction formula between odd powers of dimension. In the [two-layer learning theorem](../two-powers/), taking polynomially more examples than neurons reverses the obstruction for low-degree targets in its width range.

## Reproduction and scope

Run `./build.sh` with pdfLaTeX. Run `python3 verification/check.py` with NumPy for [algebraic and numerical checks](verification/check.txt). These include the Jacobian calculation, scalar correction, quadratic responses, a finite interpolation example and the matrix encoding algorithm. The mathematical proofs have not been formalized in Lean.
