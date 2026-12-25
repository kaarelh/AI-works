# Which distinctions between inputs can gradient descent learn?

[Paper](paper.pdf) · [Theorems](source/paper.tex) · [How the cells split](source/splitting.tex) · [Polynomial-time comparison](source/transfer.tex) · [Longer runs](source/long.tex)

Consider a Boolean rule on a fixed number of unknown bits, with the two labels encoded as zero and one. On a cube of independent fair bits, the following calculation predicts what a wide error-function network learns.

1. Start with a single class containing every input.
2. In each class, compute the vector of average bits and the vector of average bits times the label.
3. For every input take its dot products with **all** those vectors. Split each class by the resulting list of scores.
4. Repeat until the partition stops changing. Predict the average label in each final class.

**The learner reaches vanishing mean squared error exactly when the final classes separate the labels**, for the rates and deadlines below. One example uses a switch between two rules on products of neighboring bits. The first round reveals the switch and the first bit. Each subsequent round discovers one more bit. This works for any fixed chain length.

## What the theorem covers

The network averages its neurons. The input weights start as independent fan-in Gaussians, and biases and readouts as independent standard Gaussians. Use simultaneous full-batch gradient descent on the squared loss, with one sample throughout. Both layers change. The first few rates can be arbitrarily small positive constants chosen for a whole catalogue of rules. Thereafter the layer rates can differ.

- For all rules on a bounded set of bits, the result holds for $\lfloor d^{1/20}\rfloor$ further updates with a fixed readout rate and a decreasing ratio of hidden to readout rates. The cumulative hidden rate grows like $(\log d)^{1/4}$. There is also a shorter schedule with fixed rates.
- When the differences from the class averages have zero correlations with products of pairs of bits within each class, **both rates may stay fixed** through the polynomial deadline. This always holds when the classes separate the labels.
- When the classes are symmetry orbits and separate the profile, the estimate extends to **every prescribed polynomial horizon** with fixed rates. This includes the chain. The label can have an extra component with negligible mass at every fixed Fourier degree, in which case the network recovers the profile and misses that component.

The conclusions concern test MSE at all widths and sample sizes above polynomial thresholds. A distinction the network misses by one deadline could be learned later. Constants can grow quickly with the number of active bits. The nonzero mean used in the proof is automatic for nonzero zero-one labels. Recoding them as minus one and plus one can matter.

Run `bash build.sh` to rebuild with pdfLaTeX. The [finite checks](verification/check.py) use Python 3 to reproduce the [cell counts and errors](verification/check.txt) and to check the conditional second moments.
