# Verification and reproduction

[Reading guide](../README.md) · [Build results, page counts and SHA-256 digests](builds.json) · [Check script](check_collection.py)

The fifty papers and notes in this directory are research drafts. Several give related variants of the same argument. The mathematical evidence is the written proofs. The additional reviews were by AI agents. **These manuscripts have no Lean formalization or human peer review.**

## What was checked

- **Dense learning criteria.** Reviews covered the population comparisons with transposed Gaussian matrices, feedback from the evolving readout, estimates for reused samples, the two directions of the [distance criterion](../metric-refinement/), and its reduction to [Fourier projections](../fourier-circuits/). In particular the tests used for the randomized kernel comparison must be chosen before drawing the bias variance.
- **Hidden votes.** Checks included the polynomial ordering and the bounded-list decoding argument at small bank sizes, where a formal denominator can vanish. For [symmetric gates](../symmetric-gates/) the pair coefficients, bit-flip reconstruction and two-round example received separate checks, including the leading coefficient of the degree-eight equation. The finite examples check exact identities and small input histograms.
- **Which layers learn.** For [fixed short training time](../fixed-time/), reviews included the approximation of dynamics by Gaussian observations, the distinction between linear readout and actual output, and the order of the accuracy and dimension limits. For [common-rate feature steps](../common-fan-in/), they included reusing the same Gaussian matrix for several products, restriction to a small set of rows and transfer from the reference network.
- **Voting trees.** Checks covered the [weighted-majority proof](../weighted-convolution/), including conditional moments on voting margins, control of the weight direction and strict descent, and the [one-step analysis](../one-step-tree/). In the [threshold calculation](../vote-threshold/), a mistake on a random input and the existence of any wrong input need different arguments for aggregating local failures. The checks included joint tails, the small-sample case and independent label noise.
- **Attention and depth comparisons.** Reviews included the signal identifying siblings, the effect of flat parts of the activation on the timing of updates, and the restrictions on the shallow lower bounds. The sample lower bound for [recovering the whole circuit](../tensor-attention/) is a different assertion from a lower bound for low average error.
- **Experiments.** The [voting-tree study](../finite-tree/) has finite-difference gradient checks, compressed Jacobian comparisons, saved data, and integer interval checks for the rounded weights. Every primary model is covered, including the failures. The certificates say what the stored networks compute. They give no probability of success over future optimizations.

## Running the checks

Use a checkout containing both `gd-circuit-growth` and `neural-network-generalization`. From `gd-circuit-growth/deep-features` run any combination of the following.

```bash
python3 verification/check_collection.py
python3 verification/check_collection.py --examples
python3 verification/check_collection.py --experiments
python3 verification/check_collection.py --rebuild
```

The default checks the inventory, PDF digests, inclusion in the guide and local file links. It does not check web destinations or section anchors. The optional checks serve different purposes.

- `--examples` runs each paper's `verification/check.py` and compares its output with the corresponding `check.txt`. These are small examples of individual claims. They cannot establish the asymptotic results. The checks use Python, NumPy and SciPy. The recorded runs used Python 3.12.14, NumPy 2.3.5 and SciPy 1.17.0 with a single OpenBLAS thread. Other platforms may give different low-order digits. The comparison is exact so differences are visible.
- `--experiments` recomputes tables and the figure from the saved journals and checks all 32 primary rounded models. It does not retrain them. [Reproduction commands for training](../finite-tree/README.md#repeat-training) use a separate output directory.
- `--rebuild` uses the [repository build helper](../../../neural-network-generalization/verify_collection.py) in temporary directories. It needs Bash, pdfLaTeX with the packages used in each source, and Poppler. Extracted text is compared after normalizing whitespace. The digests identify the distributed files. Regenerating a PDF can change its metadata even with identical text.

To reproduce one paper alone, enter its directory, run `bash build.sh` and then `python3 verification/check.py`. The build replaces the PDF in that directory. Avoid optimized Python mode, which suppresses assertions.
