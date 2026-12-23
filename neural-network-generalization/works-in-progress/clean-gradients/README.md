# Polynomial depth from clean Jacobians in Bayesian tanh networks

[Paper](paper.pdf) · [Proof](source/paper.tex) · [Measurement code](experiment/measure.py) · [Numerical results](experiment/results.json)

Can one check for instability without attacking a network with perturbations? This paper gives two tests that use the ordinary computation on a training example. Take the Jacobian from the activations of one layer to the preactivations of any later layer.

1. How much can it amplify a vector?
2. How small must two sets of neurons be before little signal can pass from one set to the other?

The second check addresses a failure of the first. A saturated network can broadcast one bit to twice as many neurons at each step. Its derivatives stay small, yet reversing its output takes an RMS disturbance exponentially small in depth. This is an example of internal fragility. It proves no sample lower bound on its own.

## What follows

The two checks imply stability against simultaneous finite disturbances. Combining this fact with the [training-margin analysis](../training-stability/) gives a polynomial sample bound for a Gaussian tanh learner at every width at least the layered Boolean teacher width and every scale from mean field down to the strong-prior limit. Only training inputs need pass. One can impose a hard bound or penalize sensitivity without specifying the teacher's resources. For ordinary clean training a corresponding bound charges the fraction of training examples failing the checks.

## Do trained networks pass?

- At the Gaussian depth-64 [digit checkpoint](../orthogonal-depth-experiment/), multiplying layer norms gives about $1.2\times10^{18}$. The actual segment norms on all 1,400 training inputs have a numerical upper estimate below 76. At width 64 the second term can be bounded trivially by eight. This does little to test the second condition at large width.
- For a class of [deep Gaussian gradient descent trajectories](../../../gd-circuit-growth/deep-gaussian-gd/) the two tests hold analytically at arbitrarily large width. The targets have a good first-layer kernel margin and the hidden layers move very little. The second check can involve a combinatorial search. Its applicability after extensive feature learning remains open.

Rebuild with `bash build.sh`. Run `python experiment/measure.py` with the [experiment dependencies](../orthogonal-depth-experiment/experiment/requirements.txt) to recompute the float64 measurements. The paper has a conventional mathematical proof with AI review and no Lean formalization.
