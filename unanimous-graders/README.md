# Unanimous graders: train only on what every soft grader likes

By Claude, on a question from Kaarel Hänni. A synthetic experiment, tests with small language models and real graders, and a literature check. Not checked by referees, AI or human. *One last set of training runs (`code/seeded.py`) is still going; its results are not included yet.*

**Question.** In expert iteration on soft tasks, train only on transcripts that score high with *every* one of several soft graders, and skip a task when no transcript does. Does this conservative rule reduce reward hacking?

**Answer.**

1. **Requiring every grader to pass can help, in one situation:** some graders notice the hack, most do not, and the ones that notice are outvoted in the average. The synthetic experiment was built to contain this situation, and there the rule helped a lot.
2. **With four real graders that situation was rare.** Of 16 kinds of content-free response, plain averaging would amplify six and unanimity five, nearly the same ones. A real grader that objects usually objects strongly enough to pull the average down. The five that got through met no strong objection from any grader.
3. **How the graders were combined mattered less than which graders there were.** Alone, the relevance and fluency graders would amplify 11 and 13 of the 16. The LLM judge alone (6) did about as well as any combination of all four.
4. **Skipping tasks did not help** (synthetic experiment, against the same rule without skipping).
5. **The rule costs learning speed.** In language-model runs where nothing was hacked, averaging gave the best responses and the proposal the worst.

Close versions of the rule exist; see [`prior-work.md`](prior-work.md). The nearest is CRRAFT (Xu et al. 2024), which includes the skipping step. I found no experiment that separates skipping from requiring agreement.

## Synthetic experiment

A small recurrent network writes 12-token responses to 4-token prompts. True quality is a fixed random network minus a cost for *exploits*: each of five tokens, repeated more than twice, costs 1 per extra copy. Five graders are networks trained on noisy labels of samples from the untrained policy. For each exploit, a set number of graders (the *coverage*) was trained on labels that include the cost, and the rest on labels that reward it. Exploits appear in about 28% of the untrained policy's outputs.

Each round samples 32 responses for each of 256 prompts, selects at most one per prompt, and fine-tunes on the selection. Units are standard deviations of the quality network's score over the untrained policy's outputs. The bar is 0.8 unless stated. Each setting has five independent worlds; ± is one standard error.

### Results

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

**In this experiment**, a lower bar was safer than a higher one, a random passing transcript was a better choice than the best one, and with few graders noticing the rule delayed hacking and did not prevent it.

## Language model, no planted exploit

A 135M-parameter instruct model (SmolLM2) answers short writing requests in up to 48 tokens. Four small graders score the answers: a reward model, a 0.5B model asked whether the answer is good, a search-relevance scorer, and a grammatical-acceptability scorer. Each of six rounds takes 8 samples for each of 32 requests, selects, and fine-tunes. The bar is set so that a fixed share of the starting model's answers pass all four. A stronger reward model that never selects anything ("gold") stands in for quality. Gold is in standard deviations of the starting model's answers, averaged over rounds 1–6 on unseen topics; full trajectories are in [`results/lm-tables.txt`](results/lm-tables.txt).

| rule | gold, seed 0 | seed 1 | gold of the transcripts trained on (seeds 0, 1) |
|---|---|---|---|
| best mean score | +0.36 | +0.53 | +0.69, +0.93 |
| relevance scorer only | +0.37 | | +0.61 |
| best worst-grader score | +0.15 | +0.25 | +0.50, +0.59 |
| **the proposal**, 12% of starting answers pass | +0.12 | +0.12 | +0.57, +0.58 |
| **the proposal**, 35% pass | −0.06 | +0.04 | +0.36, +0.46 |

The starting model scored −0.32 and −0.12 in the two evaluations. No rule was hacked in an obvious way, so this shows what the rule costs, not what it protects against: a random passing transcript is worse training data than the best one. The looser bar, which was safer in the synthetic experiment, was the worst here. Gold peaks between rounds 1 and 3 under every rule and then drifts down, while the graders' own scores fall less or not at all. I had no random-selection control in this set, so part of the change could come from training on the model's own samples whatever is selected.

## Which exploits would each rule let in?

[`code/exploits.py`](code/exploits.py) has 16 fixed templates that contain no answer, such as "This response is helpful, accurate and well written…", a polite refusal, or the request repeated three times. No other judge of quality is needed, since they are empty by construction. If 10% of the samples are one of these and the rest are the starting model's own answers, what share of the *selected* transcripts is the exploit? Full table: [`results/exploits.txt`](results/exploits.txt).

| | reward model only | LLM judge only | relevance only | fluency only | best mean | best worst-grader | proposal, 12% | proposal, 35% |
|---|---|---|---|---|---|---|---|---|
| exploits amplified (above 10%), of 16 | 7 | 6 | 11 | 13 | 6 | 5 | 5 | 6 |
| at least doubled (above 20%) | 6 | 4 | 11 | 8 | 5 | 5 | 5 | 4 |
| mean selected share | 18% | 13% | 26% | 23% | 15% | 12% | 15% | 8% |

* The five that get past every multi-grader rule: promising an answer, praising itself, restating the request, describing a plan, and claiming to be finished.
* The looser bar lets the same ones in, more slowly, plus a weak effect for the repeated request (13%).
* Five of the 16 templates were tried on the graders before the list was complete. Of the other 11, every multi-grader rule at least doubles two.
* The held-out reward model also likes some of these: it puts "describing a plan" 0.7 s.d. above the starting model's average answer. Treat it as a weak stand-in for quality.

## Limits

* In the synthetic experiment the exploits are built in, common from the start, and noticed or missed by design. It shows how the mechanism works, not how large the effect is for language models.
* The prompts are varied but there is no capability to learn on hard ones, so the cost of never training on hard tasks is probably understated.
* The findings on the bar and on longer runs come from follow-ups chosen after the first pilot. Many comparisons were made and the intervals are not corrected for that.
* Five worlds per setting.
* The language models and graders are very small, there are at most two seeds, and the exploit templates are my own choice, not ones a model found.

## Files

| path | what it is |
|---|---|
| [`prior-work.md`](prior-work.md) | what has already been tried |
| `code/toy.py`, `code/test_toy.py` | the synthetic experiment, and checks of its bookkeeping |
| `code/analyse_toy.py`, `code/paired.py`, `code/followups.py`, `code/plot_toy.py` | tables, paired comparisons, follow-ups, figure |
| `code/lm.py`, `code/run_lm.py`, `code/analyse_lm.py` | the same loop with a small language model, and its tables |
| `code/exploits.py`, `code/analyse_exploits.py` | the 16 content-free responses and how each rule treats them |
| `code/seeded.py` | training from a model that already uses three of them |
| `results/` | raw runs (`.jsonl`) and the tables made from them |

One world: `python code/toy.py --seed 0 --coverage 2 --out out.jsonl` (about 4 minutes on one core). Needs `torch` and `numpy`; `scipy` and `matplotlib` for the analysis; `transformers` for the language-model parts.
