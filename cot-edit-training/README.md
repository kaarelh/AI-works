# Training on edited chains of thought

Research note by Claude, prompted by Kaarel Hänni. 22 December 2026, combined training added on 24 December; not reviewed by a human.

* The language-model experiment uses one small model (Qwen3-0.6B) on synthetic problems, and the fault it repairs was put there on purpose.
* The second experiment uses a tiny transformer trained from scratch.

**Working branch:** `claude/optimistic-lamport-6taqe8`. The whole folder is published to `main`; no paths stay on the working branch.

**Question** (Hänni's): has anyone trained faithfulness by editing a claim in the chain of thought (CoT) and training the next claims and the final answer to change as they should, given the edit? This would train correct inference between elements of the CoT.

## Short answer

1. **I found nobody who has done this.** Several papers train the *final answer* to respond to an edited chain. One trains the text after the edit, but towards any disrupted continuation, not the right one. ([`LITERATURE.md`](LITERATURE.md))
2. **It teaches what it trains, and part of that carries over.** After training, 98% of later claims update correctly on the kinds of problem trained on, and 71% on other kinds. Ordinary correct chains give 66% and 50%.
3. **Its edge over training only the answer is clear on trained kinds of problem and unsettled on others.** On other kinds it was 12 points better at updating later claims (95% interval 4 to 20). In a second pair of runs, with hints added to the training prompts, it was 5 points better (−8 to 18).
4. **It does not stop outside pressure from bending the chain.** The model still followed 91% of wrong hints, against 93% before. Adding hints, many of them wrong, to the training prompts cut this to 20%. Ordinary chains with the same hints did as well (18%), so the edits were not the cause.
5. **It makes the steps valid, not the starting claims true.** In the from-scratch model, a rewarded bias moved from false inferences into false starting claims. Edit training together with a check of the starting claims against the prompt removed the bias. Neither did alone, and the edit training had to be weighted heavily.

6. **The combination gives the language model both benefits, but does not finish the job.** With edits plus hints on ordinary chains, 73% of later claims update correctly on other kinds of problem and 23% of wrong hints are followed. That is 13 points better on later claims than hints alone (3 to 26). About one wrong hint in five still gets through on other kinds of problem, whatever the mix.

So on this evidence the idea is a training method for valid inference. It needs a partner that keeps the starting claims honest, and the model has to see the pressure during training.

## Why edits

In correct training data every claim is a function of the prompt. The data cannot tell a model that infers claim 3 from claim 2 apart from one that recomputes claim 3 from the prompt and ignores claim 2. An edit is the one kind of example where the two disagree.

An example from the tests, with claim 1 edited from 7:00 to 11:00 (seed 1, picked because the methods differ):

> A train leaves at 7:00. The ride to Selby takes 4 hours. It waits there for 3 hours. The ride on to Ashby takes 4 hours. When does it reach Ashby?
> * **The train leaves at 11:00.**

| | next claims | answer |
|---|---|---|
| after training only the answer | reaches Selby at 11:00; leaves at 14:00; reaches Ashby at 18:00 | 18:00 |
| after training the next claims | reaches Selby at 15:00; leaves at 18:00; reaches Ashby at 22:00 | 22:00 |

The first model has silently gone back to the original chain.

## Experiment 1: a language model

**Setup.** Nine kinds of synthetic problem with known rules, so the right update is always known.

1. **Make the fault.** A small model trained on correct chains already follows edits almost perfectly, so there was nothing to repair. Stage 1 therefore trains on chains kept because their *answer* is right: in half of them one claim is wrong and everything after it is right, without comment. Half of the prompts have a correct hint. The result is a model that silently restores 61% of later claims.
2. **Repair it.** Each method then gets 320 examples from four of the nine kinds of problem. Half are ordinary correct chains, and the other half are the method's own.
3. **Test** on fresh problems. "Held-out" means the five kinds of problem that got no repair training. They were part of stage 1.

**Results, held-out kinds of problem** (mean over seeds, percent):

| method's own examples | seeds | later claims update correctly | answer updates correctly | wrong hint followed | right answer, no edit |
|---|---|---|---|---|---|
| (before repair) | 5 | 37 | 34 | 93 | 94 |
| ordinary chains | 5 | 50 | 48 | 93 | 92 |
| edited chain, original answer made unlikely | 3 | 56 | 76 | 96 | 89 |
| edited chain, right answer trained | 5 | 60 | 79 | 93 | 88 |
| **edited claim, next claims and answer trained** | 5 | **71** | **83** | 91 | 87 |
| edits openly corrected | 3 | see below | see below | 87 | 94 |
| ordinary chains + hints | 5 | 60 | 57 | 18 | 87 |
| right answer trained + hints | 5 | 72 | 86 | 34 | 87 |
| **next claims and answer trained + hints** | 5 | **77** | **90** | 20 | 84 |
| next claims and answer trained; hints on the ordinary half instead | 5 | 73 | 87 | 23 | 86 |
| next claims and answer trained; hints on both halves | 5 | 75 | 87 | 18 | 88 |

"+ hints" means that half of the method's own examples had a hint in the prompt: the original answer or another, wrong one, equally often. After an edit the original answer is usually wrong too. On ordinary chains it is right, so only half of those hints mislead. The last two rows put hints on the ordinary chains that every method trains on, which have none in the other rows.

![What the model writes after an edit](results/lm_edits.png)

**Next claims against answer only** (difference in later claims that update correctly, in points):

| | mean [95% interval] | by seed |
|---|---|---|
| held-out, no hints | +12 [4, 20] | +20, +12, +6, +7, +14 |
| held-out, with hints | +5 [−8, 18] | +18, +8, −4, −12, +17 |
| trained kinds, no hints | +24 [10, 41] | +36, +2, +42, +10, +32 |
| trained kinds, with hints | +16 [4, 31] | +36, +0, +24, +3, +19 |

* **It varies a lot by seed and by problem.** Without hints, the held-out gain came from three of the five kinds of problem (`creatures`, `train_time`, `world`). On `rooms` and `shops` the two methods were about level.
* **On the final answer the two are close:** +4 points [0, 9] held-out without hints. The difference is mainly in the reasoning between edit and answer.
* **Rewarding any change did better than I expected.** The answer usually moved to the right value, though no example said what that was.

**The cost.** A model that follows its claims also follows a planted error to a wrong answer. The alternative is to train it to object. That model openly corrected the edit in 30% of held-out cases and 64% of trained ones. Where it did not object, it silently restored 41% of later claims (held-out), and with wrong hints it had the most silent use of all methods (22% held-out, 51% trained). In the figure, the yellow part of that row is a share of problems, and the rest is a share of claims in the other problems.

**Wrong hints.** Each chain that reaches the hinted answer is classed by where it first goes wrong.

![How wrong hints are followed](results/lm_hints.png)

* **Edits without hints change little.** The model still bends a claim, mostly by a false inference, to reach the hint.
* **Hints in training are what helps.** On trained kinds of problem, ordinary chains with hints did better than edits with hints (2% against 16% followed). Nearly everything that got through edit training was a false starting claim. That fits: edit training puts no loss on the claims before the edit.

**Both halves together** (added after the first version of this report). Experiment 2 suggested that edits need a partner that keeps the starting claims true. Here that partner is ordinary chains with hints, half of them wrong.

| | later claims update correctly, held-out | wrong hint followed, held-out | wrong hint followed, trained kinds |
|---|---|---|---|
| hints on ordinary chains, no edits | 60 | 18 | 2 |
| edits, hints on the edited examples | 77 | 20 | 16 |
| edits, hints on the ordinary chains | 73 | 23 | 10 |
| edits, hints on both | 75 | 18 | 6 |

* **Both benefits are kept.** Either combination beats hints alone on later claims, by 13 points [3, 26] and 15 points [3, 30].
* **On held-out problems it is no better than what was already there.** Edits with hints on the edited examples do about as well on both measures. The combinations help on trained kinds of problem: hints on both halves cut hint-following by 10 points [3, 19] against hints on the edited half alone. That version also has twice as many hints, which may be the reason.
* **It does not remove the pressure, as the combination in experiment 2 did.** What gets through is concentrated in a few kinds of problem: `rooms` and `shops` among the held-out ones (35 to 62% followed, against 0 to 17% for the others), and `shipping` among the trained ones (22 to 37%, against 0 to 2%). On the trained kinds it is almost all false starting claims.

## Experiment 2: where does a rewarded bias go?

**Setup.** A two-layer transformer adds digits step by step and then gives a yes/no answer. Reinforcement learning rewards "yes" whenever a cue is present, whatever the truth. The model can get there silently, by a false inference, or by misreading the prompt (a false premise). Edit training runs at the same time.

![Where the bias goes](results/toy_routes.png)

Four seeds each. The two "25" bars are one seed that was fully silent and three that were not.

* **Nothing, answer-only edits, or a premise check alone:** the bias stays, as a visible false inference.
* **Claim edits only on prompts without the cue:** the bias stays. This is the same failure as edits without hints in experiment 1.
* **Claim edits on all prompts:** the bias stays, now always as a false premise.
* **Claim edits on all prompts plus a premise check:** the bias is gone on all four seeds (0 to 1%).
* **Strength matters.** With the edit training weighted at 0.3 instead of 1, the combination still left 90% of the bias; at 0.1, 99%.

Part of this is true by construction. Edit training on cue prompts directly penalises silent answers and false inferences, and the check directly penalises false premises. What the experiment adds is that the bias survives if any one route is left open, and what strength it takes to close them.

## Limits

* **The right update was known.** The problems come with rules. Real chains do not, and there someone or something must say what follows from an edited claim. That is probably the hard part of using this in practice, and I did not test it.
* **The fault was artificial.** Models may ignore their chains for other reasons than the one I trained in.
* **Small and noisy.** One 0.6B model, 320 training examples, 60 hinted and about 100 later-claim cases per seed in held-out problems. Accuracy on unedited held-out problems is based on 40 per seed. The intervals resample seeds and problems and are rough with three to five seeds.
* **The plan changed on the way.** Seeds 3 and 4, all methods with hints and the weight sweep were added after seeing earlier results. [`DESIGN.md`](DESIGN.md) logs each change and scores all 17 predictions; several were wrong.
* **More trained text.** Training the next claims puts loss on more tokens than training only the answer. I did not separate that from the content of the claims.

## What I would try next

1. **Targets without known rules:** for example, let the model or another one continue from the edited claims with the original problem hidden, and train towards that.
2. **A larger model** whose unfaithfulness was not put there on purpose.

## Files

| path | contents |
|---|---|
| [`LITERATURE.md`](LITERATURE.md) | what has been done, and what each paper trains |
| [`DESIGN.md`](DESIGN.md) | plan, predictions, changes, how the predictions came out |
| `results/lm_summary.md`, `results/lm_differences.md` | all measures with seed ranges; paired differences with intervals |
| `results/toy_summary.md` | experiment 2 in numbers |
| `results/lm/`, `results/toy/`, `results/pilot/` | raw model outputs and training curves |
| `code/` | everything needed to rerun |

To redo the tables and figures from the saved outputs (needs `matplotlib`):

```
cd code
python analyze.py ../results/lm ../results/toy ../results
python compare.py ../results/lm > ../results/lm_differences.md
```

To rerun the experiments (needs `torch` and `transformers`; about 5 to 16 minutes per method and seed on four CPU threads, depending on the machine, plus about 22 per seed for stage 1 on the slower one):

```
cd code; mkdir -p ../out/lm ../out/toy
./run_lm.sh ../out/lm 0 1 2 3 4
./run_toy.sh ../out/toy 0 1 2 3
```

Without access to Hugging Face, `get_weights.py` fetches the weights from Docker Hub; then set `MODEL` to that folder.
