# Learning a voting tree with ordinary tanh filters

[Paper](paper.pdf) · [Learning curves and comparisons](source/paper.tex) · [Interval argument](source/certificates.tex) · [All table values](verification/tables.txt) · [Integer certificates](verification/series.txt)

Multiply each triple of independent fair bits, flip its sign according to a hidden rule and then repeatedly take majorities of three outputs. A network knows the grouping and sees just the final labels. Each node computes a small tanh network with a scalar output. All weights start as independent fan-in Gaussians. All levels train at the same constant learning rate on one reused sample with ordinary squared loss.

| Bits | Examples | Widths, bottom to root | Mean test sign error | Rounded models correct on the whole cube |
| --- | --- | --- | --- | --- |
| 27 | 512 | 256, 32, 8 | 6.33% | 11 of 20 |
| 81 | 2,048 | 256, 32, 16, 8 | 1.05% | 8 of 12 |

**All 32 runs are included.** For each successful rounded model, integer arithmetic certifies the right answer on every input and the correct bit up to orientation at every hidden site. Each other model has an explicit input on which the final answer is wrong. The training and test metrics use floating point. The certificates check the stored rounded parameters with exact real tanh and rational gains. They do not certify the optimization path.

At 27 bits the effect of freezing the middle level is consistent across all 20 seeds. Mean test sign error increases to 22.2%. Freezing the root has a similar effect. Training the whole initial linearization gives 30.7%. Yet learning only the local readout vectors, with each level receiving the changed outputs of the previous one, gives 7.6%. The experiments support the importance of composing learned features across levels. They give much less evidence that the input matrix of each local filter needs to train.

The [asymptotic proof](../weighted-convolution/) uses much smaller gains, greater width ratios, a different step size and a growing arity. It gives no guarantee at these finite parameters.

## Reproduce the checks

Use Python 3 without optimization so that assertions run. The integer checks require only the standard library. The other scripts use NumPy. The recorded optimization used Python 3.12.14 and NumPy 2.3.5. Floating-point results can depend on the platform.

| Command | What it checks |
| --- | --- |
| `python3 check_series.py` | Verify all [32 stored models](series/) against the sign patterns in their files. Compare with [recorded margins and witnesses](verification/series.txt). |
| `python3 certify.py` | Fast check of [two pilot predictors](weights/) from seed 1. These are separate from the table. |
| `python3 verification/check.py` | Small-network finite differences, compressed train and cross Gram matrices, and both pilot certificates. [Output](verification/check.txt) |
| `python3 summarize.py` | Recompute the [tables](verification/tables.txt) from all three journals. |
| `python3 plot.py` | Recreate the [figure source](source/curves.tex) on standard output. |
| `bash build.sh` | Rebuild the paper using pdfLaTeX with PGFPlots. |

## Repeat training

From this directory, `python3 run.py --bits 81 --n 2048 --seed 101` runs one of the 81-bit experiments. The default sample size is 512 for both dimensions. [Local filters](train.py) · [Full-batch updates](run.py) · [Linearization and other controls](tangent.py).

The following commands write new outputs under a temporary directory, leaving the stored records untouched. The sweeps take considerably longer than the checks.

```bash
out=$(mktemp -d)
python3 sweep.py --jobs 3 --out "$out/runs.jsonl"
python3 equal.py --jobs 2 --out "$out/equal.jsonl"
python3 tangent.py --out "$out/tangent.jsonl"
python3 series.py --jobs 3 --out "$out/series"
python3 export.py --out "$out/weights"
```

[Main sweep](sweep.py) · [Equal-width controls](equal.py) · [Model export](series.py) · [Pilot export](export.py) · [Main data](runs.jsonl) · [Equal widths](equal.jsonl) · [Linearization](tangent.jsonl)

Each main or equal-width record gives the arguments overriding the defaults of `run`. A path row contains the step, train MSE, test MSE, hidden sign errors up to orientation in bottom-to-top order and final sign error. The reset vector gives test sign errors after individually restoring each level to initialization. The floating-point interval margins in those journals are coarse diagnostics. Only the separate integer checks are used to certify the stored models.
