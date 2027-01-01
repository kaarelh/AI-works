# How gradient descent discovers a hidden decision list

[Paper](paper.pdf) · [Source](source/paper.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

Each stage of the target either returns a sign or passes the decision on, multiplying it by a signed product of two bits. The rule approaches a parity of growing degree. Rare exceptions reveal how to learn it. A one-hidden-layer tanh network trained on the final answer alone discovers the inputs in order. At a specified small displacement of one row, the cubic coefficients of its prediction suffice to decode the entire decision list in polynomial time. This is a claim about information in the predictor. Its raw output still has vanishing norm when decoded.

The proof also bounds the number of adaptive rounds needed by polynomial statistical-query algorithms. The original reduction uses width $d^{7/4}$ and a very large sample. [The smaller-sample result](../sample-size/source/orders.tex) gives the same decoding conclusion near width $d^2$ with $d^{3+\epsilon}$ examples. A [second example](../list-impact/) measures what each new stage contributes to test error.

Run `bash build.sh` to rebuild. The standard-library Python check enumerates the Fourier moments of one stage.
