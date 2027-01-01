# The first Fourier level seen by a deep neural network

[Paper](paper.pdf) · [Test and theorem](source/paper.tex) · [Two kinds of scores](source/spectrum.tex) · [Upper layers](source/geometry.tex) · [First update](source/first.tex) · [Group means](source/population.tex) · [Fitting](source/upper.tex) · [Interventions and the linearization](source/tangent.tex)

Consider a Boolean rule on a bounded number of unknown bits, with labels minus one and plus one. The following test applies to one high-width regime of deep tanh networks trained on squared loss with a single learning rate.

1. Take the homogeneous polynomial of the lowest nonzero degree in the Fourier expansion. Differentiate this polynomial in the direction of the input. Group inputs by the direction of the resulting vector of coefficients, keeping the overall sign.
2. If this vector is zero, use the [second test](source/paper.tex), which looks at the next degree as well. When the label mean is nonzero the groups are just the levels of the best affine predictor.
3. Predict the label average in each group. The trained network approaches these predictions in test RMS. **Vanishing test MSE is equivalent to each group having a single label.**

For example, the network learns every fixed parity. It can even learn a majority of three disjoint parities of the same fixed size. The initial linearization gives no improvement over zero for signed parity on two or more bits. Encoding the same parity as zero and one instead gives the nonlinear learner a limiting MSE of 1/4.

On the first step, every hidden layer changes its activations by a constant RMS amount for signed parity. On the second step, omitting the update to any single hidden matrix above the first layer reduces the output-label correlation by at least a positive constant. Later updates may compensate for this intervention.

## The scaling matters

The network has any fixed number of fully connected hidden layers from two upwards, with Gaussian fan-in initialization. The output is an average times a large fixed constant and the initial readout entries are independent standard Gaussians. The last hidden layer is much wider than the first layer and the sample size. Intervening layers are wider still.

For every layer above the first, gradient descent updates the standard Gaussian matrix $U_l$ in the expression $U_lh_{l-1}/\sqrt{m_{l-1}}$.

The [two-hidden-layer analysis](../first-spectrum/) gives a shorter proof in that case. The [gradient kernel criterion](../gradient-kernel/) treats different readout and learning-rate scalings, where later updates can reveal finer distinctions.

The sample size, all widths and the number of updates can be polynomial in the ambient dimension. The powers depend on the depth and the bound on the number of relevant bits. The theorem leaves open equal widths, a larger sample at the same widths and other training horizons.

Run `bash build.sh` to rebuild the paper and `python3 verification/check.py` with NumPy to reproduce the [finite checks](verification/check.txt). They test the grouping rule, gradient score identity, simultaneous updates and preactivation Jacobians. There is no Lean formalization.
