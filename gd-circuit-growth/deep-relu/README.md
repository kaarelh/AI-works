# A circuit prior for gradient descent in a fully connected ReLU network

[Paper](paper.pdf) · [Main proof](source/paper.tex) · [Formula variant](source/formulas.tex) · [Numerical check](verification/check.py)

Fix a single initialized network. Pick two last-layer neurons uniformly with replacement. Let $r(f)$ be the probability that the first fires exactly on the positive inputs of $f$ with positive readout, and the second exactly on the negative inputs with negative readout. Other pairs can return a failure symbol. This gives a probability law on Boolean functions at initialization.

## From the prior to mistakes

With the paper's initialization, $\log m\ge64$ and $r(f)>0$, simultaneous hinge-loss gradient descent on all weights and hidden biases makes at most

$$
512\bigl(-\log r(f)+2\log 128\bigr)
$$

unit-margin violations in **any order**. The step is fixed at $1/256$. The proof exploits two properties of ReLU. Correct detectors grow because their input biases and readout magnitudes amplify each other. The strongest connections in the lower layers cannot pass large gradients backward because an active neuron at one end implies an inactive neuron at the other.

## Which functions have high mass?

Let $s(f)$ be the minimum NAND count without a layering requirement. Suppose a layered circuit for $f$ has $S$ gates, including delays, width $C$, depth $L$ and $d$ inputs. With $B=S\log(d+C+2)$, the population prior satisfies

$$
c\,s(f)-K\le-\log\mathbb E[r(f)]\le K B
$$

for absolute positive constants. The paper also proves simultaneous bounds for the realized prior. An IID sample of size $O((B+\log(1/\delta))/\varepsilon)$ suffices for cyclic training to reach error at most $\varepsilon$ with confidence $1-\delta$ on the good initialization event. This allows arbitrary input laws and deterministic teacher labels.

The network uses $2L+1$ hidden layers and fan-in normalization. All trainable coordinates start independently, with continuous laws. Most coordinates are very small. Groups of stronger weights encourage random circuits, including circuits that reuse gates. Every cross-group weight is trainable. For formulas a simpler law has IID nonbias weights within each layer.

**The cost is width.** The sufficient number of groups can grow exponentially in $B$. Even the probability of having a correct detector forces exponential width in $s(f)$ for this proof. The result leaves open whether gradient descent can find a computation absent at initialization.

## Checks

The paper has a conventional proof reviewed by AI agents. It has no Lean formalization. Run `bash build.sh` to regenerate the PDF. The [XOR check](verification/check.py) uses Python and NumPy with high-precision decimal arithmetic. [Recorded results](verification/run.txt) include a check of directional derivatives, motion across groups and the energy identity.

The test prescribes the discrete circuits and selects a noise seed giving two initial sign errors. It uses four groups, far below the theorem's sufficient width. Both cyclic and uniform full-batch training reached unit margin on all four inputs. The test illustrates the dynamics and does not measure initialization probability or test-set performance.
