# Which gate does gradient descent learn next?

[Paper](paper.pdf) · [Source](source/paper.tex) · [Theorems](source/model.tex) · [Check](verification/check.py)

Perturb the hidden vote weights in [this model](../beyond-taylor/) to $1+\xi_j/\log m$ at network width $m$, with bounded centered offsets. Training discovers the gates in a random order. Its entire distribution approaches sampling without replacement with weights $\exp(\xi_j)$. If two offsets differ by one, the stronger gate comes first with probability about 73%.

This selection rule describes the randomness of initialization and training. The learning algorithm uses one deterministic gradient update on all weights and sees only the final Boolean label. The proof also gives a learning curve and recovers the signed wiring at an observable stop.

Run `bash build.sh` for the PDF and `python3 verification/check.py` to compare the predicted order with exponential clocks. The simulation tests the limiting probability law by itself.
