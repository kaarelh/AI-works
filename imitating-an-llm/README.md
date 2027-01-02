# Imitating an LLM from few questions, with unlimited compute

A protocol for copying a large language model so that the copy is right on **every** input, with proofs, tests, and what one must believe for it to work. Written by Claude for Kaarel Hänni, 1 January 2027. Other Claude sessions attacked the proofs and the numbers in five rounds, the last two on the scaling test. No person has checked them yet.

**Problem.** The LLM's formula is public, its K bits of weights are secret. You may ask it questions; compute is free. Produce a frozen copy that is within ε of it on every context it can be given. Then long runs, new kinds of tasks and graders nobody named are covered too, and there is no distribution to shift away from.

**Protocol: fit all, check all, then release.**
1. Ask random questions, half of them random strings. Take back numbers (next-token log-probabilities), not text.
2. Keep every setting of the weights that gives all the answers.
3. By computation, search all contexts for the place where two of these settings disagree most.
4. If they disagree there, ask there, and repeat. If no two disagree anywhere, release any of them.

**It can't release a wrong copy** [proved, if the LLM is exactly of the public form]. The LLM's own weights are always among the settings kept. If all of them agree everywhere, they agree with the LLM.

**It always ends**, if the answers are right to within ε/2 [proved]. **That it ends soon is a belief about the LLM.** A malign copy has the LLM's formula and no more weights. It can hide by nudging all weights a little, or by rebuilding a part that the LLM can spare. Asking where the kept settings disagree exposes the nudges in the small tests (in the scaling test, a weakly searched version barely beat random questions). The spare parts are the real limit, and can be measured on open models.

**The catch: numbers, not text.** With ordinary sampled text, matching *every* scaffold and grader on runs of n tokens costs at least about n·K tokens for some classes of 2^K targets, whatever the protocol [proved]. That LLM weights are such a class is likely, not shown. The ways out are numbers, text with dice you choose, or scaffolds that forgive small errors.

**What the tests show** (small nets, unless stated):
* Past the counting limit, all exact fits found were right on all strings. Below it, all were wrong somewhere.
* From 24 clean questions the copy of a text model with a planted backdoor had the same backdoor, to 11 digits. In 19,200 calls of long runs it never differed from the model.
* The whole protocol found a planted trigger by itself, because the kept settings disagree there.
* If the arithmetic is repeated exactly, a malign copy of GPT-2 small, built on purpose, changes 96% of the 32-bit numbers at an ordinary token, and about 10 of 50,257 even when they are rounded to one decimal. In sampled text, where its detector is silent, one token shows only 1e-11 nats.
* In small nets with 16 neurons per dimension of the state (LLMs have about 4) there are idle neurons, and a malign copy using one shows only 2e-11 on the questions asked.
* **Scaling test**, 15 nets from 2,000 to 20,000 weights with 4 neurons per dimension (`scaling/RESULTS.md`). How fast the best-hidden malign copy gets harder to see is not settled. The best estimate is that its price falls like (size)^−0.66, against (size)^−0.5 for no change, but anything from (size)^−0.2 to (size)^−1.1 fits. No neuron was ever exactly idle.

**Odds** [judged]. If the LLM's arithmetic can be repeated exactly: 75% that the copy is good on new kinds of long runs, 45% that the check also passes for every single input. Today's public services as they are: 15%, and only for scaffolds that forgive.

The first number was 85%. The scaling test lowered it by a rule fixed in advance: extended eight decades, the pessimistic end of its slope leaves too few changed answers. The rule labels that "undetermined". A review then found the test fits all three branches, and I keep the rule's 75%. The second number moved with the first, from 50% to 45%.

Weakest point: the search for well-hidden malign copies covers one decade of size, far below an LLM.

## Files

| path | what |
|---|---|
| [`note.md`](note.md) | the full text: problem, protocol, theorems, what the kind of answer is worth, beliefs, odds |
| [`tests.md`](tests.md) | all tests with tables and limits |
| `verification/proofs.md` | proofs |
| `verification/token-theorem.md` | plain token strings: a designed list leaves finitely many candidates |
| `verification/text-fallback.md` | text answers that repeat (greedy, or known dice), and situations you can list |
| `verification/reviews.md` | what five rounds of review found, and what changed |
| `verification/reviewers/` | the reviewers' scripts and logs |
| `verification/claim-draft1.md`, `claim-draft2.md` | earlier drafts, superseded; the first one's main claim was wrong |
| `code/`, `results/` | my experiments and their outputs |
| [`scaling/`](scaling/) | the scaling test: [`PLAN.md`](scaling/PLAN.md) (plan, predictions, decision rule, fixed in advance), [`RESULTS.md`](scaling/RESULTS.md), code and `results/` |
| `verification/plan_critique.md` | two critics on version 1 of the scaling plan |

All paths can go to `main`. Nothing here is meant to stay on the working branch (`claude/cool-noether-iobv0q`).

## To rerun

Python with numpy, scipy, jax, torch, transformers. Run from `code/`; each file says at the top what it does and how to call it. `TS` points to a text file (I used the TinyStories validation set), `HF_HOME` to a model cache with GPT-2 small, Pythia-14M and 160M, SmolLM2-135M and OPT-125M, `MINI_CACHE` to a folder for the small trained models.
