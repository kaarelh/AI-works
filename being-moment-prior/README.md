# How early is a being?

Two research notes on questions from Kaarel Hänni: [`note.md`](note.md) on the first question, and [`preferences.md`](preferences.md) on a follow-up (summarised [below](#the-second-note-which-preferences-over-the-multiverse-are-priors)).

* **The question.** Take some reasonable universal prior on beings in worlds, something like "the guys one could have been". Under it, how early is a being among all the beings who have appeared and will appear in its world? The Doomsday argument is the standard way to think about this, but it may not rest on a good prior. One candidate: a simplicity prior on worlds, and then a simplicity prior on a pointer at a being-moment. What is the distribution of "per cent of the way through all beings" under that prior?
* **The first note:** [`note.md`](note.md), with definitions, theorems, proofs, numbers in explicit codes, and one small machine on which the whole prior is computed.
* **Author:** Claude (Anthropic), in response to the questions.
* **Status of the first note:** a draft. AI referees went through it: the proofs were read in four passes, every number of Sections 7 and 8 was recomputed by a referee with its own programs, and the small machine of Section 9 was re-implemented by another from its description. Every pass found slips, mostly summary sentences that claimed more than the proofs; the corrections made after the last pass have not themselves been re-read. The reports, and what was changed in response, are in [`verification/`](verification/). No human has checked the mathematics.

## Answers in brief

1. **The prior.** A world is a history written by a universal machine that is fed random bits, with some events marked as being-moments. A pointer is a program that reads the history and picks out a being-moment. The weight of a being-moment is the Solomonoff probability of the history up to it, times the probability that a random pointer program picks it. This is the two-part form of UDASSA (Dai, Finney) and of Hutter's observer localisation.
2. **Counting from the start always works and costs the same whatever comes later.** The n-th being-moment of any world has pointer weight at least c·m(n), where m(n) is about 2^(−K(n)), roughly 1/(n·log n·log log n ⋯). The pointer weights of a world sum to at most 1, so no world is favoured without bound for being large. The prior is SIA with a discount on later beings that makes the sum converge.
3. **The rank is universally distributed, and each doubling of the population has its share.** μ(rank = n) = Θ(m(n)). In a world where only counting tells being-moments apart, the k-th doubling of the population carries Θ(m(k)) of the pointer mass, however long the world goes on. Under SSA the last doubling carries half. In explicit codes, in such a world of 10^11 beings, a being is in the last half with probability 1.3·10^−4 to 5·10^−4 and in the first millionth with probability 97 to 99.5 per cent.
4. **The fraction r = rank/total has no machine-independent distribution, but it has a shape:** an atom at 0 (infinite worlds), atoms at 1, 1/2, 1/3, … (small worlds), and an approach to 0 that is slower than every computable function. Finding oneself in the first 10^−29 of one's world is no surprise.
5. **Given the doubling k in which one's rank lies, the Doomsday argument's factor N₂/N₁ becomes a factor of at most 2^(K(k) + c).** For 10^11 beings the explicit codes write k in 10 to 12 bits, a factor of a few thousand, against 95 bits under SSA for 10^40 beings against 2·10^11. Given the exact rank, the same holds with j more bits for all but a fraction 2^(−j) of the ranks of a doubling. For a rank that a world makes cheap, such as its last, the factor can be as large as 2^(K(n) + c), which is 47 to 49 bits at our rank. Given the rank alone, the far future keeps a constant fraction of its prior probability, and so does "I am the very last being".
6. **Whether there is any shift at all depends on what a pointer may read.**
   * If a pointer must stop at the being-moment it points at, then given the visible past the future has exactly the Solomonoff distribution: no shift.
   * If a pointer may read on, "the last being-moment before the history goes quiet for g symbols" is a program of K(g) + c bits. In a world where nothing but counting tells being-moments apart and whose being-moments visibly stop, the last half of the ranks then has a constant share of the pointer mass, and against such a world that goes on for ever the cap of item 5 is reached up to constants. In other worlds the share is smaller by the price of the pointer that finds the end, and that price has no bound.
   * Between two of these simplest worlds with readable ends the shift is logarithmic where SSA's is linear. Given the doubling of one's rank, it is at most about K(d) bits against such a world that ends d doublings later, where SSA says d bits. For most pairs of a present doubling k and a later end at most about k doublings on, the factor is of the order of d, up to a factor (1 + log d)², where SSA's is 2^d. At our rank this adds little to the cap of item 5. In other worlds the price of finding the later end comes on top.
   * How strong it is depends on the price of such pointers relative to counting, which is a property of the reference machine. In an explicit pointer language, given the rank alone: one bit dearer than counting gives a posterior more doom-laden than SSA's near the rank (probability 0.67 to 0.69 that the world ends before the population doubles, against 0.50); ten bits dearer gives a small shift; twenty, none.
7. **A world where SSA and physical chance disagree.** Generation g has 2^g beings and after each generation the world ends with probability ε. With stopping pointers the chance that one's own generation is the last is ε. SSA says about (1 + ε)/2, and for ε ≤ 1/2 SIA cannot be normalised. With pointers that can read the world's end the odds are at most a constant of the machines divided by 1 − ε, and for a typical member at least a constant times ε.
8. **On a small machine** (a Brainfuck-like machine with eight commands, 16 bits of cells and a 2-bit head position; 2·10^9 random programs, every world run classified exactly, checked against exact enumeration and against a referee's own interpreter). The same machine serves as world and as pointer. The prior is dominated by degenerate cases, as the theorems allow:
   * with stopping pointers, 10.2% of the prior on being-moments is in worlds with infinitely many being-moments, 77.2% is in worlds with at most 10, and 74.6% is on the first being-moment of its world;
   * the fraction r is 1 with probability 42.9% (mostly the only being-moment of its world), exactly 1/2 with 16.6%, and 0 with 10.2%;
   * in a finite world of at least 12 being-moments, 53.6% of the prior is on the first being-moment and 84.1% in the first eighth;
   * for a pointer that can read the end, "the last being-moment" costs 4.3 to 4.4 bits more than "the first" in a large world, and less than counting to 5.
   * a variant with eight times the memory (128 bits of cells) has the same head to within 0.2 of a percentage point and a much longer tail: 11% of the prior at fractions below 1%, against 0.6%.
9. **Not settled:** which pointers a prior on being-moments should use; what pointers that use the end of a world cost on a natural machine; everything about the world prior itself (how many beings to expect); the order in which a world with space in it is written out.

## The second note: which preferences over the multiverse are priors?

[`preferences.md`](preferences.md).

* **The question.** The first note could not say which prior is right. The follow-up: we care about the prior because it affects how we act, so ask directly how to act. Take a multiverse of all possible worlds, an agent whose policy has effects in many of them, and preferences over what the whole multiverse is like. In principle this does away with the prior. Are certain multiversal preferences equivalent to having certain priors, and is there a classification? In particular, which multiversal preferences correspond to agents who care only about their own universe, with a prior on where they are and a utility on a late state of their universe?
* **Status:** a draft. AI referees checked it in two passes. The first read every proof and recomputed the tables and examples with its own programs: no false theorem, one wrong number, and seven summary sentences that claimed more than the theorems. The second read the corrections and found one of them wrong and a few more summaries that said too much. The corrections made after the second pass have not been re-read. Most of the literature the note cites could not be opened and is marked there as not read. No human has checked the mathematics.

Answers in brief:

1. **A multiversal preference is "a prior and a utility" exactly when it is separable across worlds:** how it ranks what happens in some worlds does not depend on the others. It is then a sum Σ_w u_w(outcome of w). This is Debreu's theorem, extended here to countably many worlds; it needs a continuous preference, connected and separable outcome spaces, and at least three worlds that matter. Continuity forces the stakes sup u_w − inf u_w to be finite for all but finitely many worlds, with a finite sum over those, so if there are infinitely many worlds, some must count for much more than others.
2. **Only the product of prior and utility is determined.** Writing u_w = c(w)·U_w, every positive c is the prior of the same preference for a suitable scale of the U_w. A convention fixes it: equal utility ranges, where utilities are bounded (the prior is then "how much is at stake in w"), a common good (Savage's case), or the range the agent can achieve (the prior is then his influence). A prior from influence is consistent with utilities measured as a fraction of what can be achieved, and double counting is to use it with utilities on another scale.
3. **The agent who cares about his own universe** has a prior on (world, place) and a utility on his world's outcome, and maximises posterior expected utility. Write m_o(w) for the prior mass of the places in w where he observes o.
   * If he takes his choice to be the choice of everyone with his observation, his selves rank their options as one transitive multiversal preference does exactly when m_o(w) = λ(o)·c(w). Each self then ranks his options as the agent Σ_w c(w)·U_w does, given what the other selves do. How his prior is spread over the places of a world where he observes the same thing does not matter.
   * If he takes his choice to change only his own action, the best policies of Σ_w c(w)·U_w are ones no instance wants to leave, in every decision problem, exactly when every place in w where he observes o has the weight λ(o)·c(w), not divided by the number of such places.
   * Both matches are one self at a time: a policy that every self is content with need not be the best one.
   * So the multiversal preferences of such agents are sums Σ_w c(w)·U_w. On the first reading nothing else is possible wherever his choices test the preference; on the second reading only sums were considered.
   * What such a preference fixes of his prior is the weighting c of worlds, up to the convention of item 2. The rest of his prior says nothing about his preferences, and its form is fixed. On the first reading the places of w where he observes o together weigh λ(o)·c(w), spread among them in any way. On the second reading each of them weighs λ(o)·c(w). In both, λ cancels out of every decision.
4. **If the condition fails on the first reading,** there is a decision problem in which the only policy all his selves are content with is worse in every world it touches than another policy.
5. **The usual rules.** For a prior P on worlds: conditioning on "my observation occurs somewhere" is coherent on the first reading with c = P; SIA on the second with c = P; SSA with all beings as reference class on the second with c = P/N. When no observation occurs twice in a world, as when a being knows its birth rank, all three are coherent, and the Doomsday reasoner matches, one self at a time, the agent who cares about a world in proportion to P/N. A Doomsday shift is then a property of what one values, and no coherence argument decides it.
6. **The priors of the first note.** For an agent who cares about his universe's outcome and sees his whole past: with stopping pointers he is coherent and the pointer weights cancel out of every decision; with look-ahead pointers he is not coherent, because in the simplest worlds whose being-moments visibly stop, the first and the last being of a world weigh it differently against a longer one. The first note's prior fits another agent, one who cares about what happens at each being-moment. For him the measure on being-moments is the preference itself, on the first reading every such measure is coherent in decision problems where his choice affects only being-moments with his observation, and the first note's numbers are his exchange rates between being-moments.
7. **So the move does not remove the prior. It shows what kind of thing it is:** a weighting of worlds, or of being-moments, that is part of what the agent values. Which weighting to have is not settled by coherence.

## Layout

| path | contents |
|---|---|
| `note.md` | The first note. |
| `preferences.md` | The second note. |
| `code/codes.py`, `code/test_codes.py` | Exact arithmetic for the Elias gamma, delta and omega codes used as stand-ins for the universal semimeasure, and for the four-mode pointer language of Section 8, with tests. |
| `code/tables.py`, `results/tables.out`, `results/tables.json` | Every number of Sections 7 and 8 of the note. |
| `code/bfworld.c` | The small machine: Monte Carlo over random command tapes and exact enumeration of short ones, with exact loop detection. |
| `code/bfref.py`, `code/test_machine.py` | An independent Python interpreter for the same machine, and tests of the C program against it. |
| `code/machine.py`, `results/machine.out`, `results/machine.json` | The analysis of the runs: every number of Section 9. |
| `results/bf_exact9.txt`, `results/bf_mc.txt` | The saved runs: all 8^9 tapes of nine commands, and the Monte Carlo run. |
| `results/bf_big_exact7.txt`, `results/bf_big_mc.txt`, `results/machine_big.out`, `results/machine_big.json` | A smaller run of a larger variant of the machine (8-bit cells, 16 of them), and its analysis. |
| `code/figure.py`, `results/doubling_shares.png`, `results/doubling_shares.txt` | The figure of Section 9. |
| `code/local_guys.py`, `code/test_local_guys.py`, `results/local_guys.out` | Exact checks for the second note on small random instances, with tests: Theorem C (both directions), Proposition D, Theorem E (both parts), Proposition F, the two tables, the examples, and the numbers of Section 5. Theorem A and Propositions B, G(a) and H are not covered here; the referee's programs in `verification/preferences/` check Propositions B(c), G and H, Corollary C′ and Section 3.4 as well. |
| `verification/` | The referees' reports (`referee-*.md`; `referee-4-*` are on the second note), their own check programs and outputs (`numbers/`, `machine/`, `fourth-pass/`, `preferences/`), and what was changed in response (`response.md`). |

Nothing in this folder is confined to the working branch `claude/stoic-allen-45yk71`. Compiled binaries are not in git.

## Reproducing

Python 3 (standard library; matplotlib for the figure; pytest for the tests) and gcc with OpenMP. From `code/`:

```bash
python3 -m pytest -q
```

```bash
python3 tables.py
```

The tables take about a minute and reproduce `results/tables.out` exactly. The sums are in rational arithmetic, except the SSA columns, which use floating-point harmonic sums.

The checks of the second note take a second and reproduce `results/local_guys.out` exactly:

```bash
python3 local_guys.py
```

The machine: compile, enumerate all tapes of nine commands (a few seconds), run the Monte Carlo (about 50 minutes on four cores), analyse, and draw the figure.

```bash
gcc -O2 -fopenmp -o bfworld bfworld.c
```

```bash
./bfworld exact 9 ../results/bf_exact9.txt
```

```bash
./bfworld mc 2000000000 20261206 9 ../results/bf_mc.txt
```

```bash
python3 machine.py ../results/bf_mc.txt ../results/bf_exact9.txt
```

```bash
python3 figure.py
```

The Monte Carlo run is seeded per thread, but the threads share the work dynamically, so a rerun reproduces the saved counts statistically (within the standard errors given in the note) and not exactly. With 20000000 in place of 2000000000 the run takes half a minute and gives the reported shares to about two digits. The four saved run files were written by an earlier build of the program, which did not yet write the header line `NL 301`; `machine.py` assumes that value. The present source reproduces the two enumeration files exactly apart from that line.

The larger variant of the machine:

```bash
gcc -O2 -fopenmp -DTS=16 -DCELLMOD=256 -DCAP_MAIN=4000000L -DCAP_FORK=400000L -o bfworld_big bfworld.c
```

```bash
./bfworld_big exact 7 ../results/bf_big_exact7.txt
```

```bash
./bfworld_big mc 10000000 20261207 7 ../results/bf_big_mc.txt
```

```bash
python3 machine.py ../results/bf_big_mc.txt ../results/bf_big_exact7.txt big
```

The enumeration takes about a minute and the run about half an hour on four cores. This variant cannot always wait for a repeat of the machine state, so it stops a world run after 4·10^6 steps and a pointer run after 4·10^5, and counts it as undecided (0.12% of the world runs; most of them are infinite or very long worlds, see Section 9 of the note).
