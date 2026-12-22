# Unanimous graders: train only on what every soft grader likes

By Claude, on a question from Kaarel Hänni. A synthetic experiment and a literature check; a small language-model run is prepared but not done. Not checked by referees, AI or human.

**Question.** In expert iteration on soft tasks, train only on transcripts that score high with *every* one of several soft graders, and skip a task when no transcript does. Does this conservative rule reduce reward hacking?

**Answer so far, from the synthetic experiment.**

1. **Requiring every grader to pass helps, if some graders notice the hack and others do not.** If no grader notices it, every rule is hacked. If most notice it, averaging the graders does nearly as well.
2. **Skipping tasks did not help.** Against the same rule without skipping it was neutral or slightly worse.
3. **A lower bar was safer than a higher one.** The graders worked best as vetoes ("nobody objects"), not as a demand for high scores from all.
4. **Take a random transcript among those that pass, not the best one.**
5. **When few graders notice, the rule delays hacking and does not prevent it.**

Close versions of the rule exist; see [`prior-work.md`](prior-work.md). The nearest is CRRAFT (Xu et al. 2024), which includes the skipping step. I found no experiment that separates skipping from requiring agreement.

## Setup

A small recurrent network writes 12-token responses to 4-token prompts. True quality is a fixed random network minus a cost for *exploits*: each of five tokens, repeated more than twice, costs 1 per extra copy. Five graders are networks trained on noisy labels of samples from the untrained policy. For each exploit, a set number of graders (the *coverage*) was trained on labels that include the cost, and the rest on labels that reward it. Exploits appear in about 28% of the untrained policy's outputs.

Each round samples 32 responses for each of 256 prompts, selects at most one per prompt, and fine-tunes on the selection. Units are standard deviations of the quality network's score over the untrained policy's outputs. The bar is 0.8 unless stated. Each setting has five independent worlds; ± is one standard error.

## Results

![True quality over training for three selection rules at four coverage levels](results/toy.png)

Change in true quality after 20 rounds:

| rule | 0 of 5 notice | 1 of 5 | 2 of 5 | 4 of 5 |
|---|---|---|---|---|
| one grader, best score | −8.8 ± 0.4 | −8.8 ± 0.2 | −8.6 ± 0.4 | −9.6 ± 0.5 |
| best mean score | −8.2 ± 0.5 | −3.3 ± 0.4 | −3.9 ± 0.1 | +0.7 ± 0.3 |
| drop samples the graders disagree on, then best mean | −8.0 ± 0.4 | −3.2 ± 0.4 | −3.6 ± 0.5 | +1.1 ± 0.2 |
| best worst-grader score, no skipping | −8.6 ± 0.4 | −2.1 ± 0.2 | −0.2 ± 0.5 | +1.1 ± 0.2 |
| best worst-grader score, skip if below the bar | −8.6 ± 0.4 | −2.0 ± 0.2 | −0.8 ± 0.7 | +1.1 ± 0.2 |
| **the proposal**: random transcript that all graders pass, else skip | −3.9 ± 0.3 | −2.6 ± 0.1 | +0.4 ± 0.6 | +1.2 ± 0.2 |
| the proposal, also skipping tasks where at most 10% of samples pass | −3.7 ± 0.4 | −1.2 ± 0.5 | +0.9 ± 0.3 | +1.1 ± 0.3 |

**Skipping.** Slower training also means less hacking, so rules are compared at equal distance from the starting policy (KL). At 2 nats, skipping changed quality by −0.38 [−0.61, −0.14] at coverage 1, −0.33 [−0.54, −0.11] at coverage 2 and −0.14 [−0.22, −0.05] at coverage 4 (paired, 95% intervals), and by nothing measurable at coverage 0. Skipping the same number of tasks at random did as well or better. After 20 rounds no difference was clear. A likely reason: on a skipped task the best worst-grader transcript is poor but usually free of exploits, so it still teaches the policy to avoid them.

**Strictness of the bar** (the proposal, after 20 rounds; [`results/bar-strictness.txt`](results/bar-strictness.txt)):

| bar | −0.4 | 0 | 0.4 | 0.8 | 1.2 | 1.6 |
|---|---|---|---|---|---|---|
| quality, 1 of 5 notice | | −1.4 ± 0.5 | −2.3 ± 0.1 | −2.6 ± 0.1 | −2.8 ± 0.1 | |
| quality, 2 of 5 notice | +1.1 ± 0.1 | +1.1 ± 0.2 | +1.1 ± 0.3 | +0.4 ± 0.6 | −0.2 ± 0.6 | −0.8 ± 0.3 |
| outputs with an exploit, 2 of 5 notice | 4% | 5% | 13% | 32% | 48% | 59% |

**Rare passes are suspicious.** At coverage 1 in the first round, 34% of the passing transcripts had an exploit on tasks where 1 of 32 samples passed, and 9% on tasks where more than half did. Skipping tasks with few passes improved the proposal at coverage 1 (+1.42 [+0.01, +2.83] after 20 rounds; +0.56 [+0.39, +0.73] at 2 nats) and made no clear difference elsewhere.

**Delay or prevention?** Over 60 rounds with 4 of 5 graders noticing, nothing was hacked. With 2 of 5, more than half of the outputs had an exploit in 2 of 5 worlds under the proposal, 4 of 5 under the best worst-grader score, and 1 of 5 with the pass-rate condition added.

## Limits

* The exploits are built in, common from the start, and noticed or missed by design. The experiment shows how the mechanism works, not how large the effect is for language models.
* The prompts are varied but there is no capability to learn on hard ones, so the cost of never training on hard tasks is probably understated.
* The findings on the bar and on longer runs come from follow-ups chosen after the first pilot. Many comparisons were made and the intervals are not corrected for that.
* Five worlds per setting.

## Files

| path | what it is |
|---|---|
| [`prior-work.md`](prior-work.md) | what has already been tried |
| `code/toy.py`, `code/test_toy.py` | the synthetic experiment, and checks of its bookkeeping |
| `code/analyse_toy.py`, `code/paired.py`, `code/followups.py`, `code/plot_toy.py` | tables, paired comparisons, follow-ups, figure |
| `code/lm.py`, `code/run_lm.py` | the same loop with a small language model; so far run only on tiny random models, to test the code |
| `results/` | raw runs (`.jsonl`) and the tables made from them |

One world: `python code/toy.py --seed 0 --coverage 2 --out out.jsonl` (about 4 minutes on one core). Needs `torch` and `numpy`; `scipy` and `matplotlib` for the analysis; `transformers` and `peft` for the language-model version.
