# Checks on the all-layer gradient descent papers

[Reading guide](../README.md) · [PDF hashes and rebuild results](builds.json)

These are mathematical research drafts. Additional AI agents reviewed the arguments. The papers have no Lean proofs or human referee reports. Agreement of a numerical check with a theorem is evidence about the calculation it tests and cannot establish a limiting argument.

## Mathematical checks

- For the [full-batch criteria](../error-tables/), the reviews covered the relative entropy dual at boundary points, the dependence of a neuron on its full history, the change of variables and the two different quantifier orders for confidence. The independent-width integral is an implicit characterization. The simpler separation condition uses a different confidence convention.
- The [Gaussian direction reduction](../gaussian-path/) was checked for the first-order Gaussian correction in the gradient, reuse of the same sample, truncation of large readouts, the polynomial-time comparison for fixed rules and the halfspace exception. The conclusion for hinge training stops while the hinges are active. The squared-loss approximation has a separate time bound.
- For [minimum-norm learning](../chow-limit/) and [parity](../min-parity/), the checks covered the initial growth of features, preservation of alignment in the interacting phase, exceptional initial weights, and the necessity of the readout budget. The parity paper also has a direct lower bound under the same bias and output conventions.
- For the [Fourier obstruction](../fourier-obstruction/), [mixed labels](../mixed-signal/) and [matched coefficients](../matched-moments/), the reviews addressed sign changes at very small scores, uniformity over schedules, and which separations require a large first update. The [first](../first-phase/) and [quadratic](../quadratic/) learning curves and [symmetric examples](../transitive/) were checked for the extent of finite-width transfer.
- The reviews of [majority](../majority/) and [regular halfspaces](../regular-square/) included the growing-time comparison and the use of loss dissipation. For [fresh-sample SGD](../sgd-gaussian/) and [randomly weighted SGD](../sgd-tanh/) the checks included the causal change of variables, the source of randomness in the observed path and the scope of the sign obstructions.

## Reproducing the checks

Every paper directory contains `paper.pdf`, the LaTeX files in `source/`, a `build.sh` script and a `verification/` directory. From that directory's parent, run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with Python 3, NumPy and SciPy. The recorded output is in `verification/check.txt` or `verification/results.txt`. The scripts test particular identities on finite inputs. They do not run an optimizer unless indicated.

The [first-phase experiment](../first-phase/verification/experiment.py) is separate. Its saved [data](../first-phase/verification/runs.csv) and [plot](../first-phase/verification/majority.png) are single-seed illustrations at moderate sizes. Running the simulation and the [plot script](../first-phase/verification/plot.py) requires NumPy and Matplotlib. Small changes in floating-point libraries can change the measured values.

The [build record](builds.json) contains SHA-256 digests of the committed PDFs. In each case the [repository rebuild tool](../../../neural-network-generalization/verify_collection.py) built the manuscript in a temporary directory and compared the extracted PDF text. The paths in the record are relative to the directory of that tool. PDF timestamps can change on a rebuild.
