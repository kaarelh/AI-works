# Learning parity on five and seven bits

[Paper](paper.pdf) · [Statement and proof](source/paper.tex) · [Interval certificate](verification/certify.py) · [Recorded output](verification/certify.txt)

An emerging tanh neuron sees the sum of the relevant bits and a Gaussian variable coming from unrelated inputs. After lower polynomial degrees have been fitted, can this neuron finish learning parity at unit slope?

For **five and seven bits** the projected gradient flow reaches zero limiting loss from a region containing the starting points in [the parity reduction](../parity/). This also gives the unit-slope conclusions of [the smaller-sample theorem](../sample-size/). The proof uses a comparison curve for the strength of the nuisance variable. Analytic estimates control large weights and ball arithmetic handles two compact regions and their corners.

Run `bash build.sh` to rebuild the PDF. Run `python3 verification/certify.py` with python-flint 0.8.0 to check all interval enclosures. These calculations are part of the proof. They rely on the implementation and Arb arithmetic. The full argument has no Lean formalization.
