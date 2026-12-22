# Gradient descent can exploit a circuit prior at Gaussian initialization

[Paper](paper.pdf) · [Proof](source/paper.tex) · [Routing check](verification/routing.py)

A fixed, fully connected network can learn a small Boolean circuit from few examples with **every parameter initialized independently from a centered Gaussian**. The variances are highly structured. They favor connections that route and combine information. Each gate and its incoming wires can be implemented by prescribing the behavior of only logarithmically many neurons.

## How much data?

Let a layered circuit on $d$ input bits have $S$ gates including delays, width $C$ and depth $L$. Pick a power of two $W$ at least as large as $d,C,2$, and put $B=S\log_2(2W)$. The learner has $O(L\log W)$ sigmoid layers, a hidden layer with activation $t\exp(-t^2)$, and a linear readout. Gradient descent updates all parameters on hinge loss.

For $m$ parallel groups with $\log m\ge KB$ for an absolute constant $K$, the following guarantees hold with probability at least $1-O(m^{-1/2})$ over initialization. The IID bounds hold for any input distribution and deterministic teacher labels, with test error at most $\varepsilon$ and conditional confidence $1-\delta$.

| Training procedure | Guarantee |
| --- | --- |
| Online at step size $1/256$, any order | $O(B)$ unit-margin violations, including all sign mistakes |
| Cyclic at $1/256$ until a pass without updates | $O((B+\log(1/\delta))/\varepsilon)$ IID examples suffice |
| Full batches at $1/(256J)$ for any prescribed $J\ge B$ | $O((B^3\log(2/\varepsilon)+\log(1/\delta))/\varepsilon)$ IID examples suffice |

## What the prior measures

Sample two final hidden neurons independently, weighted by the smaller of their squared bias and squared readout. Let $r(y)$ be the probability of getting one correct positive detector and one correct negative detector for the target $y$, on the entire Boolean cube. For the realized initialization, the number of online mistakes is at most $O(1-\log r(y))$ at the stated step size. The cost $-\log r(y)$ lies between a constant times the minimum ordinary NAND size minus a constant and $O(B)$. The same comparison holds for $-\log\mathbb E[r(y)]$.

**The price is exponential width.** All weights train, but the sigmoid layers stay very close to their initial threshold decisions. Learning amplifies neurons that already detect a label class. The theorem leaves open whether ordinary Gaussian initialization with the same variance throughout each layer can build useful circuits during training.

## Checks

The proof is mathematical and has no Lean formalization. Run `bash build.sh` to regenerate the PDF. Running `python3 verification/routing.py` checks all assignments of gate argument slots to wires or blanks for $W=2$ and $W=4$, including fan-out and the count of prescribed rows. The [recorded output](verification/routing.txt) concerns only this wiring construction.
