# How Hermite terms change the order of feature discovery

[Paper (PDF)](paper.pdf) · [Source](source/paper.tex) · [Checks](verification/check.py) · [Local growth guide](../)

Suppose the input to a learning problem consists of several distinguished signs and normalized sums of many other signs. For a candidate neuron the normalized sums can produce Hermite polynomials in the growth equation. At the scale of the largest Gaussian initial weights their lower terms can change which features appear first.

The first theorem computes the corrected probabilities and the joint law of several successive arrivals. In a cubic example a Gaussian feature wins with probability about 0.16, compared with about 0.27 from keeping only the degree-three terms. The second theorem proves regularity of arrivals after fitting tanh neurons for smooth random perturbations of the label on signs and one or more Gaussian aggregates. It allows dependence through the same label at every stage. For degrees seven and above there is a derivative test for any fitted neuron whose aggregate coefficients all vanish.

The paper studies the candidate equations and the geometry of stable fitted models. Applications to training also require control of the approximation to those equations and capture by a stable fit. The [homogeneous law](../generic-degrees/) and [cubic genericity theorem](../generic-discoveries/) treat inputs with only a fixed set of signs.

Run `bash build.sh` to rebuild and `python3 verification/check.py` to check the constants and a radial integral. [Recorded output](verification/check.txt).
