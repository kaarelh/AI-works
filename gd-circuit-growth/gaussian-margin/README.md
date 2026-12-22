# From Gaussian initialization probability to mistakes by gradient descent

[Paper](paper.pdf) · [Source](source/paper.tex)

Take a dense two-layer ReLU network in neural tangent scaling, initialize every parameter by an independent standard normal, and update both layers on hinge loss. There are two ways to measure how hard a labeling is before training.

1. Draw a fresh network and ask whether it gives the right sign with margin four everywhere.
2. At the realized initial network, add a standard Gaussian parameter increment in its **linearization**, and check the same condition.

If the larger of these probabilities is $p$, then online gradient descent makes $O(1+\log(1/p)+\log(1/\delta))$ unit-margin violations with probability at least $1-\delta$. This holds simultaneously over targets and input orders, once width exceeds a polynomial in that bound and log domain size. Cyclic training gives a corresponding IID sample bound.

For the first law, Gaussian concentration puts a solution close to the initial parameters whenever success has appreciable probability. For the second, a supporting halfspace gives the analogous conclusion. Approximate linearity near initialization then lets each update reduce squared distance to the comparator.

**What do the priors favor?** At large width the two costs track squared inverse margins for the random-feature and tangent kernels respectively, up to factors logarithmic in domain size and the stated probability qualifications. They can be exponential for sparse parity despite its small circuit. The priority given to small Boolean circuits in the [structured Gaussian construction](../gaussian-initialization/) depends on the variance pattern and architecture. For an actual classification lower bound under a different loss, see [squared-loss gradient descent](../gaussian-parity/).

Conventional proof, with no Lean formalization. Run `bash build.sh` to rebuild the PDF.
