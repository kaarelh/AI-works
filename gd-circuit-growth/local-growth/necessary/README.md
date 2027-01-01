# Boolean limits of one tanh neuron plus a linear function

[Paper (PDF)](paper.pdf) · [TeX](source/paper.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

Which binary labels on independent fair signs can be learned to vanishing mean squared error by a predictor of the form

$$
a\tanh(w^\top X)+l^\top X
$$

when all parameters may grow arbitrarily fast with dimension? Theorem 1 gives a necessary and sufficient condition. The probability of disagreement with the nearest member of the following list must tend to zero. Allow sign changes, permutations and unused bits throughout.

1. A homogeneous linear threshold with no ties.
2. An arbitrary odd Boolean function of at most four bits.
3. Majority of five, with the answer reversed at unanimity.
4. Majority of four, with ties broken by a fifth bit and the answer reversed when the first four agree.
5. Negative parity of three bits with at most three exceptional pairs of opposite assignments on a larger set of bits. Choose a nonempty subset of the three indices. Reverse the answer if one chosen bit is the unique minority among the three and all the extra bits agree with that minority.

The last family has an elementary [construction](source/realizations.tex). A weighted vote agrees with the three-bit majority except on the exceptional assignments, where the weighted sum is exactly zero. Saturating tanh there leaves just the linear correction, which reverses the prediction.

## Application to training a wide network

By the [first nonlinear feature theorem](../first-feature/), this list is a **necessary condition for strong learning during the first nonlinear transition** of a wide Gaussian-initialized tanh network trained by squared-loss gradient descent. It applies to arbitrary binary labels, including random labels. Later discoveries can add more neurons. Proving that gradient descent finds a fit for a particular member of the list is a separate dynamics question. The [symmetric case](../symmetric/) gives several examples where it does.

Run `bash build.sh` to rebuild the PDF and `python3 verification/check.py` to reproduce the exact arithmetic checks using the Python standard library. They test the finite constructions including all 256 odd rules on four bits. The converse and asymptotic arguments are analytic.
