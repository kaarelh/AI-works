# Why a lost feature can stay lost at every fixed depth

[Paper](paper.pdf) · [Main theorem](source/paper.tex) · [Gaussian entropy](source/entropy.tex) · [Two matrix updates](source/shift.tex) · [Initial moments](source/initial.tex) · [Response estimates](source/response.tex) · [Finite code](source/later.tex) · [Later training](source/persistence.tex) · [One hidden layer](source/single.tex) · [Small input rescalings](source/gains.tex)

Consider a majority of a fixed odd number of hidden parity gates, each of fixed even size. Two hidden layers of tanh neurons can learn this rule in the [first projection training regime](../first-projection/). At **every larger fixed depth**, the second layer still learns features separating all relevant assignments, yet the best test mean squared error in the same polynomial training window stays at $1+o(1)$.

More generally, when the first nonzero Fourier degree is even and at least two, one hidden layer misses the even part of the rule. Under the nondegeneracy assumptions of the two-layer criterion, **exactly two hidden layers** can learn the rule in this regime, and they do so if and only if the first projection determines its label.

With [small random changes of input units](../input-gains/), the test covers every bounded Boolean junta of even first degree at least two. At two hidden layers it learns precisely when the first Fourier level carrying signal includes every relevant bit. At any other fixed depth it fails.

This extends the [three-hidden-layer separation](../depth-collapse/). It holds at all widths and sample sizes independently above polynomial thresholds in input dimension. Widths are equal, all parameters have independent Gaussian initialization, and every parameter trains on the same squared loss at the same rate. The output scale is chosen using the lowest nonzero Fourier degree.

The proof uses the first two steps to describe the matrix changes by a short list of vectors plus a residual. A Gaussian entropy bound shows that later training can be compared to a process revealing initially independent rows only when needed. The estimates for the residual use the [quantitative Gaussian vector recursion](../gaussian-recursion/). The proof for exactly three hidden layers avoids the entropy argument. At greater depths a further ingredient controls rare large reverse signals. Their effect on an update can be approximated by a short list of gradients of individual preactivations.

Run `bash build.sh` with pdfLaTeX. The [finite checks](verification/check.py) use NumPy to test the score identities, the matrix decomposition and the source of the gradient differences in a four-hidden-layer example. Run `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` to reproduce [the output](verification/check.txt). No Lean formalization.
