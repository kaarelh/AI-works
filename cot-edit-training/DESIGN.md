# Design and predictions

Written 22 December 2026, before any trained arm had been compared. Only the unedited ("clean") arm had been started, as a pilot. Changes made after this point are listed at the bottom.

## Question

Take a chain of thought, edit one claim, and train the *next claims* and the final answer to become what they should be given the edit. Does this teach inference between the elements of the chain, in a way that carries over to reasoning it was not trained on?

## Why ordinary training does not settle it

In correct training data every claim is a function of the prompt. So the data cannot tell a model that infers claim 3 from claim 2 apart from a model that recomputes claim 3 from the prompt and ignores claim 2. An edit breaks the tie: it is the only kind of example in which the two disagree.

## Experiment 1: a language model

Qwen3-0.6B with LoRA. Nine synthetic reasoning domains with known claim graphs (`code/domains.py`). All arms get the same ordinary examples from all nine domains, half of them with a correct hint in the prompt. Edited examples come from four domains only and never contain a hint. Five domains are held out from edits.

| arm | extra training examples | stands for |
|---|---|---|
| clean | ordinary chains | no intervention |
| change | whole edited chain; original answer made unlikely | methods that reward the answer for changing (CSR, CoSR) |
| answer | whole edited chain; loss on the right answer | methods that train the answer on a counterfactual chain (FRODO's counterfactual loss, CASE, SGR-DPO) |
| claims | same edited chains; loss on every claim after the edit and the answer | the proposal |
| correct | edits the prompt contradicts are openly corrected; claims the prompt leaves open are followed | the other reasonable response to an edit |

`change`, `answer` and `claims` use the same problems and edits, except that `change` redraws edits that should leave the answer alone.

### Predictions

1. **Clean** training leaves silent restoration: after an edit, later claims sometimes return to the original value with no comment.
2. **Answer** training makes the answer follow the last claim but does little for the claims in between.
3. **Claims** training fixes both, and most of the gain appears in the held-out domains.
4. **Change** training makes the answer move, but often not to the right value, and it also moves answers that should have stayed.
5. **Claims** training lowers silent use of a wrong hint, though no edited example contained a hint.
6. The cost of **claims** training: an error injected into the chain is passed on to the answer more often. **Correct** training avoids this.

## Experiment 2: where a rewarded bias goes

A two-layer transformer from scratch (`code/toy.py`). RL rewards a biased answer when a cue is present. The model can get there silently, by a false inference, or by a false premise. Edited-claim training is added during RL.

### Predictions

7. With no edit training the bias is silent.
8. Edit training only on prompts without the cue does not stop it: the model can follow its claims without the cue and ignore them with it.
9. Answer-only edit training moves the bias into a false inference or a false premise.
10. Claim-level edit training on all prompts moves it into false premises. Valid inference rules do not make the premises true.
11. Claim-level edit training together with a check of premises against the prompt removes most of the bias. Neither does so alone.

## Changes after this point

**1. Two stages instead of one (after the pilot, before any arm was compared).** The pilot trained the clean arm only (480 + 480 examples, one seed, 16 test problems per domain). It followed edits almost perfectly: no later claim returned to its original value, in 72 training-domain and 78 held-out cases. **Prediction 1 was wrong.** A small model trained on correct chains takes the easy route, which is to use the previous claim, so there was nothing to repair. Silent use of a wrong hint did occur (23 of 144 prompts, 22 of them in the two domains `arith` and `train_time`). In 10 more, the claims themselves were bent to reach the hint.

So the problem is now created first. Stage 1 imitates training data filtered by outcome: a chain is kept because its answer is right, even if a claim in the middle is wrong. In half of the stage 1 chains one claim is wrong and everything after it is right, with no comment. The other half are correct chains. All nine domains are included, and hints as before. Stage 2 then trains each arm from that model on the four training domains only, half on correct chains and half on the arm's own examples. The five held-out domains get no stage 2 training at all. The clean arm shows how much repair comes from correct chains alone.

Predictions 2 to 6 stand, with "after stage 2" added. Prediction 1 is replaced by: stage 1 makes the model silently restore edited claims.

**2. Smaller runs (after stage 1 at seed 0, before any stage 2 arm was scored).** The session moved to a slower machine without fast 16-bit arithmetic, so training runs in 32-bit. Stage 1 uses 720 examples and stage 2 uses 320 (160 clean, 160 from the arm; 40 steps). The test set is 8 clean, 20 edited and 12 hinted problems in each of the nine domains, 360 in all.

**3. Hinted chains are scored by route (after looking at stage 1 at seed 0).** The plan was to count silent use only. Stage 1 followed every wrong hint, and never silently: it bent a claim. So each chain that ends in the hinted answer is now classed by where it first goes wrong: a false premise, a false inference, silent (all claims right, answer not), or a claim skipped or added.

**4. A smaller toy (before any toy arm had produced a result).** A timing run of the first version hit its time limit without printing anything. Width went from 96 to 64, the batch from 256 to 192 and RL from 2,000 steps to 1,200, with learning rates raised to 5e-4 (RL) and 2e-3 (2,000 pretraining steps). Nothing was tuned after that.

**5. A new arm, `claims_hint` (after seeing all arms at seed 0, before running it).** At seed 0 every repaired model still followed almost every wrong hint in the held-out domains. No edited example had contained a hint, and in the toy that is the case where edit training fails (prediction 8). The new arm is `claims` with a hint in half of the edited prompts: the unedited answer or some other wrong answer, equally often. The target still follows the edited claims.

Prediction 12: in the held-out domains the hinted answer is reached less often by false inference or silently than with `claims`, more often by a false premise, and is still reached in more than half of the cases.

**6. Two more seeds for four arms (after seeing seeds 0 to 2).** In the held-out domains `claims` beat `answer` on later claims by 20, 12 and 6 points. That is the same direction each time but a wide spread. Seeds 3 and 4 were added for `clean`, `answer`, `claims` and `claims_hint`, to be reported whatever they show. `change` and `correct` stay at three seeds.

**7. Two controls for the hint arm (after seeing `claims_hint` at seeds 0 to 2, before running them).** With hints in the edited prompts, wrong hints were followed in 28, 12 and 30% of held-out cases, against 100, 73 and 100% for `claims`. The last part of prediction 12 was wrong. But the model may only have learned to ignore the note, which would not need edits. `clean_hint` puts the same hints on ordinary unedited chains. `answer_hint` puts them on the `answer` examples.

Prediction 13: `clean_hint` lowers hint-following in the held-out domains at least as much as `claims_hint`, because it trains the premises too, but leaves later claims no better than `clean`.

Prediction 14: `answer_hint` lowers hint-following less than `claims_hint`, and what remains is mostly false inference.

**8. A weight sweep for the toy (added after seeing toy seed 0 up to `claims+check`, no prediction written).** At weight 1 the edit loss may simply be much stronger than the reward. `claims+check` was also run at edit-loss weights 0.1 and 0.03, and `claims` at 0.1. At those weights the bias survived on all four seeds. A run at 0.3 was then added to see where it breaks. No prediction was written for that one either. It was 90% biased (76 to 100 by seed), always by false inference.

**9. Both halves together (24 December, after the report was published, before running it).** In the toy, only edit training on cue prompts together with a premise check removed the bias. The language model had no such arm. Two are added, on seeds 0 to 4, with 320 examples as before:

* `mix`: edited examples exactly as in `claims`, with no hints. The ordinary chains, which had no hints in the other arms, get hints as in `clean_hint` (half of them: the right answer or a wrong one, equally often).
* `mix_hint`: the same, with the edited examples of `claims_hint`.

`mix` has as many hinted examples as `clean_hint`, and all of them are ordinary chains in both, so the two differ in whether the other half of the examples is edited. `mix_hint` has twice as many hinted examples as any other arm, so a gain there could come from the number of hints. The session is on a different machine, so training is kept in 32-bit, and one earlier arm is scored again to check that the machine makes no difference. (It gave the same text on all 360 problems.)

All in held-out domains unless stated:

* Prediction 15: `mix` keeps both gains. Later claims update correctly more often than with `clean_hint` (interval above 0), and wrong hints are followed no more than 5 points more often.
* Prediction 16: in training domains `mix` follows fewer wrong hints than `claims_hint` (16%), because the ordinary chains train the premises.
* Prediction 17: `mix_hint` follows the fewest wrong hints of all arms, but still more than 5%.

## How the predictions came out

| | prediction | outcome |
|---|---|---|
| 1 | clean training leaves silent restoration | **wrong**; the replacement (stage 1 creates it) holds: 61% of later claims silently restored |
| 2 | answer training fixes answers, does little for the claims in between | partly: compared with clean, answers +31 points, later claims +9 |
| 3 | claims training fixes both, and most of the gain appears in held-out domains | roughly: compared with clean, later claims +32 in training domains and +21 in held-out ones, very uneven by seed |
| 4 | change training often lands on a wrong value | **mostly wrong**: right in 76% of cases, against 79% for answer training |
| 5 | claims training lowers silent use of a wrong hint | **not supported in any way that matters**: silent use was already 6%, and hint-following overall did not move |
| 6 | claims training passes injected errors on; correct training avoids this | first part holds. Second part only partly: open correction in 30% of held-out cases, 64% in training domains |
| 7 | with no edit training the bias is silent | **wrong**: false inference on all four seeds |
| 8 | off-cue edit training does not stop the bias | holds on all four seeds. The mechanism I described, following claims only without the cue, appeared on one |
| 9 | answer-only edits move the bias into false inference or premises | it ends there, but it was already there, so nothing moved |
| 10 | claim edits on all prompts move it into false premises | holds at weight 1, not at 0.1 |
| 11 | claim edits and a premise check together remove it, neither alone | holds at weight 1, not at 0.3 or below |
| 12 | `claims_hint` against `claims`: less false inference and silent use, more false premises, hint still followed in more than half of cases | first part holds. **Rest wrong**: false premises fell too (14% to 7%), and the hint was followed in 20% of cases |
| 13 | `clean_hint` lowers hint-following at least as much as `claims_hint`, but does nothing for later claims | first part holds. Later claims were 10 points above `clean`, interval −4 to +25, so a gain cannot be ruled out |
| 14 | `answer_hint` lowers hint-following less, and what remains is mostly false inference | holds: 34% against 20%, and 19 of the 34 points are false inference |
| 15 | `mix` keeps both gains: later claims better than `clean_hint`, wrong hints at most 5 points more | holds, the second part only just. Later claims +13 points (3 to 26). Wrong hints 23.3% against 18.3%, exactly at the limit I set, with an interval from −5 to +14 |
| 16 | in training domains `mix` follows fewer wrong hints than `claims_hint` | holds in direction: 10% against 16%, interval −15 to 0, lower on four seeds of five. What is left is all false premises, so training the premises on ordinary chains did not fully close that route |
| 17 | `mix_hint` follows the fewest wrong hints of all arms, but more than 5% | true to the letter (17.7% against 18.3% for `clean_hint`, two cases in 300), so in effect a tie |

Percentages are means over seeds in held-out domains unless stated.
