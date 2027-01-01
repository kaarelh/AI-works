# A sharp Fourier cutoff for learning hidden symmetric functions

[Paper](paper.pdf) · [Theorem](source/paper.tex) · [Gaussian scores](source/scores.tex) · [Discrete inversion](source/inverse.tex) · [Upper bound](source/decoder.tex) · [Converse](source/necessity.tex) · [Initial linearization](source/taylor.tex)

The input consists of $d$ independent uniform signs. The label can be **any balanced Boolean function of a count**. Count the positive signs in a hidden subset of any size $n$ after possibly reversing some signs. The network sees the bits and the final label. It learns by $T=\lfloor d^\tau\rfloor$ updates with vanishing test mean squared error exactly when both conditions hold.

1. Some product of boundedly many bits has at least inverse-polynomial correlation with the label.
2. Draw a set of bits with probability equal to the squared Fourier coefficient of the label at that set. Its size divided by $T/\sqrt d$ tends to zero in probability.

Thus the first condition alone characterizes learning with **some** polynomial deadline. When it holds, every exponent above $3/2$ suffices. The theorem includes bounded, centered real labels whose second moment stays bounded away from zero, using normalized squared Fourier coefficients.

## Parity with two count levels changed

Parity on a growing subset fails the first condition. For odd $n$, reverse its labels exactly when the number of positive signs is one of the two counts nearest the middle. This changes a fraction of order $1/\sqrt n$ of all labels.

The modified function passes the first test. The second test says the deadline works exactly when $T/(\sqrt d\,n)$ tends to infinity. In contrast, the initial linearization still has test error at least $1-o(1)$ through every polynomial deadline.

## How the network learns

A gradient step can create thresholds on the hidden count. A noisy threshold can obscure the difference between consecutive integers. We show that averaging suitable thresholds produces a discrete Gaussian convolution whose Fourier transform is positive at every frequency. Inverting this convolution permits recovery even of an alternating sequence. The proof bounds the required squared kernel norm by a multiple of the sum of squared jumps of the count profile. The converse uses fourth differences of the sign covariance to prove a matching limit on how fast the network learns fine changes of the count.

This is the fully connected tanh network of [What a deep network learns at a bottleneck](../raw-bottleneck/paper.pdf). It uses Gaussian fan-in initialization, ordinary squared loss on a single sample and one physical learning rate on all layers. There are any fixed number of hidden layers from four upwards. One hidden layer is much narrower than the others. The [training rule](source/paper.tex) specifies the scaling and polynomial sample and width thresholds, which can have much larger exponents than the number of updates.

Run `bash build.sh` to rebuild the PDF. With NumPy, run `python3 verification/check.py` to reproduce the [finite checks](verification/check.txt) of the score expansion, discrete inversion, edge differences and Fourier identities. There is no Lean formalization.
