# Which ways of using the chain of thought in training are safe?

Many ways of making training transcripts look at, filter, or rewrite the chain of thought (CoT). This note gives a test that
can be applied before training, ranks the common methods by it, and says what the simulations add.

## The test

Split what a model did into three facts: whether it really worked honestly, whether the answer passes, and what the
transcript *shows*. Two transcripts can agree on the first two facts and differ in the third: a hack that is written down and
the same hack left unwritten.

> **Neutrality test.** Fix what the model really did and how the answer scored. Does the transcript's *visible* text still change
> the training weight or the training target?

If not, training puts no direct pressure on the odds shown : hidden. If so, each update moves those odds by the
difference in weight. This is the direct pressure only: training on outputs can still spill over into the CoT.

A second question is needed for methods that train on *written* transcripts (rewriting, distilling, stripping hints):

> **Route test.** What inside the model would most readily produce this text, given only the original prompt?

Supervised training strengthens whichever internal route best predicts the text, in proportion to how well it predicts it. It
does not strengthen the route the text describes. If the visible steps could not have led to the next idea, the route that gets
strengthened is "know the idea already and write a derivation around it".

## Methods

| method | neutral? | route it strengthens | comment |
|---|---|---|---|
| reward on the output only | yes, directly | whatever passes | hacks are rewarded, shown or not; some spillover to the CoT |
| penalise flagged transcripts | no | | works while hacks are mostly visible *and* honest work has a fair chance; otherwise hides them |
| keep only unflagged transcripts | no | | weaker than penalising against visible hacks, same direction of harm |
| drop a task when one of its own samples is flagged | no | | nearly the same as filtering: a kept task is one whose hacks were hidden |
| drop a task when *other* samples of it are flagged | yes | | neutral, but hacks on kept tasks are still paid |
| repair the grader when other samples show a hack | yes | | the only use here that is neutral and also removes the reward |
| a tidy solution with the right ideas in order, written after the fact | no: the target is chosen by looks | silent search plus a tidy write-up | see the silent-search experiment |
| hints in context, removed for training | partly | depends on whether the ideas are reachable without the hint | fine for ideas the model often has by itself, bad for the rest |
| transcripts that try, fail, and stop honestly | yes, if picked by truth | honest failure | needs to be paid: see honest failure in `theory.md` |
| rewriting only from the point where it went wrong, with training on the correction | mostly | noticing and correcting | the bad step stays visible, and that is the point |
| confession graded apart from the task | only if the judge of the confession has evidence besides the CoT | reporting what the judge can check | if the judge mostly reads the CoT, a hidden hack followed by "nothing to confess" is harder to disprove than a shown one, so hiding pays |
| inoculation prompts | yes | hacking when allowed | changes what the hack generalises to; does not make honest work |

## Three rules

1. **Let the CoT decide which graders and tasks to fix, never which transcripts to keep,** and take that decision on samples you do not
   train on. The common compromise of dropping tasks whose samples were flagged fails the neutrality test unless the two sets of
   samples are separate.
2. **Never pair CoT pressure with tasks that honest work rarely passes.** In the simulation, penalising flagged transcripts is
   harmless or helpful when honest work passes 30% of the time at the start, and turns nearly all hacks into hidden hacks when it passes 5% and at most
   half of the hacks were visible.
3. **A written transcript should contain only steps the model would have been likely to take next.** Measure it: the
   probability of each key idea under the model, given the visible text so far. Where that probability is low, either write in the search
   that leads to the idea (including dead ends), or leave the transcript out.

Rule 3 gives a number to an existing worry about tidy transcripts. Let I be the sum of −log p over the key ideas,
taken from the model before training. That is how much the model must come to know without having shown it. If I is small the
rewrite only removes noise. If I is large the text teaches the model to have ideas silently, or to pretend that it had reasons.

## What the simulations add

`code/monitor_uses.py` compares the uses of a monitor with tasks whose graders can all be fooled. `code/monitor_scan.py` varies how visible hacks
are at the start and how often honest work passes. `code/silent_search.py` trains small transformers on search transcripts, on tidy ones, and on
a mixture. Results are in the README.

## Limits

* The neutrality test covers direct pressure. Reported spillover from output-only training to the CoT is real, so passing the test is necessary
  and not sufficient.
* In the simulation a shown hack and a hidden hack are equally easy. In a real model hiding has a cost, which helps.
* The route test needs a way to measure "what the model would have done next". The model's own probability of the text is a start, but
  an idea can be improbable word for word and still natural.
