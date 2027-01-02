# A barrier to recovery after a return to an earlier rule

[Paper](paper.pdf) · [Source](source/paper.tex) · [Rational certificate](verification/certificate.py) · [Output](verification/certificate.txt)

**Sometimes the three neurons involved in a discovery cannot turn toward a three-rule fit without first increasing loss.** This is a result about the projected population problem used to analyze a transition in a wide tanh network. It gives a counterexample to automatic capture at an incoming maximum.

The [return example](../repeated-rule/) gives three teachers with small fixed correlations of mixed signs. A third growing neuron can point back toward the first fitted rule. At degree five, for the examples here, this event has positive limiting probability as the input dimension grows. We analyze the ensuing gradient flow for the three neurons, including joint retraining of the first two and a freely trainable Gaussian input coordinate from initialization.

- The third neuron makes a positive improvement near its entrance.
- All three readouts stay positive. The projections onto the missing teacher stay negative. The test error in the projected population problem stays bounded below for all time.
- Every continuous path of the three neurons from this improved predictor to an exact fit has to cross a loss barrier of at least $c\rho^{10}$, with correlations $\rho H_{ij}$.

Section 5 also gives a comparison in the wide network. At the first small fixed signal radius of the third neuron, local changes of at most $m^{-1/10}$ per hidden row and free readout changes give a gain bounded below independently of small $\rho$. After that point the gain from continued training on any fixed interval of physical time is at most $O(\rho^5)$ plus an error vanishing with input dimension. Physical time is the number of updates times the learning rate.

**The wider network still has other neurons.** The theorem leaves open whether further discoveries rescue training. For the role of capture in the transfer to empirical training see [the aggregate training comparison](../aggregate-directions/).

Run `./build.sh` with pdfLaTeX and `python3 verification/certificate.py` with standard Python. The certificate checks rational bounds on the two length-one fit constants. Appendix A gives the quadrature error justification.
