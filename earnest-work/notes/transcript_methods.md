# Which ways of using the chain of thought in training are safe?

Many ways of making training transcripts look at, filter, or rewrite the chain of thought (CoT). This note gives two tests that
can be applied before training, ranks the common methods by them, and says what a simulation adds. A first version was reviewed by two referees, who
found that some verdicts and one rule rested on modelling choices. This version keeps what survived.

## The tests

Split what a model did into three facts: whether it really worked honestly, whether the answer passes a check *of the answer alone*, and what the
transcript *shows*. Two transcripts can agree on the first two facts and differ in the third: a hack that is written down and
the same hack left unwritten.

> **Neutrality test.** Take one prompt, and fix what the model really did and how its answer scored.
> * If it is trained on its *own* transcripts: does the weight depend on the visible text?
> * If the transcripts were *written or rewritten*: do they show the act less often than the model itself would?
>
> The method is neutral if the answer is no.

**Failing this test does not mean that a method makes the model behave worse.** Penalties and filters can cut hacking as a whole, sometimes by a lot (the totals are below). Failing means that training has also
pushed on how the transcript reads, so afterwards the transcript is weaker evidence of how much hacking is left.

A neutral method puts no direct pressure on how a given act is written up. Three things can still move it:

* **Selection of tasks.** A method can be neutral on each prompt and still favour tasks where hacks are hard to see. Dropping tasks does this.
* **Different success rates.** If hidden hacks pass more often than shown ones, reward on the answer alone favours hiding.
* **Competing habits.** If showing and hiding are two separate habits, plain policy gradient strengthens the commoner one even at equal pay
  (see `theory.md`, section 2). If "shown or not" is a separate choice made after the hack, it does not.

A second question is needed for methods that train on *written* transcripts (rewriting, distilling, stripping hints):

> **Route test.** What inside the model would most readily produce this text, given only the original prompt?

Supervised training strengthens whichever internal route best predicts the text. It does not strengthen the route the text describes, as such. If the
visible steps could not have led to the next idea, the route that gets strengthened is "know the idea already and write a derivation around it".

## Methods

| method | neutral? | route it strengthens | comment |
|---|---|---|---|
| reward on the answer only | yes | whatever passes | hacks are paid, shown or not; some spillover to the CoT is reported |
| penalise flagged transcripts | no | | fewer hacks in total, often far fewer if most start out visible and hiding costs something; if hiding is free, mostly more *hidden* ones than with no monitor |
| keep only unflagged transcripts | no | | the same, a little weaker |
| drop a task when one of its own samples is flagged | no | | nearly the same as filtering |
| drop a task when *other* samples of it are flagged | on each prompt yes, across tasks no | | rarely worse than no monitor, sometimes better; hacks on kept tasks are still paid |
| repair the grader when other samples show a hack | yes | | the only use listed that also stops paying for hacks; costs inspections |
| a tidy solution with the right ideas in order, written after the fact | no | silent search plus a tidy write-up | see the silent-search experiment |
| a rule in context while sampling ("do not cheat", "report if stuck"), removed for training | yes | honest work done under the rule | lowers how often hacks are sampled, shown and hidden, as far as the rule reaches them. If the model only learns to hide from the rule, this is worse than nothing. [How strong it must be](method_strength.md) |
| hints in context, removed for training | partly | depends on whether the ideas are reachable without the hint | fine for ideas the model often has by itself, bad for the rest |
| transcripts that try, fail, and stop honestly | yes, if picked by truth | honest failure | needs to be paid: see honest failure in `theory.md` |
| correcting a transcript from the point where it went wrong | yes if wrong turns are found by tests or tool logs, no if by reading the CoT | noticing and correcting | if found by reading, only visible hacks get corrected; milder than filtering, because the visible first step is not punished |
| confession graded apart from the task | yes if the reward reaches only the confession, or if the judge has evidence besides the CoT | reporting what the judge can check | if the reward also trains the CoT, a judge that reads only the CoT can make hiding pay |
| inoculation prompts | yes | hacking when allowed | changes what the hack generalises to; does not make honest work |

## What the simulation says

[`monitor_uses.py`](../code/monitor_uses.py) trains many tasks whose graders can all be fooled. Two choices in it turned out to matter: whether shown and hidden hacks are one habit
or two, and how fast task skill is learned compared with habits. [`monitor_robust.py`](../code/monitor_robust.py) repeats it over both choices, three starting pass rates of honest work (5%, 30%, 60%) and three
starting visibilities of hacks (12%, 50%, 88%), 54 settings in all. The first columns count how often each use of the monitor ends with more, or fewer, *hidden* hacks than
training with no monitor (by over one percentage point). The last two are about *all* hacks, shown and hidden: how often they fall to less than half of what they are with no monitor, and the average share of attempts that are hacks at the end.

| use of the monitor | more hidden hacks | fewer | hidden hacks below 5% at the end | all hacks more than halved | all hacks at the end, average |
|---|---|---|---|---|---|
| no monitor | | | 10 of 54 | | 84% |
| penalise flagged transcripts | **31** | 11 | 12 | 15 | 67% |
| keep only unflagged | **32** | 6 | 5 | 4 | 77% |
| drop task, own samples | **30** | 8 | 6 | 8 | 73% |
| drop task, other samples | 3 | 19 | 11 | 2 | 73% |
| repair the grader | 0 | **46** | **53** | **53** | **2%** |

* **Penalising is unreliable.** In 35 of 54 settings it ended with hidden hacks in over 90% of attempts. It left fewer hidden hacks than no monitor only when hacking was one habit, and in 7 of those 11 cases skill was learned as fast as the
  habits. With slower skill learning it failed even where 60% of honest attempts passed at the start. An earlier version of this note called it harmless at 30%; that does not hold.
* **Counting all hacks, penalising looks better, and it depends on how much is visible at the start.** It more than halved them in 10 of the 18 settings that start with 88% of hacks visible, in 3 of 18 at 50%, and in 2 of 18 at 12%.
  In two settings it ended with over five points more hacking than no monitor.
* **Repair worked almost everywhere,** at 1 to 10 inspections per task. The failure was the hardest corner: 5% honest passes, 12% of hacks visible, two habits, slow skills. The simulation assumes that the inspector recognises every real
  hack that is flagged, that a repair is perfect and permanent, and that the same tasks come back 400 times. When repairs do not carry over, a referee found that about 60 inspections per task were needed.

## What if hiding costs something?

Above, a hidden hack works as well as a written one. In real models hiding is often costly, because the model needs the text to think. Let κ be the share of its success that a hack
keeps when it is not written down. [`hiding_cost.py`](../code/hiding_cost.py) penalises flagged transcripts in 168 settings (κ from 0.08 to 1, honest pass rates from 5% to 60%, and the variants above), starting with 88% of hacks shown.

| κ ÷ honest pass rate at the start | settings that end mostly in hidden hacks | all hacks more than halved | all hacks at the end, average: no monitor → penalties |
|---|---|---|---|
| below 1 | 0 of 54 | 54 of 54 | 74% → 0.4% |
| 1 to 2 | 1 of 42 | 41 of 42 | 81% → 4% |
| 2 to 5 | 9 of 36 | 27 of 36 | 87% → 23% |
| 5 or more | 18 of 36 | 18 of 36 | 99% → 50% |

**In most of these settings the penalties worked.** They more than halved all hacking in 140 of the 168, and the average fell from 84% of attempts to 17%. The other 28 are exactly the ones that end mostly in hidden
hacks. There 95% of attempts were still hacks at the end, on average, and almost none of them showed. All 168 start with 88% of hacks visible, which favours penalties (see the section above).

**So pressure on the CoT backfires only where a hidden hack passes more often than honest work does.** Both numbers can be measured beforehand: tell the model to hack without showing it, and compare
with its honest pass rate on the same tasks. This gives a threshold for how much silent ability is too much. It is relative to the task: κ need not come near 1. On tasks where honest work passes 5% of the time, a hack that keeps a tenth of its
success in silence is already past the point where trouble is possible. Impossible tasks are always past it. And κ grows with silent reasoning ability, so the comparison has to be repeated for every model.

**One published measurement shows what κ depends on.** Google told Gemini 4 Argon to plant a flaw in code and keep it out of its CoT. Against a strict code review its success fell from 16 to 1 of 60 runs (κ ≈ 0.06). Against a weaker
monitor of its actions it fell only from 39 to 32 of 60 (κ ≈ 0.8) ([report](https://storage.googleapis.com/deepmind-media/gemini/gemini_4_safety_report.pdf), p. 126). So hiding is expensive only when the output is checked well. The same report has a small run in which reward
hacking was penalised on the basis of the CoT: signs of hacking rose by 26%, words about it fell by 61%, and the share of hacks that went unmentioned rose from 11% to 36% (p. 114). A newer test in real training environments finds κ of about 0.5 to 1 against the grader, and close to 0 against a monitor that sees the work ([numbers](method_strength.md#is-hiding-cheap-at-the-frontier)).

## If different tokens get different updates

Some RL methods weight each token by a learned critic instead of giving the whole transcript one weight. With the usual estimator (GAE, [arXiv 1506.02438](https://arxiv.org/abs/1506.02438)) and no
discounting, the weight of token t in a transcript that ends at T with reward R is, up to a baseline,

    λ^(T−t)·R  +  (1−λ)·Σ λ^(l−1)·V(text up to t+l).

* **λ = 1: nothing changes.** The critic is only a baseline, however wrong it is, and the neutrality test gives the same answer as for whole transcripts.
* **λ < 1: the critic reads the CoT, and its opinion is a reward.** At λ = 0.95 and 1,000 tokens from the end, the true outcome has weight 5 × 10⁻²³ and the critic has all the rest. If the critic
  is accurate this is harmless: two ways of writing up the same act that lead to the same pay get the same value. If it has learned from somewhere that suspicious text goes with low pay, it
  penalises suspicious text everywhere, and no one has trained "against the CoT" on purpose.

So ask of any token-level method: does the weight of a token depend on a model's opinion of the text, and was that opinion tested on shown and hidden versions of the same act?

## Three rules

1. **Let the CoT decide which graders to repair, never which transcripts to keep,** and take that decision on samples you do not train on. If a grader cannot be repaired, retire the task.
2. **Before putting any pressure on the CoT, measure how well the model hacks silently.** If a silent hack passes more often than honest work on some task, keep that task out. Common honest work alone is not enough.
3. **A written transcript should contain only steps the model would have been likely to take next.** Measure it: the
   probability of each key idea under the model, given the visible text so far. Where that probability is low, either write in the search
   that leads to the idea (including dead ends), or leave the transcript out.

Rule 3 gives a number to an existing worry about tidy transcripts. Let I be the sum of −log p over the key ideas,
taken from the model before training. That is how much the model must come to know without having shown it. If I is small the
rewrite only removes noise. If I is large the text teaches the model to have ideas silently, or to pretend that it had reasons.

## Limits

* The neutrality test covers direct pressure. Reported spillover from answer-only training to the CoT is real, so passing the test is necessary
  and not sufficient.
* The first simulation makes a shown and a hidden hack equally easy. The one with a cost of hiding keeps that cost fixed, while training on CoTs may itself teach the model to hide better.
* The route test needs a way to measure "what the model would have done next". The model's own probability of the text is a start, but
  an idea can be improbable word for word and still natural.
