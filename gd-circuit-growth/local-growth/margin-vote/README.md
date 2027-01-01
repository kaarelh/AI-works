# A Boolean vote learned one gate at a time

[Paper (PDF)](paper.pdf) · [TeX](source/paper.tex) · [Checks](verification/check.py) · [Output](verification/check.txt)

A vote counts the contributions of $q$ fixed nonlinear gates on disjoint five-bit blocks. For deterministic Boolean labels agreeing with that vote outside a narrow band, the [companion learning theorem](../growing/) applies exactly. A wide tanh network learns the hidden gates in succession, reaches vanishing classification error and has limiting mean squared error $1-2/\pi$. The construction needs no extra input bits.

**Why modify the vote near the threshold?** Taking the sign of the sum creates mixed Fourier coefficients between different gates. One such combination has correlation of order $q^{-1/2}$, too large for the companion theorem. The smallest band in which one can modify the rule to meet its moment condition has width of order $q^{-1/4}$ in standard deviation units. This obstruction applies to that condition. The [exact-sign theorem](../clean-vote/) proves success on unmodified labels by tracking the changing correlations directly.

The [rounding argument](source/rounding.tex) achieves the prescribed moments with a nonuniform family of polynomial-size constant-depth threshold circuits. It uses three-transitive permutation groups and disjoint Boolean subcubes, with a table whose size bound has a very large exponent.

Run `./build.sh` to build the paper. Run `python3 verification/check.py` for exact finite checks of the gate coefficients, mixed moment, subcube operations and a sample permutation action. The checks use only the Python standard library. The proof is analytic and combinatorial.
