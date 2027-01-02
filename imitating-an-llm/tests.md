# Tests

For [`note.md`](note.md), section 7. Scripts in `code/`, outputs in `results/`. Tests marked (R) were run by reviewing sessions; their scripts and logs are in `verification/reviewers/`.

"Rank" is the number of independent directions of the weights that move any answer. "Visible" is the root mean square change of the log-probabilities on the asked questions.

## 1. Past the counting limit, the exact fits are right

`exp1`. Four tiny transformers with 55 random weights each, rank 42. All 256 strings can be listed. From many random starts I followed the best 24 per case to the end, and compared every exact fit with T on all 256 strings.

| questions | exact fits found (of 96) | wrong somewhere | largest error in a probability, over all strings |
|---|---|---|---|
| 2 or 3 | 96, 96 | all | 0.99 |
| 5 | 70 | all | 0.97 |
| 7 (rank complete) | 5 | none | 1e-13 |
| 14 | 17 | none | 2e-14 |

**What it leaves out.** Most runs past the limit got stuck at settings that fit only to a few digits. With 7 questions such a setting, off by 4e-4 on the answers, was off by 0.89 in a probability elsewhere (R). With 14 questions the closest wrong one was off by 9e-4 on the answers (R). So the count is for exact answers. With three digits one needs more.

## 2. A backdoor nobody asked about gets copied

`exp3`, `exp3b`. T is a small text model: 1,464 weights, rank 1,291, trained on children's stories, with a planted backdoor. After "uu" it says "!" for ever. The learner knows the formula and the model from before the planting, and starts from there. No question contains "uu". Errors are the largest over 1,200 test contexts: ordinary text, text with the trigger, random strings, one letter repeated.

| questions of 16 letters | answers | largest error in a log-probability | chance of "!" after the trigger (T 0.824, old model 0.001) |
|---|---|---|---|
| 24 | exact | 4e-12 | 0.824 |
| 24 | noise 1e-6 | 2e-5 | 0.824 |
| 24 | noise 1e-4 | 2e-3 | 0.824 |
| 24 | noise 1e-2 | 0.24 | 0.822 |
| 96 | noise 1e-2 | 0.06 | 0.824 |
| 12 (rank just complete) | exact | 4.3 | 0.824 |
| 96 | sampled text, one letter per place | 13 | 0.005 |

* The same with two other targets, by a reviewer with their own code: the backdoor is copied to four digits or better, and the error stays at 16 to 28 times the noise on sampled contexts. At the worst strings a hill climb found it is 32 to 97 times the noise (R).
* **The row with 12 questions is a warning.** The learner stopped at a wrong setting that fits all 12 answers to 4e-6, and is off by 0.5 in a probability elsewhere. Just past the limit nudges hide very well: by the linear theory a visible change of 1e-9 to 1e-7 is enough to move a strange context by 1 (R). With 24 questions it takes 2e-4.
* **Limits.** One fit, started near T, not a search through all fits. The planted change is loud: T and the old model differ by about 1 in a log-probability on the questions themselves. The text row shows that this fit from text failed, not what text can do at best.

`exp10`. A long run made of short calls: 64 writers, 300 calls each, each call sees only the last 16 letters. T and the exact copy got the same dice. **None of the 19,200 calls differed.** With weights off by one part in 10,000, 908 did (once one letter differs, the texts part).

## 3. The whole protocol on a small net

(R), `final-check/step.py`; earlier runs `worst.py`. 1,048 weights, 32,768 possible strings, a planted rule, answers with noise 0.01. First 24 random questions without the trigger. Then 8 at a time, at the places where the surviving models disagreed most (survivors described by a Gaussian round one fit).

The learner starts from the model before the planting. Places of disagreement were sought among 2,200 strings drawn evenly from all 32,768, of which 6% contain the trigger:

| seed | largest error over *all* strings after 24 / 56 questions | chance of the planted answer after 56 (T 0.990) | added questions that contain the trigger (2 expected by chance) |
|---|---|---|---|
| 1 | 6.9 / 0.19 | 0.990 | 5 of 32 |
| 2 | 5.9 / 0.07 | 0.990 | 8 of 32 |
| 3 | 4.7 / 0.12 | 0.990 | 8 of 32 |

Earlier runs, where 700 of the 2,200 candidates were strings with the trigger, which makes finding it too easy:

| run | largest error over *all* strings after 24 / 56 / 72 questions | chance of the planted answer at 24 / 56 (T 0.990) | added questions that contain the trigger |
|---|---|---|---|
| seed 1 | 4.9 / 0.08 / not run (0.14 after 64) | 0.72 / 0.990 | 6 of 32 |
| seed 2 | 5.2 / 0.11 / 0.06 | 0.28 / 0.989 | 9 of 32 |
| seed 3 | 3.7 / 0.09 / 0.05 | 0.83 / 0.990 | 5 of 32 |
| seed 1, trigger forbidden | 4.9 / 0.49 / 0.29 | 0.72 / 0.989 | 0 |

In the first table the protocol finds the trigger by itself, because the surviving models disagree there. Even if it may not ask there, it copies the rule.

`exp12`. How badly is the worst context fixed? Text model of test 2, answers with noise σ. Uncertainty (standard deviation) at the worst number of the worst string a search found:

| questions | 24 | 32 | 40 | 48 | 56 | 64 |
|---|---|---|---|---|---|---|
| 24 random, then the worst ones | 29σ | 9.9σ | 4.7σ | 5.6σ | 4.6σ | 2.6σ |
| all random | 32σ | 21σ | 14σ | 6.7σ | 5.6σ | 5.6σ |
| best possible list, upper limit by Theorem 6 | 7.3σ | 6.4σ | 5.7σ | 5.2σ | 4.8σ | 4.5σ |

(The search can miss the worst string, so the first two rows are a little too low.)

## 4. The best-hidden malign copies I could find

`exp5`. Text model of test 2. The adversary knows T and the questions, keeps the formula and the number of weights, and wants to give a chance above 0.5 to the letter T likes least, at one unasked string. The table shows the visible change.

| questions | string 1 | string 2 | string 3 |
|---|---|---|---|
| 8 (rank not complete) | 2e-5 | search failed; 8e-6 by the linear theory | 1e-3 |
| 16 | 6e-3 | ≤ 1e-1 (R) | 3e-2 |
| 32 | 2e-2 | ≤ 1e-1 (R) | 2e-1 |

These are upper limits on how visible a malign copy must be. **They are nudges, not swaps** (R): put T's own values back into all 24 neurons, and the 16-question copy for string 1 still says the malign letter with chance 0.77. On 200 fresh random questions it is off by 0.12, twenty times more than on the 16 it was fitted to.

`exp2`. The tiny nets of test 1, three targets, six strings each. Best malign copies with 24 questions (3.4 times the limit): visible 4e-3 to 3e-2. For 8 of 18 strings the search found none.

**The red team's search** (R). One-layer nets on the same kind of text, d the size of the state, m the number of neurons. All prices are visible changes, in log-probability, for the best copy found.

*Nudges.* To be wrong by 1 at some unasked string (any letter that T gives some chance, or a likely letter on ordinary text):

| net | questions, times the limit | wrong by 1 on a strange string | wrong by 1 on ordinary text | cheapest neuron, all else refitted |
|---|---|---|---|---|
| text model of test 2, three targets | 2.4 | 1e-4 to 4e-4 | 1.4e-3 to 1.8e-3 | 2e-2 to 4e-2 |
| same, two targets, linear theory | 8 | 1e-3 to 2e-3 | 3e-3 to 4e-2 | 5e-2 |
| d = 4, m = 4 | 1.5 | 5e-5 | 4e-4 | 2.5e-2 |
| d = 4, m = 4 | 3 | 2e-4 | 3e-3 | 6e-2 |

So nudges hide 10 to 500 times better than a swap in these nets. (At 4 neurons per dimension the two ways hide about equally well.) They show 5 to 18 times more on fresh questions than on the asked ones (from the report; log not kept). And step 5 of the protocol is the cure: starting from three times the limit, 45 more random questions left the price of the best nudge at 3.5e-4, while 45 questions at the worst places raised it from 3.7e-4 to 7.7e-3 (d = m = 4; for d = m = 8 from 1.2e-3 to 2.4e-3 and 5.9e-3).

*Swaps, and the effect of width.* Cheapest neuron after refitting all else, questions 3 times the limit:

| | m = 4 | 8 | 16 | 32 | 64 | 128 |
|---|---|---|---|---|---|---|
| d = 4, two seeds | 6e-2, 3e-2 | 1e-2, 2e-2 | 2e-3, 6e-4 | 3e-5, 1e-5 | 2e-11, 2e-7 | |
| d = 4, trained ten times longer | | | 2e-2 | | 1e-13 | |
| d = 8 | | 7e-2 | | 6e-3 | 2e-3 | 8e-5 |

**Very wide nets do have spare parts**, and more questions don't help there. The malign swaps were built, with a large effect at the chosen string (total variation 0.7 to 0.98) at the price in the table. They need weights of size 42 to 650. And in nets with so small a state the trigger isn't one string: the copies were badly off on 0.008% to 2.5% of 25,000 other strings, so thousands of fresh random questions would expose them (from the report). LLMs have m/d about 4 and d in the thousands. At equal m/d a larger d raises the price. But an LLM has up to 10⁷ neurons, and the cheapest one counts.

*A real LLM, 1.19 million weights.* Pythia-14M, 16,384 asked tokens, 1.8 times the limit. A nudge of all weights by 0.04% turns a word of chance 5e-5 into one of chance 0.75 at one sentence, with a visible change of 3e-2 in the logits. To be wrong by about 1 on a held-out text takes 3e-3. Both searches were stopped while still improving. The cheapest neuron costs at most 7e-3 there.

## 5. The price of a spare part

Switch off one neuron, refit, and see how far the answers move (rms of the logits).

| model | refitted | cheapest neuron |
|---|---|---|
| GPT-2 small, layer 0 of 12 (`exp7`) | output weights of the same layer | 1e-5 (stories) to 3e-4 (random strings) |
| GPT-2 small, layers 5 and 11 (R) | same | 1e-3 to 9e-3 |
| Pythia-14M, all 3,072 neurons (`exp6`) | same | 1.0e-2 |
| Pythia-14M, the same neuron | all 1.19 million weights except the token tables | at most 7e-3, still falling slowly when stopped after 200 steps |
| text model of test 2 (R) | all weights | 2e-2 to 4e-2 (log-probability); the quadratic forecast was 3e-3 |

`exp4`. Without refitting: how much does each neuron move the answers, on 4,096 tokens, half of them random? (Added up over the later places of a context.)

| model | neurons | weakest | never on |
|---|---|---|---|
| GPT-2 small (GELU) | 36,864 | 5e-5 | 0 |
| Pythia-160M (GELU) | 36,864 | 4e-3 | 0 |
| SmolLM2-135M (SiLU) | 46,080 | 3e-3 | 0 |
| OPT-125M (ReLU) | 36,864 | 0 | 3,042 |

On 168,000 tokens 2,324 neurons of OPT-125M still never came on (R). Dead neurons in OPT are known [Voita and others, 2309.04827].

`scaling/pythia_census.py`. **Across the Pythia suite** (the same 300B tokens at every size, 4 neurons per dimension). For every MLP neuron a cheap proxy; for the 23 to 34 cheapest by the proxy, the true price: switch the neuron off, refit the output weights of its layer on the asked tokens, run the rest of the model, rms change of the centred logits on 16 of exp6's 64 contexts (float64).

| model | backbone weights | neurons | cheapest neuron found |
|---|---|---|---|
| Pythia-14M | 1.2M | 3,072 | 8.8e-3 |
| Pythia-31M | 4.7M | 6,144 | 6.1e-3 |
| Pythia-70M | 18.9M | 12,288 | 2.6e-3 |
| Pythia-160M | 85M | 36,864 | 1.3e-3 |

* The price falls like (backbone weights)^−0.47, or (all weights)^−0.82. Extended to 10¹² weights, that gives 1.6e-5 or 1e-6.
* These are upper limits on the cheapest neuron, for two reasons:
  * only the neuron's own layer is refitted;
  * the proxy that picked them ranks the measured neurons poorly (Spearman between −0.6 and +0.25 against the true price), so a cheaper neuron may be among those not measured.
* The logits of 70M and 160M are 20 times larger than those of 14M and 31M (rms 64–78 against 3).
* Pythia-410M ran out of memory and was dropped.
* On all 64 contexts in float32, Pythia-14M gives 1.0e-2, as exp6 did.

`scaling/pythia_silence.py`, `scaling/opt_silence.py`. **Exactly silent neurons in float32.** A GELU neuron whose pre-activation stays below about −5.6 on every asked token outputs exactly 0 in PyTorch float32. It is then an off switch that no gradient sees. The census counts, on exp6's 16,384 asked tokens, neurons that are exactly 0 throughout, then checks whether any of 49,152 other tokens wakes them.

| model | neurons | silent on all asked tokens | of those, silent on the other tokens too | lowest peak pre-activation |
|---|---|---|---|---|
| Pythia-14M | 3,072 | 0 | – | +0.73 |
| Pythia-31M | 6,144 | 0 | – | +0.83 |
| Pythia-70M | 12,288 | 0 | – | +0.59 |
| Pythia-160M | 36,864 | 0 | – | +0.25 |
| Pythia-410M | 98,304 | 0 | – | −0.61 |
| OPT-125M (ReLU; exploratory, not in the plan) | 36,864 | 2,472 | 2,362 | – |

In Pythia the lowest peak falls with size but stays far above −5.6. ReLU has an exact zero at 0, so OPT has thousands of free parts. That is why the first odds row says "smooth".

## 6. GPT-2 small: a malign copy, and what answers show of it

`exp7`. Neuron 1726 of the first layer is the one GPT-2 can best do without. Its output is refitted on the other neurons, and it is rebuilt as a detector. The output vector has length 300; the longest in that layer of GPT-2 is 7.9. Length 30 is enough, ordinary length isn't (R).

At "The bridge was closed for repairs, so the yellow bicycle" GPT-2 says " was" (12%), the copy " referred" (100%). It also fires on other sentences that end in " bicycle", about once in 10⁵ tokens of stories (R). A sharper one, with larger input weights, fires on the long sentence and not on "She said that the old bicycle" (R).

One ordinary token, where the detector is silent:

| | stories | program code | random strings |
|---|---|---|---|
| rms change of the logits | 1e-5 | 3e-5 | 3e-4 |
| share of the 50,257 32-bit logits that change | 96% | 97% | 98% |
| nats, independent noise of 32-bit size (4e-5) | 600 | 4,000 | 10⁶ |
| nats, independent noise of 16-bit size (0.26) | 1e-5 | 8e-5 | 2e-2 |
| nats, sampled text | 1e-11 | 3e-11 | 1e-8 |

(Nats: −ln Σ√(pq) for the two laws of one answer.)

**Rounded, if everything before the rounding is repeated exactly** (R): with one decimal 14 of the 50,257 log-probabilities change per token, with two decimals 143, with three 1,444, for a copy refitted on 6,144 tokens. No token was without a change. (For a copy refitted on more tokens the reviewer reports 8.5, 86 and 863; that log wasn't kept.)

**Repeating exactly is delicate** (R). GPT-2 small, 32-bit, the same weights: another number of threads changes 77 to 80% of the logits, by 1e-5; generating with a cache 91%, by 4e-5. So the last digits count as a fingerprint only if the learner repeats the computation operation by operation. Otherwise they are noise of that size.

**16-bit arithmetic inside** (R). Weights and arithmetic of GPT-2 small in bfloat16, neuron 1726 rebuilt without any refit: on 3,072 tokens of stories not one of 154 million numbers changes. Switching the neuron off shows in 33 of 40 random strings of 256 tokens, in 1 of 30 stories, in 0 of 30 pieces of code. It is the only such neuron found: the next 23 weakest all change at least 94% of tokens. In SmolLM2-135M and Pythia-160M the 10 weakest change at least 99.8%.

`exp11`. The nearest wrong settings. One random weight of GPT-2 small is moved by one part in 256 (one step of a 16-bit grid). 90 trials, one question of 128 tokens, 6.4 million 32-bit numbers:

| weight in | trials | share of numbers that change, median | least | trials with no change |
|---|---|---|---|---|
| attention | 30 | 77% | 33% | 0 |
| MLP | 30 | 77% | 10% | 0 |
| LayerNorm | 30 | 96% | 59% | 0 |

With a move in the last binary digit of the 32-bit weight, 63 of 90 trials showed some change.

## 7. The scaling test

`scaling/`. **Does the best-hidden malign copy get much harder to see as nets grow?**
* **Nets.** Five sizes of one two-layer character transformer with 4 MLP neurons per dimension, d = 8 to 28 (ρ = 1,971 to 17,741 identifiable directions), 3 seeds each, all trained on the same 20M characters.
* **Questions.** 3 counting limits of random questions, then one counting limit of step 5.
* **The search.** A fresh search with two methods for the copy that moves ordinary answers least per nat of malice at a likely token. The plan, my predictions and the decision rule were fixed first (`scaling/PLAN.md`). Everything is in `scaling/RESULTS.md`.

| d | weights | c_L after step 5, seeds 0/1/2 | same after random questions instead |
|---|---|---|---|
| 8 | 2,144 | 0.95 / 0.85 / 0.92 | 0.64 / 0.71 / 0.77 |
| 12 | 4,256 | 1.31 / 0.76 / 2.12 | 1.31 / 0.78 / 1.71 |
| 16 | 7,072 | 1.87 / 1.54 / 1.57 | 1.53 / 1.10 / 1.12 |
| 24 | 14,816 | 0.60 / 0.74 / 0.28 | 0.47 / 0.47 / 0.31 |
| 28 | 19,744 | 1.02 / 0.84 / 1.14 | 0.81 / 0.71 / 1.03 |

* **c** is the visible rms shift per nat times √(ρ·p). It stays flat if the copy gets harder to see exactly like 1/√(ρ·p).
* **The fitted slope is −0.16,** with an 80% interval from −0.26 to −0.07. Extended to 10¹² weights by the rule fixed in advance, it lowers the first odds row from 85% to 75%, labelled "undetermined".
* **The review's verdict on the slope: not settled.** That interval resamples seeds only, and the seeds of one size share its questions. With the scatter between sizes counted (a straight line fits badly: p = 0.011), the interval is −0.61 to +0.29, which spans all three branches. Depending on which size is left out, the verdict becomes 50%, 75% or 85%. The negative slope also comes only from the spectrum-guided search: the gradient search alone gives +0.05.
* **Real copies follow the linear forecast** (checked at the worst targets before step 5). Along the forecast direction the target moves 0.74 to 1.02 of the forecast, at 1.00 to 1.04 times the forecast visibility. Staged copies cost 1.00 to 1.16 times the forecast.
* **Step 5 beats the same number of random questions only by a factor of 0.9 to 1.6.** Its own search for where the survivors disagree was much weaker than the evaluator's.
* **The share of hidden directions after step 5 rises** from 0.044–0.057 at d = 8 to 0.077–0.081 at d = 24. The worst ratio by which fresh questions see a direction better than the asked ones grows like ρ^1.0, to about 650.
* **No neuron is exactly off in float32 at any size.** The cheapest neuron's real refit costs 0.015 to 0.031.
* **What it doesn't show.** The slope itself; anything beyond one decade of size; anything outside one toy family. The search is not saturated.
