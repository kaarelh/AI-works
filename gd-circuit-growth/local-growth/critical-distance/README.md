# One neuron or the whole network?

[Paper](paper.pdf) · [Network and assumptions](source/model.tex) · [Results](source/laws.tex) · [Gaussian optimization](source/dual.tex) · [Comparison with training](source/actual.tex) · [Parity example](source/example.tex) · [Numerical check](verification/check.py) · [Output](verification/check.txt)

Suppose the next feature chosen by gradient descent has the best possible direction. Can changing many neurons at the same total cost still do better? **Yes.** There is a scale at which every nearly optimal move must use a positive fraction of the neurons, whereas gradient descent spends almost its entire budget on one.

We measure Euclidean distance within each neuron, including its readout, and take an $\ell^{2k}$ norm across neurons. Here $k$ is the odd degree currently being learned. The critical radius is

$$
s_{\mathrm c}=m^{1/(2k)}/\sqrt d,
$$

enough for each of the $m$ neurons to change one coordinate by one standard deviation of initialization. The paper computes the best gain in mean squared error at every fixed multiple of this radius, both on the reused training sample and on fresh data. The answer comes from a finite-dimensional maximization for one Gaussian starting point with common multipliers for the budget and fitted lower degrees.

For three-bit parity at about $1.23$ times this radius, numerical evaluation predicts that the first exit of gradient descent achieves only **0.43%** of the possible gain. At about $100$ times the radius this becomes **89%**. Both gains vanish with dimension in this comparison. The calculation does not imply that training fails to learn parity.

This complements the [fixed-radius comparison](../phase-distance/), whose order of limits gives a different answer. The trajectory theorem applies after each completed fit under the assumptions of [successive discoveries](../general-discoveries/), and to the [orthogonal](../aggregate-directions/) and [weakly positively correlated](../arbitrary-overlaps/) mixture results.

Rebuild with `bash build.sh`. Run `python3 verification/check.py` with NumPy for the quadrature table. The numerical values have no certified error bars. The mathematical argument has no formal verification.
