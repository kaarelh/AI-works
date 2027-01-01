# When a small asymmetry teaches a deep network a periodic feature

[Paper](paper.pdf) · [Construction](source/paper.tex) · [Learned scalar](source/score.tex) · [Fourier modes](source/upper.tex) · [Deadline lower bound](source/lower.tex)

**An odd monotone rule can stay far from every halfspace and still be learned to vanishing test mean squared error in polynomially many updates, even with nearly equal influences.** The [equal-influence criterion](../raw-majority/paper.pdf) forces every successfully learned rule of this type to approach ordinary majority when all influences are exactly equal.

The paper constructs two hidden blocks of $n$ fair signs each, $d=2n$. Write $z$ for the total sum divided by $\sqrt d$ and $w$ for the difference of block sums divided by $\sqrt d$. The labels agree up to vanishing error with

$$
\operatorname{sgn}(z+u\sin w+v\sin(2w))
$$

for fixed nonzero $u,v$. The construction adjusts a vanishing fraction of labels to tune the two block influences to differ by order $1/d$. Each influence is asymptotic to the same positive constant times $1/\sqrt d$.

The first gradient produces random sign features whose leading input dependence is through $\sqrt d\,z+c_d w$, where $c_d\to 1/\pi$. The first term is always an even integer. Resolving this scalar to order one therefore gives access to periodic features of $w$. Summing a localized Gaussian kernel over nearby count levels gives all fixed Fourier modes of that period. A fourth finite difference transverse to the total sum gives the matching lower bound.

The successful deadlines $T=\lfloor d^\tau\rfloor$ are **exactly those with $\tau>3/2$**. The model is the fully connected tanh network of [What a deep network learns at a bottleneck](../raw-bottleneck/paper.pdf), with Gaussian fan-in initialization, one much narrower hidden layer and the same learning rate on all parameters. The [training rule](source/paper.tex) specifies the output scaling, squared loss on a reused sample and resource thresholds. Sample and width exponents can substantially exceed the update exponent. The example uses the integer lattice of Boolean sums.

The lower bound uses the angle method of [Sharp training times for Boolean gates on hidden majorities](../raw-gates/paper.pdf). Run `bash build.sh` to rebuild the PDF. With NumPy, run `python3 verification/check.py` to reproduce the [finite checks](verification/check.txt) of the monotone construction, periodization identity and transverse differences. There is no Lean formalization.
