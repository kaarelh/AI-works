# What has been checked?

[Reading guide](../) · [Reproduction script](check_collection.py) · [PDF inventory and build results](builds.json)

These are mathematical research drafts. Their asymptotic arguments are written proofs. They have undergone AI-assisted review, with additional readings of shared arguments and selected calculations by separate agents. They have no Lean formalization or independent human verification here. A successful run of the checks below establishes reproducibility of the files and recorded calculations. The reasoning that connects those calculations to the theorems still requires mathematical review.

## Three kinds of evidence

- **Analytic proofs.** For example, in the [first-feature theorem](../first-feature/) and [its extension in width](../wider/), the conclusions rely on estimates controlling an entire trajectory, uniformly over many random initial neurons. The finite checks test parts of the equations, scaling and examples. They cannot establish the asymptotic estimates.
- **Calculations used in proofs.** The [five- and seven-bit parity argument](../monotonicity/) uses rigorous enclosures to study a differential equation. The [noise-bit example](../noise-feature/) uses an integer interval calculation to verify a projected fit. Other examples include [symmetric gates](../symmetric/), [majorities](../all-majority/), [four bits](../four-bits/), [five bits](../five-bits/), [five-input teachers](../five-signs/), [nine bits](../nine-bits/) and [overlapping gates](../ballots/). These proofs rely on the indicated implementations and arithmetic libraries as well as the mathematical reductions. Consult each paper for the region or finite set covered by computation and the analytic estimates used elsewhere.
- **Examples and checks of identities.** The [order experiment](../choice/verification/check.py) simulates the limiting law, while the [equal-spectrum calculation](../spectrum/verification/check.py) checks the construction on small cubes. Neither is a numerical simulation of training at the asymptotic widths.

Review changed several preliminary arguments. In the [cascade comparison](../cascade/source/training.tex), the estimate between the empirical reduced path and the independent comparison controls the largest per-row distance. The Frobenius estimate concerns the actual trajectory versus the reduced path. The [graph proof](../ballots/source/cubic.tex) now bounds a weighted sum of the fourth powers and the mass on disjoint edges by minimizing it on a simplex. The [five-bit calculation](../five-bits/verification/terms.py) includes a linear term missing from an earlier derivative. The [successive-fit estimates](../cascade/source/training.tex) allow an interaction of second order in the displacement in the angular calculation. Earlier drafts used a third-order bound there.

## Reproduce the checks

From this directory in a checkout of AI-works, run

```sh
python3 -B check_collection.py
python3 -B check_collection.py --examples --rebuild
```

The first command checks the inventory, PDF digests, presence of the source files, coverage in the guide and local link paths. It ignores web URLs and fragments within files. The second also runs the local verification programs and compares their standard output against the saved records. It rebuilds each PDF in isolation using the [repository build checker](../../../neural-network-generalization/verify_collection.py), compares extracted text, and checks for LaTeX warnings and unresolved references. The PDF digests apply to the distributed files. Independently rebuilt PDFs can carry different timestamps. Use `--jobs 1` to reduce parallelism.

The guide also has a [scalar illustration](scalar_delay.py) of the delay between two discoveries. Run `python3 -B scalar_delay.py` separately to reproduce the [quantile table](scalar_delay.txt). It uses floating-point integration for a simplified model. No proof depends on it.

The reference run used Python 3.12, NumPy 2.3.5, SciPy 1.17.0, python-flint 0.8.0 and SymPy 1.14.0, with pdfLaTeX, Poppler and a compiler supporting C++17, C++20 and `__int128`. Exact printed numerical output can depend on library versions. To check one result, use the commands in that paper's README.
