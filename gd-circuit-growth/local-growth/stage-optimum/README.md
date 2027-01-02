# How much can a trained tanh network gain from local changes?

[Paper](paper.pdf) · [Theorems](source/model.tex) · [Applications to training](source/examples.tex) · [Finite checks](verification/check.py) · [Output](verification/check.txt)

After a few neurons have specialized, how much improvement could a new round of optimization buy? Allow each hidden row to move a small distance from its **current trained position**, and freely refit the readouts. A convex optimization gives the best possible squared error up to an additive error that vanishes as a power of dimension. The formula applies to training loss on the original data as well as test loss.

## A concrete comparison

In the [five-bit voting circuit](../clean-vote/), every hidden gate sees five bits. The learner is a single hidden layer of ordinary tanh neurons. It receives only the sign of the sum of the votes. Gradient descent finds the gates one by one. If $q$ gates contribute to the vote, the squared error drop from finding the next one is asymptotic to $2/(\pi q)$.

At each stage, allow every hidden row of the width-$m$ learner to move by at most $m^{-1/6}$. While the number of gates still to find grows to infinity, **the best local improvement approaches 28.84% of the next drop achieved by training**. The comparison works even though both improvements vanish as the number of gates grows. Gradient descent can move a single row much farther. Multiplying the local radius by $u$ increases the gain by roughly $u^6$ until that gain becomes comparable to the total remaining cubic signal.

The result uses the training regime of the voting theorem, including $m=\lceil d^{2+\alpha}\rceil$ with $0<\alpha\le 0.01$, $n\ge d^{3+\epsilon}$ examples, a very small common step size and $q\le (\log d)^{1/100}$. The number of gates grows very slowly.

## The general formula

Take independent uniform signs as inputs. Suppose $k\ge3$ is fixed and odd, and $d^{k-2+\delta}\le m\le d^{k-\delta}$ for fixed $0<\delta<1$. The bulk of the neurons must still be near their initial Gaussian weights. The neurons already fitted must have linearly independent projected features with controlled conditioning. The [state conditions](source/model.tex) specify how adaptively those neurons can be selected. The test loss theorem is independent of a choice of sample size. The raw training loss comparison uses $n\ge d^{k+\epsilon}$ for fixed $\epsilon>0$.

After fitting the lower odd degrees and the previously learned features, let $A$ be the remaining odd residual. For a unit vector $v$ let $Q(v)$ be the correlation of $A$ with $(v^\top X)^k/k!$. At radius $m^{-1/(2k)}$ a constant local gain is possible exactly when the maximum absolute value of $Q$ stays bounded away from zero. The [exact formula](source/model.tex) uses a sum of powers of linear forms, constraints cancelling the lower moments and a quadratic penalty on the sum of absolute coefficients. The penalty comes from the random part of the original neurons that survives the fit.

For the [finite sums](../successive/) and [forests of votes](../overlap/) in the paper, this tests for actual further discoveries at every stage. For [interacting teachers](../cascade/) the local values can have the same limits even when the next rule can be any of the remaining gates. The paper distinguishes existence of an improvement, its size, the order of discovery and the waiting time.

## Reproduction

Run `bash build.sh` with pdfLaTeX and `python3 verification/check.py` with Python 3.10 or later. The checks cover identities used in the proof, coefficients of the five-bit vote and numerical quadrature for the ratio above. The asymptotic results are written mathematical arguments.
