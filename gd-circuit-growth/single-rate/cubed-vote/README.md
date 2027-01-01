# Cubed votes and the failure of weighted majority learning

[Paper](paper.pdf) · [LaTeX](source/paper.tex) · [Finite checks](verification/check.py) · [Sample-to-network theorem](../two-kernels/) · [Equal votes](../fan-in-gates/)

Consider an unknown collection of disjoint three-bit parities. The training labels are their weighted majority. If all votes have equal weight, the network learns. If half have weight one and half have weight two, the best test mean squared error in the same training window tends to **0.30248**. The effective vote weights approach a ratio of eight to one.

Theorem 1 gives the sharp test loss for all regular weighted majorities. With weights normalized so that their mean square is one, assume the largest absolute weight stays bounded. Let $c$ be the cosine of the angle between the weight vector and its coordinatewise cube. The best test MSE tends to the following value up to a vanishing error, even if $c$ varies with the problem size.

$$
1-\frac{2}{\pi}\arcsin(c^2).
$$

Theorem 2 treats arbitrary Boolean rules of the hidden parities when the vector of gate correlations has norm bounded below and its normalized entries are uniformly small. In the time regime of that theorem, learning is equivalent to approximation by low-degree odd polynomials of one scalar vote. Each gate's coefficient in that vote is the cube of its label correlation. Zero correlations are allowed.

The network is a fully connected tanh MLP with two hidden layers, independent Gaussian fan-in initialization and a single step size for full-batch gradient descent on squared loss. The result assumes very large, unequal polynomial widths and a specific learning rate. The lower bound concerns this training window and leaves other scalings and later iterates open.

Run `bash build.sh` to rebuild the PDF and `python3 verification/check.py` to reproduce the [finite checks](verification/check.txt). These check Walsh trace identities on example labels, exact vote correlations and the numerical examples. They do not verify the asymptotic argument or simulate the wide network.
