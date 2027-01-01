# How a near miss speeds up the next discovery

[Paper](paper.pdf) · [Theorems](source/model.tex) · [Turning time](source/bridge.tex) · [Exact checks](verification/check.py)

Two hidden neurons contribute to the conditional mean of a binary label. The first uses five bits and has twice the strength of the second. Without shared weights, the second discovery takes four times as long as the first. Give the first teacher small positive weights $a$ on the second teacher's five inputs. The neuron that almost learned the first rule can now turn and learn the second.

For any sufficiently small fixed $a>0$ the two discovery times agree to leading order. At $a\asymp(\log m)^{-1/4}$ there is a random delay, with $m$ the learner width. The paper calculates the probability of each route, the two discovery times and the intervening test errors. At the final stop the raw network predicts the conditional mean in mean square. An open family permits full overlap on all ten bits.

Run `bash build.sh` to build the paper and `python3 verification/check.py` for exact rational checks of the residual cubic and its signs.
