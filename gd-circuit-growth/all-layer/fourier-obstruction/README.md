# A Fourier obstruction to noiseless gradient descent in wide tanh networks

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Trajectory estimate](source/trajectory.tex) · [Sign proof](source/sign.tex)

Can a wide Gaussian-initialized tanh network get any advantage over chance on a growing parity? With uniformly random bits, polynomially many full-batch gradient steps and ordinary small learning rates, the sign error stays at **one half up to a vanishing term**. This covers full parity. It holds with high probability over the initial weights and sample, uniformly over allowed learning-rate schedules and stopping times. Both layers can train at every step. No noise or rounding is added to the gradients.

## Which targets allow a weak improvement?

For **mean squared test error**, there is an exact criterion for improving on the zero predictor by an inverse polynomial. Some bounded set of Fourier degrees must carry inverse-polynomial mass. One small simultaneous step suffices if that condition holds. This is a weak guarantee. Fitting the rest of the target is a separate problem.

## Why signs are harder to rule out

A population kernel step can get every parity sign right at exponentially small scores. The proof therefore tracks training more accurately than the fluctuations from initialization and from sampling. The signs left by these fluctuations are asymptotically indistinguishable between the two label classes.

## Scope

The model uses an average of tanh neurons with independent Gaussian parameters. It covers training the physical input weights at variance $1/d$ directly or training standardized weights on normalized inputs. The theorem allows polynomial growth of products of the initial population tangent updates. This includes small rates and a fixed number of polynomially large steps.

The learning guarantee must hold above polynomial thresholds for width and sample size. The sign obstruction applies at every sufficiently high polynomial width and every sufficiently large sample size, including the exact population loss at those widths. The theorem leaves open behavior at particular smaller widths or sample sizes. [A separate argument](source/symmetry.tex) rules out weak squared-error learning of parity even at unstable polynomial rates in the population limit.

## Reproduction

Run `bash build.sh` with pdfLaTeX to rebuild. Run `python3 verification/check.py` for the exact finite algebra checks in [the recorded output](verification/check.txt). The mathematical arguments have no Lean verification.
