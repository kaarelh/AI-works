# How a deep tanh network changes its voting weights

[Paper](paper.pdf) · [The theorem](source/intro.tex) · [Direction dynamics](source/dynamics.tex) · [Angular bounds](source/angular.tex) · [Override proof](source/five.tex) · [Network comparison](source/transfer.tex)

The best linear predictor of the five-bit rule

$$
 f(x)=\operatorname{sign}(3x_0+x_1+x_2+x_3+x_4)
$$

has weights $(7,1,1,1,1)/8$. Its sign always follows $x_0$, missing all examples in which the other four voters unanimously override it. **The network first amplifies the linear fit, then rotates away from its direction and reaches vanishing test mean squared error.** No hint identifies the five bits among the inputs.

The same effect holds for a growing vote combined with a voter of comparable weight. For example, take independent fair bits and $Z_d$ the sum of a growing number of bits other than $x_0$, divided by the square root of that number. For

$$
 f(x)=\operatorname{sign}(x_0+Z_d),
$$

the linear fit gives $x_0$ about 1.41 times its correct relative weight. The limiting equation captures how the network can correct that error. The theorem includes unequal small votes, a fixed number of heavy voters under sufficient weight conditions and arbitrary label changes on a vanishing fraction of inputs.

## The training regime

Use the [three-layer voting model](../three-layer-votes/) with equal hidden widths $m$, independent Gaussian initialization of variance reciprocal to fan-in in every array, and a simultaneous step of size one in every entry on the same sample average of half squared loss. The predictor has a fixed output multiplier $1/(R L\sqrt m)$ on the dot product, where $R$ is proportional to $d^{1/4}$ and $1\ll L\ll R$.

At every width and sample size above polynomial thresholds, the theorem gives the prediction curve through every fixed multiple of $d^{3/4}L$ updates. Freezing either square matrix or the readout prevents any fixed improvement on this time scale. The proof uses the amplification and amplitude estimates of the [companion paper](../three-layer-votes/paper.pdf). The new ingredient is the analysis of the moving direction.

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with NumPy. The [finite checks](verification/check.txt) test the numerical constants, the exact Boolean example and the direction dynamics by quadrature. They do not prove the limiting theorem. No Lean formalization.
