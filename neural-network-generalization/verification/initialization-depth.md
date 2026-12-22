# Initialization and internal margins

These six papers have conventional mathematical arguments or computational certificates. None has a Lean proof. The [build record](initialization-depth-builds.json) lists the released PDFs, page counts and SHA-256 digests. Each source was built in a fresh directory and the extracted PDF text compared with the distributed version. The bylines, PDF metadata and first-page footnotes were also checked.

## What was checked

| Paper | Scope of mathematical or computational review |
|---|---|
| [Training margins](../works-in-progress/training-stability/) | The argument was checked for adaptive Gaussian queries, the cost of specifying a sequence of queries, the finite descriptions, lifting a flagged path, both dense-update comparisons, the Haar extension, the Boolean simulation and the local Gaussian laws. The probability statements for updates use a fixed learner width and initialization scale. The test for learning needs only empirical margins. The comparison of function costs uses whole-cube margins. For the local posterior the examples are sampled from the fixed target on the Boolean cube. |
| [Stochastic depth](../works-in-progress/stochastic-depth/) | Review covered the Gaussian shifts on the support of possibly singular covariance matrices, their conditional entropy costs, coefficient quantization and the clean-versus-noisy distinction. The negative theorem invokes the previously proved posterior circuit ceiling and a nonuniform complexity conjecture. |
| [Digit experiments](../works-in-progress/orthogonal-depth-experiment/) | Replayed the three retained checkpoints, including the 1,400 certified margin lower bounds for each of two disturbance sets on the Gaussian depth-64 model. Under the original postactivation ball at calibration 0.001 the smallest signed lower bound was above 0.88746. The same model fails that global condition on the recorded grid input. The 8,192-draw experiment uses simulation confidence intervals. |
| [Structured Gaussian gradient descent](../../gd-circuit-growth/gaussian-initialization/) | Checked the circuit routing and ancestral exploration, detector frequencies, gradient estimates, cyclic deletion and full-batch probability comparison. Ran the deterministic routing checker and matched the recorded output. Its enumerated cases do not test the frequency of rare detectors under random initialization. |
| [Gaussian mass and mistakes](../../gd-circuit-growth/gaussian-margin/) | Checked both comparator arguments, simultaneous probability across targets, Jacobian control in the displacement ball and kernel margin comparisons. The Gaussian laws use a margin on the whole finite domain and allow abstention. |
| [Parity](../../gd-circuit-growth/gaussian-parity/) | Checked conditional independence for the paired-coordinate construction, the symmetry argument, the finite-width iteration including the infinite-time limit, and Gaussian anti-concentration. The halfspace theorem on bounded independence is an external mathematical input. The guarantee is in expectation for each predetermined training time. |

The reviews used AI agents and included checks of the displayed estimates. No independent human peer review is implied. The published experiments address specific models and data, with no inference about the typical mass of these events under a Bayesian posterior.

## Reproduction

Run `bash build.sh` from any paper directory. The three NNBayes papers are included in the [collection inventory](../catalog.json). Run `python verification/statement_inventory.py` and `python verify_collection.py` from the NNBayes directory to check the index and links. The [experiment guide](../works-in-progress/orthogonal-depth-experiment/README.md) gives the software versions, full replay command and retraining script. The [routing program](../../gd-circuit-growth/gaussian-initialization/verification/routing.py) uses only the Python standard library.
