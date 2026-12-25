# When does gradient descent learn a monotone transitive rule?

[Paper](paper.pdf) · [Main statements](source/paper.tex) · [Finite training proof](source/finite.tex)

**Ordinary majority and recursive majority behave differently.** Use independent uniform input bits. Ordinary majority returns the sign of their sum. Recursive ternary majority groups them into triples, takes majority in each triple and repeats until one bit remains. Each rule has a linear-size Boolean circuit. Under the training schedule below, test mean squared error tends to zero on ordinary majority. On recursive majority, even the best iterate has test MSE tending to one.

The general result concerns monotone Boolean rules with asymptotically balanced labels. Suppose the rule is transitive, meaning that for any pair of variables some permutation preserving the rule sends the first to the second. The learner reaches vanishing test MSE **if and only if the rule agrees with majority on a fraction tending to one of the cube**. More generally it learns every signed majority on an unknown odd number of variables. It tolerates changes of the labels on a vanishing fraction of inputs.

## Model and time scale

The two-layer network averages its neurons and uses the error function as activation. It starts from independent Gaussian weights, trains both layers and the biases together, and reuses one sample throughout ordinary squared-loss gradient descent. Both width and the ratio of sample size to dimension may tend to infinity arbitrarily slowly.

Write `M` for the minimum of width, augmented input dimension and sample size divided by augmented dimension. The rate in mean-field coordinates is `M^(-1/20)`, corresponding to an optimizer rate of width times that number. The number of updates is `floor(M^(1/20) (log M)^(1/5))`. The lower bound concerns this schedule through its stated deadline. It leaves open what a longer run or larger steps can do.

## Why the criterion holds

Through the deadline, a transitive rule leads to predictions close to functions of the bit count. Any label variation within a count level gives a lower bound on the test error. In the other direction it takes a separate argument to show the predictions actually approach majority's values. Even a linear score giving every sign correctly can have substantial squared error.

The proof studies [a flow of sigmoid slopes](source/dynamics.tex). An [interpolation and determinant argument](source/zeros.tex) limits what a nonzero residual could look like at small gradients. The last possibility involves large readouts multiplying very flat neurons. A [bound on readout growth](source/boundary.tex) rules that out.

## Checks

Run `bash build.sh` to rebuild the paper with pdfLaTeX. Run `python3 verification/check.py` with mpmath for [finite checks](verification/check.py) of recursive majority, polynomial projections and determinant signs. [Recorded output](verification/check.txt). These examples check particular calculations. There is no Lean formalization.
