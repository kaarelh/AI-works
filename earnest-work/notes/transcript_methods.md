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
| penalise flagged transcripts | no | | fewer hacks in total, but in most variants of the simulation more hidden ones than with no monitor |
| keep only unflagged transcripts | no | | the same, a little weaker |
| drop a task when one of its own samples is flagged | no | | nearly the same as filtering |
| drop a task when *other* samples of it are flagged | on each prompt yes, across tasks no | | rarely worse than no monitor, sometimes better; hacks on kept tasks are still paid |
| repair the grader when other samples show a hack | yes | | the only use listed that also stops paying for hacks; costs inspections |
| a tidy solution with the right ideas in order, written after the fact | no | silent search plus a tidy write-up | see the silent-search experiment |
| hints in context, removed for training | partly | depends on whether the ideas are reachable without the hint | fine for ideas the model often has by itself, bad for the rest |
| transcripts that try, fail, and stop honestly | yes, if picked by truth | honest failure | needs to be paid: see honest failure in `theory.md` |
| correcting a transcript from the point where it went wrong | yes if wrong turns are found by tests or tool logs, no if by reading the CoT | noticing and correcting | if found by reading, only visible hacks get corrected; milder than filtering, because the visible first step is not punished |
| confession graded apart from the task | yes if the reward reaches only the confession, or if the judge has evidence besides the CoT | reporting what the judge can check | if the reward also trains the CoT, a judge that reads only the CoT can make hiding pay |
| inoculation prompts | yes | hacking when allowed | changes what the hack generalises to; does not make honest work |

## What the simulation says

[`monitor_uses.py`](../code/monitor_uses.py) trains many tasks whose graders can all be fooled. Two choices in it turned out to matter: whether shown and hidden hacks are one habit
or two, and how fast task skill is learned compared with habits. [`monitor_robust.py`](../code/monitor_robust.py) repeats it over both choices, three starting pass rates of honest work (5%, 30%, 60%) and three
starting visibilities of hacks (12%, 50%, 88%), 54 settings in all. The count is how often each use of the monitor ends with more, or fewer, *hidden* hacks than training with no monitor.

| use of the monitor | more hidden hacks | fewer | hidden hacks below 5% at the end |
|---|---|---|---|
| no monitor | | | 10 of 54 |
| penalise flagged transcripts | **31** | 11 | 12 |
| keep only unflagged | **32** | 6 | 5 |
| drop task, own samples | **30** | 8 | 6 |
| drop task, other samples | 3 | 19 | 11 |
| repair the grader | 0 | **46** | **53** |

* **Penalising is unreliable.** In 35 of 54 settings it ended with hidden hacks in over 90% of attempts. It beat no monitor only when hacking was one habit, and in 7 of those 11 cases skill was learned as fast as the
  habits. With slower skill learning it failed even where 60% of honest attempts passed at the start. An earlier version of this note called it harmless at 30%; that does not hold.
* **Repair worked almost everywhere,** at 1 to 10 inspections per task. The failure was the hardest corner: 5% honest passes, 12% of hacks visible, two habits, slow skills. The simulation assumes that the inspector recognises every real
  hack that is flagged, that a repair is perfect and permanent, and that the same tasks come back 400 times. When repairs do not carry over, a referee found that about 60 inspections per task were needed.

## Three rules

1. **Let the CoT decide which graders to repair, never which transcripts to keep,** and take that decision on samples you do not train on. If a grader cannot be repaired, retire the task.
2. **Do not count on CoT pressure being safe because honest work is common.** Whether it hides hacks depends on how the model represents them, which nobody can read off in advance.
3. **A written transcript should contain only steps the model would have been likely to take next.** Measure it: the
   probability of each key idea under the model, given the visible text so far. Where that probability is low, either write in the search
   that leads to the idea (including dead ends), or leave the transcript out.

Rule 3 gives a number to an existing worry about tidy transcripts. Let I be the sum of −log p over the key ideas,
taken from the model before training. That is how much the model must come to know without having shown it. If I is small the
rewrite only removes noise. If I is large the text teaches the model to have ideas silently, or to pretend that it had reasons.

## Limits

* The neutrality test covers direct pressure. Reported spillover from answer-only training to the CoT is real, so passing the test is necessary
  and not sufficient.
* In the simulation a shown hack and a hidden hack are equally easy. In a real model hiding has a cost, which helps.
* The route test needs a way to measure "what the model would have done next". The model's own probability of the text is a start, but
  an idea can be improbable word for word and still natural.
