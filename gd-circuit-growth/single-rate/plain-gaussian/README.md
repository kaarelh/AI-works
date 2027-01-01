# Which Boolean rules can a deep Gaussian network learn?

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Proof of the characterization](source/learning.tex) · [Finite checks](verification/check.py)

**One polynomial budget gives vanishing test mean squared error exactly for targets that agree almost everywhere with a rule on a bounded number of bits.** The inputs are independent fair bits. The labels can be any function of these bits with values $-1,+1$. The relevant bits can be unknown and change with the dimension.

There is a different answer if each fixed error tolerance can have its own polynomial. The rule then needs to be approximable to each such tolerance by a polynomial in the input bits of bounded degree, where the degree can depend on the tolerance. Equivalently the Fourier mass above degree $k$ becomes arbitrarily small as $k$ grows, uniformly in sufficiently large dimensions.

| Target | One polynomial for vanishing MSE | A polynomial for each fixed tolerance |
| --- | --- | --- |
| Any Boolean rule on 20 unknown bits | Yes | Yes |
| Majority on a growing odd number of unknown bits | No | Yes |
| Parity on a growing number of unknown bits | No | No |

## Network and quantifiers

Take any fixed number of hidden layers $H\ge 3$. All activations are tanh. All weights start as independent Gaussians with variance equal to reciprocal fan-in, including the readout. Biases have unit variance and the output bias is optional. Use plain gradient descent on the mean of half the squared error on a single reused sample. Every weight and bias takes the same step $\beta/M$ throughout the run, with $0<\beta\le1/4$. There are no additional scaling factors in the forward pass.

The theorem uses **very unequal widths**. For input dimension $d$, choose a penultimate width $p$ growing as a sufficiently large fixed power of $d$. The sample size $n$ exceeds a polynomial in $d,p$. The last hidden width $M$ exceeds a polynomial in $d,n,p$. Each earlier layer has width $\lceil M^{11/10}\rceil$. All resources can be polynomial, with a large number of parameters compared with the number of examples. The proof gives large sufficient exponents.

The number of updates is a power of $d$ that can depend on the chosen exponent for $p$. The guarantee holds at the final iterate throughout the permitted range of larger $n,M$. The impossibility statements allow choosing the best iterate in hindsight. Equal widths and classification by the sign alone are separate questions.

## How the representation changes

The initial output has a random mean of order one even if the rule is balanced. The first update sends most penultimate neurons into saturation. Most of their signs vary rarely with the input. The rare variations still let the network [fit any fixed Fourier degree](source/upper.tex). Conversely, products of a bounded number of signs have very little correlation with any prescribed function supported on sufficiently high Fourier levels. The proof uses [Gaussian integration by parts](source/gaussian.tex) and [differences under bit flips](source/differences.tex) to account for the same random readout appearing in both the initial error and the gradient.

Two comparisons help explain the result.

- **[Freeze the network through the penultimate layer.](source/frozen.tex)** Even constant labels then have a positive error floor. The learner cannot remove the high-degree part of the random initial prediction in polynomially many updates.
- **[Let the penultimate width grow without bound at a fixed deadline.](source/unbounded.tex)** With a trainable output bias, even a constant rule can fail with probability bounded away from zero. The readout can produce an output of order $\sqrt p$ on the signs created by its own gradient. This counterexample takes $p$ exponential in the deadline.

The proof uses an initial Jacobian estimate from [What a deep network learns at a bottleneck](../raw-bottleneck/) and develops a summation argument from [A bounded-junta criterion](../raw-diffuse/). In the former network, a smaller initial output and a different location of the narrow layer allow strong learning of some growing majorities.

Run `bash build.sh` to regenerate the PDF and `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy to reproduce the [finite checks](verification/check.txt). They cover gradient and Fourier identities and a numerical integration-by-parts example. The proof has no Lean formalization.
