# Which Fourier level drives learning in a wide tanh network?

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Gradient scores](source/spectrum.tex) · [First-layer saturation](source/first.tex) · [Group means](source/population.tex) · [Fitting](source/upper.tex) · [Initial linearization](source/tangent.tex)

On a bounded number of unknown bits, the lowest nonzero Fourier level of a Boolean rule can decide what a wide network learns. The test applies to one regime of fully connected tanh networks trained on squared loss with a single step size for all layers and updates.

- Take the homogeneous polynomial of the lowest nonzero degree in the Fourier expansion. Differentiate this polynomial in the direction of the input. Group the inputs by the direction of the resulting vector of coefficients, keeping the overall sign.
- If the vector vanishes, the [second test](source/paper.tex) uses the next Fourier level too. In particular, when the rule has nonzero mean the groups are the levels of its best affine predictor.
- The trained output approaches the label mean in each group. **Vanishing test MSE is equivalent to each group having a single label.**

For example, every fixed parity is learned with labels minus one and plus one. Even a majority of three disjoint parities of the same fixed size is learned. Encoding a parity on two or more bits as zero and one instead gives limiting MSE 1/4. The initial linearization gives no improvement over zero in the signed parity example.

## The scaling matters

Both hidden layers have Gaussian fan-in initialization. The second layer is much wider than the first layer and the number of examples. The scalar output is the average of neurons times a large fixed constant, with independent standard Gaussian readout weights. Gradient descent updates the standard Gaussian matrix $U$ in the expression $Uh/\sqrt m$.

The sample size, both widths and the number of updates can all be polynomial in the ambient dimension. The powers depend on the bound on the number of relevant bits.

The [deep version of the theorem](../deep-spectrum/) includes this model and analyzes how training in the upper layers affects the output.

The first gradient update is large enough to drive most first-layer neurons into saturation on all examples in the sample. The upper hidden parameters and readout continue training. The result leaves open equal widths, a larger sample at the same widths and other training horizons.

Run `bash build.sh` to rebuild the paper and `python3 verification/check.py` with NumPy to reproduce the [finite calculations](verification/check.txt). They test the grouping rule, gradient score identity and step normalization. There is no Lean formalization.
