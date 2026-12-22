# Which random perturbations protect learning at large depth?

[Paper](paper.pdf) · [Proof](source/paper.tex) · [Trained-network checks](../orthogonal-depth-experiment/) · [Training-only worst-case margins](../training-stability/)

Averaging $N$ copies of a signal reduces the standard deviation of independent unit errors to $1/\sqrt N$. This makes the location of a noise measurement important. The positive result fixes the expected mean square size of the disturbance **after the next matrix multiply**.

## A random noise test

Add independent Gaussian errors of standard deviation $\sigma\sqrt N/\Vert W\Vert_F$ to the activations before each internal matrix $W$, and an independent scalar error of standard deviation $\sigma$ to the readout. Leave the input clean. For each input and sign, a clean signed score above $1/2$ should exceed $3/8$ in at least three quarters of noisy runs. A score at most $1/4$ should exceed $3/8$ in at most one quarter.

- With the prior restricted by these tests, conditioning on signed training margins above $1/2$ gives a sample bound polynomial jointly in Boolean circuit width, depth and the other problem parameters. It holds simultaneously at every learner width above or equal to the circuit width for $\gamma\ge2$.
- A second test gives noise variance along each left singular vector proportional to the singular value to power $2p$, keeping the same total expected noise energy. For any fixed positive integer $p$ it covers $\gamma\ge1+1/p$. This leaves the mean-field case $\gamma=1$ open for these random tests.
- Checking only the noisy training margins suffices if test predictions use majority signs over noisy runs. The paper gives a separate clean-prediction result under the all-input tests.

The proof samples neurons to approximate the noisy computation. Each step uses a Gaussian shift to cancel just the part of the previous error that might grow. The sum of the shift costs controls the change in output probabilities.

## A limit of ordinary dropout

At fixed depth and input dimension, bounded per-neuron independent noise can disappear in the next layer as width grows. At every fixed $\gamma>1$, imposing stability to such noise or to ordinary independent inverted dropout changes the globally margin-conditioned posterior by vanishing total variation. Assuming nonuniform $\mathsf{P}/\mathrm{poly}\ne\mathsf{TC}^1$, the [conditional obstruction](../conditional-nonpolynomial-learning/) then still rules out a uniform polynomial guarantee. This concerns restricting a Bayesian prior, and leaves open what training with dropout does.

Conventional proof, with no Lean formalization. Run `bash build.sh` to regenerate the PDF.
