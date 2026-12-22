# How much internal noise can trained deep tanh networks tolerate?

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Experiment and replay code](experiment/) · [Results](experiment/results/)

The [polynomial-depth learning theorem](../../main-results/robust-polynomial-depth/) asks for stability on **every input** under **every simultaneous disturbance** in a specified ball. This experiment tests how often trained networks meet that condition. We use 64-wide fully connected tanh networks, trained by minibatch SGD with momentum to predict whether a handwritten digit is even or odd.

## What happened after training?

- **Orthogonal initialization.** At 4, 8, 16, 32 and 64 hidden layers, all 40 runs pass the global clipped-score test at calibration `c = 0.03/H`, where `H` is hidden depth. The true calibration threshold is bracketed within a factor of 2.63 in each run. All 39 successful fits also retain every training margin under simultaneous perturbations of RMS at most `0.005/H^(3/2)` at each preactivation, even with an additional output error of the same size.
- **Gaussian initialization.** At depth 64, a matched pair made seven and eight test sign errors on the same 397 held-out images. Both fit all 1,400 training margins. At `c = 0.001` the Gaussian run violates global stability on an explicit synthetic grid input. The orthogonal run passes on every real input. [Replay both checks](experiment/replay.py).
- **Disturbances on the training set alone.** For that same Gaussian run, at the **identical** global calibration `c = 0.001` and with the same postactivation disturbance ball, all 1,400 signed training scores stay above 0.88746. The clipped scores therefore remain exactly constant on the training inputs. [Recorded bounds](experiment/results/train-total.json). In a separate preactivation test every signed training score exceeds 0.87427 even after arbitrary simultaneous preactivation disturbances of RMS at most 1/256000 per layer, with an additional output error of that size. Its weighted squared displacement from initialization is 9.822. The [input-specific certificate](experiment/train_tube.py) uses an ellipsoid around each training computation to avoid multiplying worst-case gains through 64 layers. The separate preactivation test uses a different per-layer budget.
- **Independent Gaussian disturbances.** All 40 orthogonal runs pass the global probability test in the paper at `σ = 0.0015/H`. At a larger noise scale in one Gaussian-initialized model, simulation indicates that the probability criterion holds on every image in the data set yet fails near the training margin on a synthetic input. We chose that example after a pilot and used fresh simulations to estimate the probabilities.

The [supplementary runs](experiment/results/deep-certified.json) at depths 128 and 256 show why training eligibility matters. All eight pass both global stability tests. Only four attain all required training margins. We also ran a [shuffled-label control](experiment/results/shuffle.json).

These are checks of the stability conditions on trained networks. They do not estimate prior or posterior mass, establish an asymptotic law, or measure Bayesian sample complexity. The paper separates deterministic integer certificates from Monte Carlo estimates. The checker has no Lean formalization.

## Reproduce the checks

The original environment used Python 3.12.14 on Linux. NumPy, SciPy and scikit-learn versions are pinned in [requirements.txt](experiment/requirements.txt). The digit data ship with scikit-learn. Run the following from this paper's directory with assertions enabled.

```sh
cd experiment
python -m pip install -r requirements.txt
python summary.py
python replay.py
python replay.py --full
```

- `summary.py` reads the saved records and reproduces the table statistics, including the grid thresholds. It does not retrain any networks.
- `replay.py` checks the retained orthogonal depth-64 checkpoint, verifies a finite counterexample for its Gaussian counterpart, checks the score branches of all inputs in the depth-8 confirmation, and reports simultaneous binomial intervals from the counts.
- `--full` additionally verifies the Gaussian depth-64 training margins both with and without preactivation disturbances. These two integer checks are slower.
- `python confirm.py` regenerates the independent 8,192-draw simulation and replaces `results/confirm.npz`. The original screening run is available as `python confirm.py pilot`.
- `bash rerun.sh` creates a fresh subdirectory and reruns training, the full suite of certificates, simulation and analysis. It leaves the distributed checkpoints and results untouched. The script uses up to two worker processes. Floating-point libraries and hardware can affect retraining, search and simulation. The exact certificates apply to the identified checkpoint bytes. A run on another platform may follow a different optimization path.

To rebuild the PDF, run `bash build.sh` from this paper's directory with pdfLaTeX installed.

## What is saved?

The [three retained checkpoints](experiment/models/) support the detailed comparisons without needing to reproduce any SGD trajectory. To keep the download small, the remaining checkpoints can be regenerated from [fit.py](experiment/fit.py), [sweep.py](experiment/sweep.py), [deep.py](experiment/deep.py) and [control.py](experiment/control.py). The [step-size pilot](experiment/pilot.py) is separate. Model hashes cover the concatenated first matrix, internal matrix stack and readout in row-major little-endian binary64, using the row-vector convention in the scripts.

| Records in [experiment/results](experiment/results/) | Contents |
|---|---|
| `train.json`, `deep-train.json`, `shuffle.json`, `histories.json` | Per-run metrics and the complete five-epoch training checks. |
| `certified.json`, `deep-certified.json`, `deep-check.json` | Spectral bounds, global certificates and clean margin checks. Missing clean fields indicate a skipped test. |
| `displacements.json`, `train-tube.json` | Movement from initialization for each unshuffled run, and the 1,400 rigorous lower bounds for the Gaussian depth-64 disturbed training scores. |
| `counterexamples.json`, `optimized.json`, `witness.npz` | Upper bounds from explicit finite disturbances, the depth-64 refinement, and the retained Gaussian disturbance. |
| `probes.npz` | Raw counts for all 80 primary models. Count axes are model, direction, grid value, final output noise off/on, event, probe. Events in order are noisy score above 3/8, below −3/8, and clipped change at most 1/16. Stored `X` is eight times the network input. |
| `confirm.npz` | Independent confirmation at depth 8 with axes output noise, event, input. Input order is training, held-out, near zero, near margin. |

The code in [exact.py](experiment/exact.py), [attack.py](experiment/attack.py) and [deep_check.py](experiment/deep_check.py) implements the appendix's integer checks. [stress.py](experiment/stress.py) generates the synthetic probes and direction controls. [search.py](experiment/search.py) refines the depth-64 witnesses.

The image data come from E. Alpaydin and C. Kaynak, [Optical Recognition of Handwritten Digits](https://archive.ics.uci.edu/dataset/80/optical+recognition+of+handwritten+digits), UCI Machine Learning Repository, 1998, via [scikit-learn](https://scikit-learn.org/stable/modules/generated/sklearn.datasets.load_digits.html). The numerical records contain reordered and centered images from the 1,797-image test subset and synthetic interpolations on that grid. The source data are available under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
