# When a deep network learns a weak signal and misses the rest of the rule

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [Gradient estimates](source/arrays.tex) · [Counting argument](source/trees.tex) · [Expansion](source/expansion.tex) · [Finite network](source/finite.tex) · [Learning results](source/consequences.tex)

**When can training beat the zero predictor by an inverse polynomial?** For Boolean targets on independent fair bits, the answer in this regime is exactly when some bounded Fourier degrees carry at least inverse-polynomial mass. One step at a suitably chosen rate suffices. If the condition fails, no fixed polynomial number of steps guarantees even that much improvement across all sufficiently large polynomial widths.

A small circuit can pass this test and remain almost entirely unlearned. Divide the bits other than the first into $r+1$ nearly equal groups, with $r=\lceil p\log_2 d\rceil$ and $p>1/2$. Use the product of the first group as the label, except when the other $r$ products all equal one. In that case use the first bit. Write $s=2^{-r}$.

* A single update improves test mean squared error by order $s^2$.
* The best test MSE through $d^A$ updates is $1-s^2+O(d^{-Q})$ for any prescribed $A,Q>0$. This matches the performance of the best linear predictor, $sX_1$.
* From the first step through that deadline, sign accuracy stays at $1/2+o(1)$.

The model has any fixed number of equally wide tanh layers, trainable biases and a linear output averaged over the last layer. Each upper hidden matrix is divided by $\sqrt m$ in the forward computation. Initialization is independent Gaussian with unit variance except for variance $1/d$ in the first layer. All trainable entries take the same step $m\eta$ on half the mean squared loss, reusing one sample. The example uses a fixed sufficiently small positive $\eta$. The weak learning criterion allows a smaller rate depending on dimension.

These are high-probability results as $d$ grows, with $m=\lceil d^B\rceil$ and at least $m^{3/2}$ examples. The width exponent $B$ can have to increase with the deadline and requested precision. For at least two hidden layers the sample threshold is below the parameter count. The conclusions leave open smaller widths, fewer examples and larger rates.

The proof approximates the entire trajectory on weak signals by a bounded-degree polynomial. It tracks how long each Fourier level influences the update and counts the factors of dimension lost when those effects interact. A separate correction controls fluctuations in the initial prediction at finite width.

Run `bash build.sh` to rebuild the paper and `python3 verification/check.py` with NumPy for [finite checks](verification/check.py) of the gated rule, gradients, Fourier decomposition and response of the reference system. The [recorded output](verification/check.txt) checks these calculations. The proof has no Lean formalization.
