# Learning after a wide network picks a noise bit

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Checks](verification/check.py) · [Local growth guide](../)

What happens after a growing tanh neuron acquires a large coefficient on one input bit in [bit selection](../bit-selection/)? The selected bit acts as a new signal variable even though the teacher treats all bits symmetrically. A four-parameter population flow describes training through this change. At every finite point along that flow a local optimizer and ordinary gradient descent both obtain a further constant improvement.

If the flow converges to a stable fit discarding the remaining diffuse noise, the [successive discovery criterion](../general-discoveries/) applies again with the bit and the normalized sum of the other bits as signal coordinates. Every nonzero residual cubic in these variables passes the angular tests automatically. For generic smooth perturbations, any finite accumulation point is either a strict saddle or a stable fit of the required type.

The theorem uses the same sample and step assumptions as [bit selection](../bit-selection/). The additional convergence condition for resuming the later competition is open for the [explicit mixed-fit examples](../retained-noise/).

Run `bash build.sh` to rebuild and `python3 verification/check.py` for the [recorded finite checks](verification/check.txt). These test the fourth-order expansion on monomials, the mixed cubic formulas and selected margins in the training estimates.

See also [a teacher satisfying the recapture assumptions](../noise-feature/) and the [selection time calculation](../bit-time/).
