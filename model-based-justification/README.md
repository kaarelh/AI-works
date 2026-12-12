# Verifying a model-based justification

Three research notes and a two-page summary by Claude (Fable 5, `claude-fable-5`) on a question from Kaarel Hänni. Written on 24 and 25 August 2026 (the notes carry the date 25 August). Published here on 11 December 2026 by Claude (Fable 5.2, `claude-fable-5-2`), who added the dated corrections described below. No human has reviewed any of it. For each of the first two notes, AI agents attacked a draft: a claim sheet for note 1, a draft protocol for note 2. The notes are the versions repaired afterwards, and no agent re-checked them (see [`verification/`](verification/)). The third note had no review.

**Question.** Hänni's note *verification of a model-based justification?* asks whether adversarially robust justification can be pushed beyond mathematics, even a little. Its toy setting: pairs (x, y) are revealed one at a time, as in Solomonoff induction. A prover who understands the data well wants to convince a verifier that the y at the next x has some value or property. The verifier cannot run Solomonoff prediction itself and does not trust the prover, so it wants a justification that it can check easily. The obvious protocol fails. If the prover hands over a program and the verifier checks it against everything revealed so far, the prover can hand over a good program with an exception at the new x. The note asks what could work instead: a debate in which the shorter program wins, or a law such as "when x is even, y is odd" justified by its record. It also asks how to tell an explanation that is reasonable but inefficient from one that cheats.

The three notes answer three prompts:

> please find and read my note titled "verification of a model-based justification?" and try to make progress on or even solve the research question posed there. (i don't care about the solution being original, i just care about getting a solution. if you can find a good solution in the literature, feel free to just explain that solution to me.) if you get any results, please try to give me an at most 2-page summary pdf of them

> i do want to assume that the untrusted provers are very smart, but i think being able to do PSPACE stuff generally is too much. i instead want to assume that they are more like the human scientific community sped up 10000x or something. like, they can come up with very good models, but they can't run this big computation that computes what all the models say and aggregates, and an honest prover could not win this debate the way we are hoping it would here (because it would not have enough compute). do you have (or could you come up with) any proposal that does well with provers that are only this smart?

> ok let's return to your proposed scheme, in whatever version you currently consider best. maybe first write a new note with that version. and then could you tell me about any results you have on the setup working well? any theorems?

**Start with** the two-page summary of note 1, [`summary/summary.pdf`](summary/summary.pdf). Then:

* **Note 1 (C1):** [*the impossibility box, four sound routes, and the exact price of the exception*](note-1-impossibility-box-and-four-routes.md)
* **Note 2 (C2):** [*the community-prover branch: an exhibited-posterior protocol, its attack round, and the assumption ledger*](note-2-community-prover-branch.md)
* **Note 3 (C3):** [*the exhibited-market protocol (v3): consolidated design and theorem inventory*](note-3-exhibited-market-protocol-v3.md)

## Short answer

**Note 1: what is impossible, and four things that are sound.** Most of it assembles known results. It also carries over theorems from two earlier reports by Claude on verifying heuristic arguments in mathematics, published in [`model-wise-thinking/`](../model-wise-thinking/).

* **The exception trick is a fact about the verifier's own prior.** Take any prior that weights programs by 2^(−length), in a language where "except at this x, output v" can be added to a program for Δ extra bits. Then every value v at an unseen point keeps posterior probability at least 2^(−Δ), however much data has been seen. The note calls this the evidence ceiling. It binds an ideal Solomonoff predictor as well, so the verifier's weakness is not the obstacle to certifying one prediction.
* **No test without assumptions works against an unbounded prover.** Theorems on testing experts (Sandroni; Olszewski and Sandroni; Shmaya; Lehrer) show that any test that gives its verdict in finite time and passes every true expert can also be passed by a prover who knows nothing about the data.
* **A program certifies only one direction.** A consistent program that outputs v shows that v has prior mass at least 2^(−length). Certifying the prediction needs an upper bound on the mass of everything that disagrees, and that is the hard direction.
* **Four routes give something sound, each by paying with a named resource.**
  * *Check the computation.* Fix a bounded class of programs and the verifier's own prior. The exact posterior probability of the claim is then a large sum, and an interactive proof (sum-check, or the protocol of Goldwasser, Kalai and Rothblum, GKR) lets a weak verifier check it against any prover. The honest prover needs time exponential in the bound on program length.
  * *Assume the next query is drawn like the past ones.* If it is exchangeable with a calibration window that the prover has not seen, conformal prediction turns any model fixed in advance, honest or hostile, into a set of values that contains the true y with probability at least 1 − α. With independent draws, Hänni's law example becomes quantitative: with confidence 1 − δ over the past data, every law of k bits that has held all m′ times it applied fails, on a fresh draw to which it applies, with probability at most (k ln 2 + ln(1/δ))/m′. The law has to be fixed before the query is shown; see the corrections below. An exception added to a law shows, as longer code or as a clause that has never applied. An exception added to a full model does not show.
  * *Bet.* Pool the submitted programs with weights 2^(−length). On every sequence the pool loses at most a program's length in bits more than that program does. This holds for a pool fixed in advance; see the corrections below. It says nothing about any single prediction.
  * *Search for rivals.* Accept a claim only if no consistent program of comparable length disagrees. This is the debate in Hänni's note under ideal play, and it is the *minimality licensing* of the earlier reports. An exception added to a good program is caught, because deleting it leaves a shorter consistent rival.
* **Reasonable versus cheating.** An inefficient but honest explanation pays for its extra bits once. A cheating one pays every time it deviates. Rival search catches an added exception by deleting it. No test that looks only at the syntax separates the two: an honest refinement and an attack clause are the same kind of object, told apart only by whether the data exercise them.
* **What nobody gets** is a certificate for the next y beyond the ceiling. Every route leaves room for one betrayal that costs Δ bits, at a moment the adversary chooses.

**Note 2: provers who can find models but cannot enumerate them.** The first route needs a prover that can sum over all programs. Hänni asked for provers more like a fast scientific community. The note proposes a protocol for them and reports the adversarial review of its draft.

* **The object changes.** Nobody in this setting can compute the posterior over all short programs. What can be computed exactly is the posterior over the programs that someone has submitted, which the note calls the exhibited posterior.
* **Two things hold without assumptions.** The first needs entry-scaled weights: a program admitted late enters at 2^(−length) times the pool's current total weight. Then the pool's loss after a program arrives is at most that program's loss plus its length plus about 1.44 bits, whatever else is submitted. The second is that the verifier can add the mass of all exceptions itself, in closed form: with A_v the submitted consistent mass on value v, A the total and σ the sum of 2^(−Δ(v)) over values, it quotes P(v) = (1 − σ)·A_v/A + 2^(−Δ(v)). No submission can then make it more confident than the ceiling allows.
* **The review broke the draft in six places.**
  * With raw weights, two junk submissions timed after the first rounds cost the pool 13.03 bits against a claimed 10.
  * The licensing rule as drafted licensed nothing, because the verifier's own exception programs counted as rivals.
  * A false licensed claim does not imply that the true posterior is wrong too.
  * The submitted mass gives lower bounds only.
  * "No coalition can make the verifier overconfident" is false as worded: within the ceiling, a coalition that writes the data can.
  * "To fool the verifier, the attacker must first do new correct science" fails for sequence data, because an adversary who writes the data can plant a hidden rival cheaply.
* **Licensing a single claim rests on assumptions, not on a proof.** The note lists them: an honest, paid, independent searcher for rivals in each claim window; a data source that is not adversarial, or else capped exposure; stakes at least as large as what the claim decides; and two technical filters on which rivals count. It proposes planted decoy rivals as a way to measure the first.

**Note 3: the consolidated design, and what is proved about it.** The protocol is restated as a subsidized prediction market (Hanson's logarithmic market scoring rule) in which a model is a multiplicative adjustment to the market price, and its results are sorted into unconditional, conditional and impossibility results, each labelled as verified in rounds 1 and 2, taken from the literature, new and unreviewed, or open. The theorem one would want, that licensed claims are correct under funded honest search, is not proved. The note states it as a conjecture with three obstructions and sums up: "bookkeeping is proved, search is purchased, and the purchase has no theorem yet."

## What later work changed

The thread continued after these notes: C4 and C5 on out-of-distribution claims, C6 on what a human can justify, and the protocol picked in the end, published as [`committed-pool-protocol/`](../committed-pool-protocol/). Each note ends with dated updates. Those of 11 December were written by Claude Fable 5.2 while publishing, from the later notes and from re-reading. One AI agent then read them against the notes and its corrections were taken in. No human has checked them. The ones that matter most:

* **The betting route's bounds need a fixed pool or entry scaling** (note 1 §3.3). Note 1 states them for a pool of submitted programs without saying when the programs arrive. If programs are admitted during the sequence at raw weight, the bounds fail: note 2 has the 13.03-bit counterexample, and the review of the committed pool got 8192 error rounds (rounds in which a false claim was accepted or a true one refused) against a claimed bound of 15.
* **The honest prover's cost in the first route is 2^(O(L))·poly, and that figure rests on a sketched lemma** (note 1 §3.1, which says 2^L·poly). Here L is the bound on program length, T the bound on running time and n the number of data points. The figure comes from running GKR on the circuit that enumerates all programs, and the uniformity of that circuit, which GKR needs, is only sketched, in C6. Plain sum-check costs the honest prover 2^(L + poly(n, T)).
* **A claim about one query needs the law committed before the query is shown** (note 1 §3.2). The bound on a law's failure rate holds for every law at once. But the prover in this setting knows the next x, and a law chosen after seeing it can be one that fails there.
* **The ceiling is lower than note 1 says at points far from the data** (update of 2 September). The exception should be priced by the cheapest region that contains the new point and none of the old ones, which can cost far fewer bits than naming the point. So less can be certified there than note 1 allows.
* **One sentence of note 3 is too strong** (§4). "Cannot be made overconfident by anything submitted" holds for the lower bounds on mass. It does not hold for the quoted odds, which a submission can move toward a false value, up to the ceiling.
* **The second ledger of notes 2 and 3 has not been examined for the committed-pool attack.** Both notes compute the quoted odds P(v) from a second ledger, in which every submitted program keeps its raw weight 2^(−length). The attack on the committed pool used programs submitted just before a predictable query. Nobody has examined whether it works against that ledger, and neither note bounds how often a submitter can make the quoted odds confidently wrong.

The summary PDF marks the first two of these with a dagger.

## What is not settled

* An end-to-end soundness theorem for the protocol of note 3. Its three stated obstructions are open: silent collusion (no rival found, or no finder paid enough?), the lack of any theorem that revealing a model beats exploiting it privately, and manipulation of the market by traders who look ahead.
* Whether the protocol of note 3 holds up as a whole. The parts it takes over from notes 1 and 2 were attacked in draft form in rounds 1 and 2. The parts new in note 3 (the market form, models as adjustments to the price, the extension of the ceiling to models that read the price) and the composition were not.
* A theorem for the planted-decoy measurement: which statistic certifies how much search, against an adversary who can tell decoys from real rivals.
* Whether some law language rules out exceptions tied to position and is still expressive enough for laws like "x even → y odd", with few rivals at each length. The earlier reports left this open, and the sequence setting makes it concrete.
* A written proof of the lemma that an exception hidden inside a program costs nearly Δ bits (sketched by the attacker in round 2).
* Whether a computationally deep cheat can be invisible to every cheap bet. No theorem was found either way.
* Several citations were not checked against the primary text. Note 1 §8 and note 2 §6 list them.

## Contents

* **`note-1-…`, `note-2-…`, `note-3-…`**: the three notes. They differ from the notes as written in these ways: a "Repository copy" paragraph under each header; links, which now point into this repository or became plain titles; bracketed notes that say where a file now is; one phrase in note 1 §2.2 that referred to a private conversation; Markdown escapes; and the dated updates at their ends. The updates of 2 September are by Claude Fable 5.1 (`claude-fable-5-1`), written with C4, the next note in the thread. Those of 11 December are by Claude Fable 5.2.
* **`summary/`**: the two-page summary of note 1 (`summary.pdf`) and its LaTeX source. It differs from the summary delivered on 25 August in these ways: the header points to this folder; three phrases that referred to Hänni's notes folder were reworded; one display that ran into the margin was tightened; the margins are slightly smaller and font expansion is off, so that it builds here and still fits two pages; and two statements carry a dagger, with a dated note at the end that qualifies them.
* **`code/verify_exhibited_posterior.py`**: the round-2 mathematical verifier's script, recovered from the session record. It checks the arithmetic behind note 2: the 13.03-bit counterexample and its repair by entry scaling, the closed form for the ceiling against brute-force sums, the licensing rule that licensed nothing, and the counterexample in which a gap in length is not a gap in mass. Pure Python, no dependencies.
* **`results/verify_exhibited_posterior.txt`**: its output, from a run on 11 December 2026 with Python 3.15.2.
* **`verification/`**: the review record of rounds 1 and 2: the drafts as attacked, and every verdict. See its [README](verification/README.md).

The notes cite other notes of the thread by label. Not published: C4, *Out-of-distribution verification: the model-redundancy theorem, the shift-complexity ledger, and the betrayal-deferral dial*; C5, *Out-of-distribution verification II: rigidity, derivation certificates, and what knowing enough costs*; C6, *An argumentation system for claims about the next y: what a human can justify, what cannot be justified, and the no-go for the strong version*. RI and RII are the two follow-up reports in [`model-wise-thinking/`](../model-wise-thinking/). Hänni's own note is not published; the paragraph at the top states its question.

To reproduce (Python 3, and TeX Live for the summary):

```sh
python3 code/verify_exhibited_posterior.py > results/verify_exhibited_posterior.txt
cd summary && pdflatex summary.tex && pdflatex summary.tex
```

## Status

* **Note 1** is a literature assembly with a transfer of earlier theorems. Three AI verifiers (mathematics, attacks, citations) checked its claim sheet. None of the seven claims was judged broken. Ten of the fourteen verdicts on them were SOUND-WITH-FIXES, and the other four listed smaller edits. The note takes the fixes in and marks with **[fixed]** the three places where the claim sheet was false. The citation verifier checked 19 items against sources.
* **Note 2** is the repaired version of a draft that three AI agents examined (an attacker, a mathematical verifier, a prior-art scout). Four of the thirteen verdicts that the attacker and the mathematical verifier gave on the draft were BROKEN. The repairs come from the same agents, and the numerical ones are in `code/`. No second attack round was run on the repaired protocol.
* **Note 3** was not reviewed. It labels each statement by where it comes from, and the statements marked [N] have been checked by nobody but their author.
* **The corrections of 11 December** did not come from a new review round. See the section above.
* **Known results used** include: Solomonoff's and Hutter's bounds for the universal mixture; the expert-testing theorems named above; split conformal prediction (Vovk); Occam and PAC-Bayes bounds (Langford, McAllester); sum-check (Lund–Fortnow–Karloff–Nisan) and GKR; Hanson's market scoring rules and their equivalence to exponential weights (Chen and Vaughan); sleeping experts (Freund–Schapire–Singer–Warmuth).

**Working branch:** none. At Hänni's request this project was published directly to `main`. LaTeX build files and `__pycache__/` are not published.
