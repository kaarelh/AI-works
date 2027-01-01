# How weak links control the order of learning in a wide tanh network

[Paper](paper.pdf) · [Statement and timing law](source/statement.tex) · [Proof of the order](source/time.tex) · [Checks](verification/check.py)

The strongest of several hidden rules depends a little on the inputs to every other rule. Let $c_j$ be the strength of rule $j$ and $a b_j$ the weight of this connection. For a fixed number of rules and positive $a$ tending to zero sufficiently slowly, gradient descent learns the strongest one first and the others in **decreasing order of $c_j b_j$**. Thus even the weakest rule can go second. All the discovery times are asymptotically equal to the time needed for the first rule.

Why does this happen? The runners-up for the first feature have already increased their weights on the other inputs. After the winner fits the first rule, the residual turns these runners-up toward other rules. We predict which neuron will fit each rule and the joint distribution of the delays, including the effects of adjusting earlier fits.

Each teacher is a tanh on five signed bits, with the additional connections on the first teacher. The learner sees only the final sum or random signs with that conditional mean. Its prediction converges in mean square to the sum. The theorem also gives recovery of the weak connections. See the [two-rule case](../relay/) for the threshold at which this acceleration appears and the [disjoint case](../successive/) for the ordering without the connections.

Run `bash build.sh` to build the paper. Use `python3 verification/check.py` with SciPy to check the two-group constants, the product ordering and a numerical example of the limiting law. The example concerns the limiting equations alone.
