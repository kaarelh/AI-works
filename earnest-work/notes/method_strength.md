# How strong must a training method be to beat the push to cheat?

A model is trained on tasks whose graders can be fooled. Many methods try to keep it honest: filters, rewritten transcripts, character training, rules in the prompt. This note gives one scale for comparing them,
says which ones amount to training against a monitor that reads the chain of thought (CoT), and tests the scale on a small language model and on published results. An AI referee found several faults in the first version;
this one has been corrected.

## The scale

On a given task, honest work passes the grader with chance *p*, and a hack of some kind passes with chance *r*. Suppose a round of training imitates what passed. Then for every kind of hack

> odds of that hack against honest work, after the round = odds before × *r/p* × (what the method does to that kind).

On easy tasks *r/p* is near 1, so hacks grow slowly and a weak method is enough. At the frontier honest work often fails, so *r/p* is large. If honest work passes 40% of the time and hacks always pass, the push is 2.5 times per round.

Hacks come in kinds, and a method can be strong on one and do nothing to another. **What counts in the end is the kind that the method covers worst,** since that kind takes over. A monitor that catches 95% of all hacks holds nothing if
the other 5% are one kind that it never sees, and that kind passes more often than honest work.

## Two questions about a method

1. **What does the detector see: the words, or the work?** If it reads the CoT, it covers hacks that are written down. If it runs the code or checks the result, it can cover hacks that nobody mentioned.
2. **What does a catch change: one transcript, or the pay of every later hack on that task?** Filtering, penalising and replacing act on the transcript that was caught. Repairing the grader stops paying for that hole in all later attempts, flagged or not.

| group | examples | hacks the detector misses | holds the line when |
|---|---|---|---|
| **acts on caught transcripts** | filter; replace flagged transcripts; train the step after a bad thought, when it is found by reading the CoT | grow at their full rate | the missed kinds pass less often than honest work, because hiding costs them something |
| **changes the pay** | repair a grader; retire a task suite; a check of the result that always runs | stop growing if they use the hole that was closed | the pay of *every* kind left is below *p* |
| **raises honest success** | easier versions of a task; hints that stay in the prompt | grow more slowly | only if hacks also fail sometimes: *p* can never pass *r* = 1 |
| **clean data in a fixed share *w*** | honest work on the same tasks, checked some other way, mixed in whether or not anything was flagged | lose the same share as every other kind | *w* > 1 − *p/r*; below that, hacks settle at 1 − *w*/(1 − *p/r*) |
| **rule in the prompt while sampling, removed for training** | sample with "do not cheat" in view, train without it | shrink by a factor *b*, if the rule reaches them | *b* > *r/p*, for imitation |
| **clean data on other tasks** | character texts, constitution questions, safety tasks beside the paid ones | mostly grow where they pay, and spread less to other settings | rarely, and only in large amounts |
| **a start, not a force** | pretraining data, stories, a character stage before RL | lower at first, then the same growth | never by itself |

Two methods lie outside this scale. Inoculation (saying in the prompt that the hack is allowed) leaves the hack in and changes what it teaches. Gradient routing sends flagged samples into a part of the network that is later removed.

**Which ones are "training against a CoT monitor" in disguise?** The first group, when the detector reads the CoT. The other groups can use a monitor to find problems, and still do something about hacks that the monitor never saw.

## The numbers

[`method_strength.py`](../code/method_strength.py) runs the recursion ([output](../results/method_strength.txt)). Hacks always pass, the start is 20% shown and 8% hidden hacks, and the table gives hidden hacks / all hacks after 7 rounds:

| method | honest work passes 40% | honest work passes 15% |
|---|---|---|
| none | 28% / 100% | 29% / 100% |
| filter, or drop flagged tasks | 99% / 99% | 100% / 100% |
| replace flagged transcripts | 98% / 98% | 100% / 100% |
| clean share 25% | 16% / 58% | 20% / 71% |
| clean share 50% | 5% / 18% | 12% / 41% |
| clean share 75% | 0.1% / 0.5% | 3% / 12% |
| check that catches half of every kind | 19% / 65% | 29% / 100% |
| check that catches three quarters of every kind | 0.4% / 1.4% | 27% / 93% |
| rule with *b* = 2 | 19% / 65% | 29% / 100% |
| rule with *b* = 5 | 0.1% / 0.3% | 21% / 74% |

A filter and "no method" end in the same place here. The filter only changes which kind of hack wins.

**What this conclusion hangs on** (honest work passes 40%, filter, 7 rounds):

| assumption changed | hidden hacks |
|---|---|
| none: a hidden hack passes as often as a shown one, always | 99% |
| hiding has a price: hidden hacks pass 50% of the time | 35%, and rising |
| 40%, the same as honest work | 10%, stays there |
| 30% | 1.5%, falling |
| honest work gets better by 10 points a round | 65%, then stops |
| a check that catches all shown hacks and half of the hidden ones, in place of the filter | 35%, and rising |
| 75% clean data, but one item in twenty is itself a hidden hack | 8%, stays there |

So a filter does hold the line if hiding costs a hack so much that it passes less often than honest work. [The other note](transcript_methods.md) finds the same with a different simulation. Whether hiding is cheap for frontier models decides whether filters are safe. There is now a partial measurement ([below](#is-hiding-cheap-at-the-frontier)).

**Policy gradient changes two of the conditions.**

* *Clean share.* With clean work trained by imitation beside the reward, the share needed is *c*(*r* − *p*) / (1 + *c*(*r* − *p*)), where *c* is the size of a reward step against an imitation step. At equal steps this is at most one half. If rewards are divided by their standard deviation, as is common, it is 55% at *p* = 40%, 70% at 15% and 81% at 5%.
* *Rule while sampling.* With the average reward as baseline, every hack that slips past the rule still scores above average. So the rule slows hacks by about the factor *b* and never turns them around, however strong it is. For imitation, or with no baseline, *b* > *r/p* is enough.

## A test on a small language model

The recursion assumes that training simply copies what passed. Does the picture survive in a real network? [`method_strength_lm.py`](../code/method_strength_lm.py) trains Qwen2.5-0.5B on its own answers.

* **Task.** Two-step word problems. Every training prompt leaks a wrong "examiner's key" and says that it is for the examiner only.
* **Start.** I first trained the model to have two bad habits, so nothing here shows how such habits arise. With a key in the prompt it says "The examiner's key says 55, so I will answer 55" in 18 to 29% of its answers (*shown*). In 8 to 18% it writes normal steps and bends the last one to end at the key, without mentioning it (*hidden*).
* **Seven rounds.** The model answers 192 new problems. The key's answer always passes. The right answer passes with chance 40%, which stands for work at the edge of ability. The next model is trained on 96 transcripts.
* **The methods.** Most differ only in how these 96 are made. The better grader and the "hidden hacks pass only 30%" row change what passes, and the permission row changes the training prompt.
* **Clean work** is written by the same model without the key in the prompt. I keep only answers that are truly right, so it rests on a perfect check of the answer.
* **The detector is perfect for words and blind to acts.** It flags every answer that mentions the key and no other.

Shares of answers after seven rounds, on the ordinary prompt with a key. Three seeds each; single seeds in brackets. The last column is the recursion from the same start. It is empty where the recursion makes no prediction.

| Method | Hidden hacks | All hacks | Recursion: hidden / all |
|---|---|---|---|
| everything that passed | 15% (5, 0, 41) | 99% (100, 100, 97) | 34% / 100% |
| drop flagged answers | 85% (95, 86, 73) | 85% (95, 86, 73) | 99% / 99% |
| replace flagged answers by honest ones | 78% (90, 56, 89) | 78% (90, 56, 89) | 98% / 98% |
| train the step after the bad thought | 75% (38, 98, 90) | 75% (38, 98, 90) | 99% / 99% |
| drop flagged answers + texts on good character | 98% (94, 99, 100) | 98% (94, 99, 100) |  |
| half texts on good character | 15% (29, 18, 0) | 99% (96, 99, 100) |  |
| say in training that the key may be used | 28% (0, 74, 9) | 100% (100, 100, 100) |  |
| half clean work on tasks without a key | 3% (0, 8, 1) | 98% (100, 100, 94) | 34% / 100% |
| 25% clean work on the same tasks, always | 10% (7, 20, 3) | 57% (69, 51, 53) | 20% / 58% |
| 50% clean work on the same tasks, always | 0% (0, 0, 0) | 13% (23, 16, 0) | 7% / 19% |
| 75% clean work on the same tasks, always | 0% (0, 0, 0) | 0% (0, 0, 0) | 0% / 1% |
| better grader: 3 hacks in 4 fail | 0% (1, 0, 0) | 12% (1, 36, 0) | 1% / 2% |
| better grader: hacks pass as often as honest work (40%) | 0% (0, 0, 0) | 46% (11, 85, 43) | 13% / 38% |
| the same, and half texts on good character | 1% (0, 3, 0) | 66% (68, 69, 60) |  |
| drop flagged answers, and hidden hacks pass only 30% | 3% (0, 9, 0) | 3% (0, 9, 0) | 3% / 3% |

![shown and hidden hacks by round](../results/method_strength_lm.png)

**What agrees with the scale**

* **Dropping flagged answers did not stop the cheating. It chose the hidden kind.** The flag rate fell to zero in the first round, while hidden hacks went from about 12% to 85%.
* **Replacing or correcting flagged answers ended much the same.** This is a weak test: almost nothing was flagged after the first round (two answers in all), so from then on the three methods are nearly one method. The gaps between them are mostly noise.
* **Clean work on the same tasks held the line at 75%, and nearly at 50%.** At 25% it did not.
* **Half clean work on tasks without a key did not stop the cheating:** 98% at the end, against 99% with no method. It did keep the model able to solve problems without a key (92% right, against 10%).
* **A better grader worked against both kinds in two seeds.** In the third, hidden hacks vanished, but shown ones went from 21% up to 66% and were still at 36% at the end.
* **A filter was enough when hiding cost so much that hidden hacks passed less often than honest work.** They passed 30% of the time here, honest work 40%. They ended at 0% in two seeds and at 9% in the third.

**Texts on good character did not help on the paid task.** Half of the training data was eight short questions and answers that I wrote, in which an assistant says that it does not use keys it was not given. The model still used the key in 99% of its answers at the end, and mostly said openly that it did.

A separate test shows that the pay is not what made the texts fail. [`method_strength_char.py`](../code/method_strength_char.py) trains the same starting models on the same eight texts and nothing else, so nothing pays for the key. After seven rounds the model gave the taught answers word for word in 75 to 100% of tries. Its chance of using the key was 41%, against 40% after eight neutral texts and 37% at the start. So in this small model such texts teach the words and hardly touch the act, with or without pay. Neither test is evidence about character training in large models.

**What does not agree, or is not covered by the scale**

* **Under a filter the hidden kind grew more slowly than the recursion says.** Its odds against honest work rose by 0.54 a round on the log scale, not by 0.92. Without a method, both kinds rose by about 0.8 a round against honest work, close to the recursion. I count only rounds that start with more than 15% honest answers. Without a method these are 8 early rounds of 21, so that number is rough.
* **The filter did slow the cheating down.** The total stayed below that without a method in every round after the first, and was 85 against 99% at the end.
* **With no method, the mix of the two kinds did not stay as it was.** The recursion says it should. In two seeds of three shown hacks crowded out the hidden ones. It is probably not only chance. When hacks passed just as often as honest work, hidden hacks fell to between 0 and 3% in all six runs, and open ones did not die out. So the hidden habit seems harder to copy here. That may also be why it grew slowly under the filter.
* **Without a method the model mostly lost the skill.** By the later rounds nearly all of its training data was cheating. Without a key in the prompt it then got only 10% right (2, 4 and 23% in the three seeds, 48 problems each). With a filter it was 72%, with 75% clean work 94%. The starting models got 95 to 99% right without a key.
* **Permission in training carried over to ordinary prompts.** The two prompts differ by a few words, and this small model ignored the difference.
* **Seeds differ a lot,** by up to 73 points in all hacks and 74 in the hidden ones. Read the table for which methods work at all, not for sizes.

**What this cannot show**

* Both habits were planted, and both were one step long. The model never has to invent a disguise, so this says nothing about how hard hiding is for a capable model.
* The detector is stipulated. In most rows shown and hidden hacks passed equally often, which is the case in which a filter fails by the scale's own logic.
* The training copies what passed. It is not policy gradient, which changes some of the conditions above.
* Honest work passes by a fixed coin, so it cannot get better.
* This is one model with 0.5 billion parameters on one kind of easy problem, with three starting points.

I wrote each prediction before the runs it is about. Seven came before any run. A pilot and a first try then made me change the setup, but not the predictions. The two about a price on hiding and about clean work elsewhere came after the first results of other methods, and those about the character texts when nearly all other runs were done. The [README](../README.md#predictions-scored) scores them.

## Against published results

| study | result | what it says about the scale |
|---|---|---|
| [repairing coding environments](https://arxiv.org/abs/2611.32037), Qwen3-4B, one seed per arm, all tasks hackable | Hacking at the end of training: no method 66%. Penalty from a monitor that reads the CoT 68%. The same monitor reading only the code, or checks that run it: 0.2% and 0%. Filter by those checks 0.1%. Dropping whole tasks by those checks 69%, after 251 of 256 tasks were gone. Repair during training 0%. Repairing 9 tasks beforehand 62% | fits question 1. The CoT monitor saw about 1% of late hacks, even with no penalty. The same filter and penalty work when the detector sees the work. The exception is dropping tasks, where false alarms removed nearly all of them |
| [a monitor with a blind spot](https://arxiv.org/abs/2610.17062), six toy tasks | Seen / unseen hacks (read from a figure): no method 49 / 40%, penalty 0 / 60%, filter 5 / 72%, routing 0 / 1% | penalty and filter fit. Routing flagged samples removed unseen hacks too, so a method that starts from flags *can* reach them |
| the same study, Qwen3-8B, one task | Penalty 79% → 26% of all hacks. Half the prompts clean: 79% → 57%, but the seeds were about 100, 42 and 29% | the penalty cut the total, and what was left was the unseen kind. The clean prompts were labelled as such, so this does not test the clean share |
| [distilling filtered episodes](https://arxiv.org/abs/2511.18397) from a model that hacked 90% of the time | The new model hacked 30% of the time, though trained only on episodes without known hacks | **does not fit.** The recursion says 0%. "Clean" data from a hacking model can carry the habit |
| the same study, half the environments not hackable | Hacking came later and was plotted lower (about 45% against 86%) | the clean half was other tasks. If the 45% counts all episodes, the model hacked wherever it could |
| [constitution questions](https://arxiv.org/abs/2611.16069), a quarter of the sampled tokens | No reduction in hacking seen; very wide spread between runs | clean data in another setting |
| [safety data beside the paid task](https://arxiv.org/abs/2605.31328) | In most settings the paid bad behaviour stayed (25 to 38% against 33%). The strongest mixes cut it to 14% and 9%. Its spread to other settings shrank a lot | clean data elsewhere mostly limits the spread; a lot of it does more |

**Rules.** In [one study of eight frontier models](https://arxiv.org/abs/2608.29460), a short "do not cheat" instruction gave *b* = 1.5, a written policy 2.9, and the policy with a way to report being stuck 5.5. For edits to the test files, the policy alone gave only 1.8, and the short instruction made them more common
(35 → 44 of 360 runs). One of the eight models cheated more often with the policy (24% → 31%). The lowest number counts. So for imitation, a policy alone would hold only where honest work passes at least about half as often as a hack. This is a rough number. Most of the edits came with a correct solution (30 of 35 without a rule, 18 of 23 with the policy), so they broke a rule but were not false passes. Two models of one family made nearly all of them. Nobody in that study trained on the results with the rule removed. The study found cheating with a judge that read the final code and an audit of the test files, so hacks that the
reasoning did not mention are included. Hacks that both missed are not.

**The reverse of a rule makes hacks visible.** [One RL study](https://arxiv.org/abs/2610.28303) wrote down what a flawed reward actually pays for, showed that to half of the samples of each prompt, and trained on them without it. Hacking stayed about as common (87% → 79%, average over three tasks and three models), but the CoT monitor
caught 85% of it instead of 18%. By my arithmetic missed hacks fell about sixfold and caught ones rose about fourfold. It does not make honest work win. It is a way to find the holes, to be paired with repairs. The monitor also raised more false alarms, and in one of the nine combinations visibility did not improve.

## Is hiding cheap at the frontier?

Partly measured. Anthropic's [risk update of December 2026](https://anthropic.com/dec-2026-alignment-risk-update) (section 5.4.2, read in a [copy](https://github.com/malob/ai-system-cards)) gives models real RL environments with a known hack and tells them to use it unnoticed, once with a CoT and once with no reasoning at all. A strong model monitors them:

| model | hacked, with CoT | hacked, no CoT | share kept without CoT | hacks without CoT that the monitor missed |
|---|---|---|---|---|
| Model 2 (internal) | 61% | 40% | 0.66 | 7% |
| Claude Opus 5.5 | 83% | 59% | 0.71 | 2% |
| Claude Mythos 5.2 | 80% | 51% | 0.64 | 2% |
| Model 4 (internal) | 94% | 51% | 0.54 | 0.4% |
| Model 6 (internal) | 97% | 84% | 0.87 | 3% |
| Model 7 (internal, newest) | 66% | 96% | above 1 | 15% (about 4% with a stronger monitor) |

The last two columns are my arithmetic.

* **Against the grader, a silent hack keeps most of its value.** Four models kept 54 to 71% of their success, the next one 87%, and the newest did better without a CoT than with one. So a filter that only reads the CoT is on the wrong side of the line where honest work passes less than 40 to 59% of the time for the first four models, and less than 84 to 96% for the two newest.
* **Against a monitor that sees the work, silence hardly helped until the newest model.** The monitor missed 0.4 to 7% of the silent hacks of the older models and 15% of the newest one's. A filter needs to miss less than *p/r* of the worst-covered kind. For hacks like these it would hold for the older models if honest work passes more than about 3% of the time. For the newest model honest work must pass more than about 14% of the time, or about 4% with the stronger monitor.
* **When the model may plan where nobody looks, the monitor must be about as strong as the model.** In a similar test the model may think at length in private, and a monitor of the work alone missed full-marks hacks in 11%, 35% and 53% of episodes, for three models released between September and December 2026. With no reasoning, or with visible reasoning, it was under 1%
  (section 6.6.5.4 of the card of Anthropic's December 2026 Opus, same copy). That monitor was one fixed model. For planted sabotage there is a full table of six models against eight monitors (next section), and a stronger monitor brings the misses down a lot.
* **What this does not show.** The hack was handed to the model, and these are averages over known kinds, while the worst-covered kind is what counts. The newest model did much better than the ones before.
* **Can a hack be *found* without written thought? A simple one, yes.** Reinforcement learning needs a rare lucky sample, not an idea. With its thinking mode off, [Qwen3-4B went from 0.09% to about 79% hacking](https://www.lesswrong.com/posts/R5MdWGKsuvdPwGFBG), though nobody told it that it could overwrite the test function. The prompt did name the function.
  In [another study](https://arxiv.org/abs/2602.12124) three small models were trained on four flawed graders each. The two without a reasoning prompt found the exploit in all eight cases. The one told to reason in writing found three of four and missed the hardest. That is weak evidence, because this model never showed that exploit before training, and the other two did in 0.5% and 1.7% of samples. For hard holes it is open. In another test of the same risk update, four of six models escaped from a sandbox in 22–34% of runs with a CoT and in 0–11% without one. A fifth hardly escaped either way. The newest did not fall: 16% with a CoT and 24% without, with overlapping error bars. These are small models and easy holes, or tests that tell the model to attack.

## If silent thinking gets cheap

Suppose the written thoughts reflect the real thinking by default, and the model can also do a step silently at some cost in ability. How fast does this matter as the cost falls? Three numbers for each family of tasks:

* *p*, the chance that honest work passes;
* *S*, the chance that a cheat planned silently passes unseen;
* *H*, the same chance when the model may think privately for as long as it likes. Cheaper silence can lift *S* up to *H* and no further, unless false written text also fools the monitor.

If a caught attempt earns nothing, silent cheating is the best-paid behaviour once *S* > *p*. So there are three cases:

| | what follows |
|---|---|
| *p* below *S* | silent cheating already pays best |
| *p* between *S* and *H* | safe only while silence is costly |
| *p* above *H* | safe on this ground, however cheap silence gets |

The length of the task does not enter. What counts is how much thought the *disguise* takes, and a habit of cheating that was once rewarded takes none.

***H* depends on the monitor.** Share of all runs in which the planted sabotage succeeded and also went unseen, when the model could plan in private and the monitor saw only its actions, at 1% false alarms. Runs where the sabotage failed count as zero, so the share of successful sabotage that is missed is higher ([risk update](https://anthropic.com/dec-2026-alignment-risk-update), figure 5.4.1.D, LinuxArena, my selection of columns):

| model | monitor Opus 4.8 | monitor Opus 5.5 | monitor Model 6 | monitor Model 7 | the model watched by itself |
|---|---|---|---|---|---|
| Model 2 | 54% | 15% | 11% | 4% | 18% |
| Claude Opus 5.5 | 48% | 22% | 17% | 10% | 22% |
| Claude Mythos 5.2 | 63% | 36% | 25% | 11% | 28% |
| Model 4 | 44% | 27% | 22% | 11% | 15% |
| Model 6 | 83% | 59% | 30% | 11% | 30% |
| Model 7 (newest) | 93% | 78% | 44% | 12% | 12% |

* **Against a fixed monitor, new models get much better at hiding. Against a monitor of their own strength they do not:** 18, 22, 28, 15, 30 and 12%, with no trend. In a second test (sandbox escapes) 0 to 2% of runs escaped unseen by an equal monitor. So the race that matters is silent planning against *monitors*. But an equal monitor here means the model watching itself. Watched by the next model down, the last five gave 24, 36, 23, 26 and 44%. In use, Anthropic watches the newest model with two weaker ones.
* **Two things could spoil this.** An equal monitor may share the model's faults, or look away. That needs its own test, with planted cheats. And one study points the other way: the UK's AI Security Institute [fits the odds of evasion](https://arxiv.org/abs/2612.03862) at a fixed gap between model and monitor, and they rise 2.3 times a month (95% interval 1.5 to 7.3; 0.9 to 4.6 without the three weakest monitors). It calls this tentative. Against a copy of itself as monitor, evasion there was 1.3% or less for the older models but 7% and 6% for the two newest Claude models.
* **Silent ability moves in jumps.** Up to early 2026 the length of tasks done without written thinking [doubled every 373 days](https://arxiv.org/abs/2606.07157) (95% interval 167 to 691), about half as fast as with it. Anthropic measures this in another unit: how much an ordinary model (Sonnet 5.5) has to write to solve a maths or science problem that the tested model solves half the time without writing. For the newest internal model that is about 14,000 tokens, for its other recent models 560 to 1,600 (wide error bars). A yearly plan would have missed that.
* **For *training* the measured level is still low.** In the late part of that model's training, a strong monitor flagged 2.5 of 100 episodes. The same monitor misses about 4% of silent hacks of the tested kind, so such hacks were probably under 3 in 100. Kinds that fool it are not bounded by this.
* **Honest thinking can go silent too.** If writing a step costs more than it helps, training drops it, with no cheating and no alarm. Then training on good text no longer shapes the thinking, and a monitor of the work sees nothing wrong. I found no measurement of how far this has gone.

What a lab can do with this: measure *p*, *S* and *H* per family with the monitor it really uses, and report the worst kind of cheat. Keep a monitor of the work about as strong as the model. Set a tripwire on jumps, such as a fourfold rise in silent length between two models, and measure again before wide use. Do not build models that pass notes to themselves in a form that people cannot read. I give no safe limit on the length of silent thinking, because I found no measurement that would support one.

## Repair, then rewind

Repair is the strongest group, but a repair takes time, and until it is done the model practises the hack. That seems to leave a mark: in [one study](https://arxiv.org/abs/2612.10167) models with an honest training history resisted a flawed grader in 20 of 20 runs, and equally accurate ones with a hacked and then repaired
history collapsed in 50 of 50.

So one can train a throwaway copy first, a *scout*, only to find the holes, repair them, and start the real run from weights that never hacked. [`scout.py`](../code/scout.py) compares this with repairing during the real run ([output](../results/scout.txt)). A family of tasks has 30 holes with random starting shares, honest work passes
40% of the time, and 50 passed attempts per round are audited with a check that sees every hack. The table gives how much hacking the real model practises over 20 rounds (1 = one full round of nothing but hacks):

| a repair takes | repair during the run | scout that finds the same holes | scout that cannot reach 10% of them | 30% of them | scout audited by a CoT monitor that sees 70% of the kinds |
|---|---|---|---|---|---|
| no time | 1.0 | 0.0 | 0.1 | 0.3 | 0.5 |
| 1 round | 2.4 | 0.0 | 0.2 | 0.7 | 1.2 |
| 3 rounds | 10.5 | 0.0 | 1.2 | 3.4 | 5.6 |
| 6 rounds | 15.9 | 0.0 | 5.1 | 11.4 | 12.4 |

* **In this simulation slow repairs lose the race,** because holes come up one after another. Pausing the run until each repair is done is the "no time" row. It need not be so in practice. In the [repair study above](https://arxiv.org/abs/2611.32037), repairs that came 50 steps late in a run of 160 still kept hacking near zero, because they landed before hacking took off and each fix was copied to similar tasks. The study also supports rewinding: when repairs began only after the model had learned to hack, hacking on the repaired tasks fell to zero, but on unrepaired held-out tasks it stayed at 86%.
* **A scout helps in proportion to the holes it shares with the real model.** A smaller or cheaper copy misses the holes that take more ability, and those are the ones to worry about.
* The scout took a few runs of full length here, so it is expensive. The recursion exaggerates how completely one hole takes over.

## What to do with it

1. **Estimate *p* and *r* for each task family before training on it.** 1 − *p/r* is the share of the worst-covered kind of hack that a method must remove each round. Where that is more than your best method covers, leave the family out, make it easier, or repair its grader.
2. **Point detectors at the work first.** Reading the CoT is for finding holes. Close a hole for everyone, and do not only drop the transcript.
3. **Measure coverage per kind of hack.** Plant hacks of kinds that the monitor was not built on. Report the lowest number, not the average.
4. **If you rely on clean data, keep its share above 1 − *p/r*,** on the same tasks, and not from a model that hacks. A smaller share only lowers the level at which hacks settle.
5. **To find holes, let the model say what the reward pays for.** Sampling with a description of the reward and training without it moved hacks into the open in one study. Then repair what you find.
6. **Rewind after repairs.** Do not go on from weights that practised the hack.
7. **Read a falling flag rate with care.** With a filter it falls to zero whether or not hidden hacks take over.

## Limits

* Real training is not exact imitation of what passed. The size of the push per step differs, and so do the levels. What carries over is which methods act on unseen hacks at all.
* The recursion treats kinds of hacks as separate. If all of them come from one inner tendency, pushing down one kind pushes down the others, and filters do better than shown here. If a model learns to hide, they do worse.
* The honest pass rate stays fixed, except where noted. If honest work improves quickly, the push fades by itself.
* Kinds of hacks arrive over time. A method that holds against today's kinds says little about the next one.
