# How a shared direction determines the order of learning

[Paper](paper.pdf) · [Main theorem](source/paper.tex) · [Old fit](source/fit.tex) · [Invariant region](source/cone.tex) · [Order](source/order.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

Suppose several dense tanh rules depend a little on the same input. Train a much wider one-hidden-layer tanh network on their sum. The learner sees the original input bits and a single response. With small fixed positive correlations approximately of the form $\rho h_i h_j$, it recovers **all** the rules, one neuron at a time.

For fixed odd $k\ge3$ the result uses width slightly above $d^{k-1}$, independent Gaussian fan-in initialization and ordinary full-batch gradient descent on squared loss using a single training set of at least $d^{k+\epsilon}$ examples. Let $\lambda_i$ be the strength of teacher $i$'s degree-$k$ Hermite coefficient in the normalization of the paper. The largest $\lambda_i$ comes first. **The other rules arrive in decreasing order of $\lambda_i h_i^{k-2}$.** The rankings are assumed strict. At $k=3$, for instance, relative strengths $1,0.33,0.79$ and shared loadings $0.75,2.8,0.70$ put the weakest rule second for sufficiently small fixed $\rho$.

More generally write the pairwise correlations as $\rho H_{ij}$. After the unique strongest teacher, the displayed order holds if each earlier teacher ranks all later teachers in that order by the scores $\lambda_j^{1/(k-2)}H_{ij}$. [Recovery without a common ranking](../arbitrary-overlaps/) still holds for weak positive correlations. The [probability of other orders](../random-order/) depends on which earlier rankings disagree.

All arrivals have the same leading time. The theorem also gives the joint law of the much shorter delays. In the [orthogonal case](../aggregate-directions/) ties aside, the arrivals have different leading times. These are different limits as dimension increases.

Run `bash build.sh` and `OPENBLAS_NUM_THREADS=1 python3 verification/check.py` with NumPy and SciPy. The numerical illustration fits the projected Gaussian objective with Hermite levels through 99 by quadrature. It checks the first perturbation terms for one and two fitted rules. It does not certify the allowable correlation range.
