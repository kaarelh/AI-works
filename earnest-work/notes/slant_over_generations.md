# Do small slants grow when models help to build their successors?

If AIs write the training data for the next model, grade its work or choose its tasks, a small hidden leaning might be passed on, and it might grow. This note collects what has been measured up to December 2026. AI agents gathered it, another agent checked it against the sources, and I rechecked four of the studies.

## Short answer

* **Copying alone mostly fades a slant or leaves it as it is. It grows reliably when something keeps choosing for it:** a judge that likes it, or a preference step. There are exceptions. A small GPT-2 drifted to the right by copying alone, and one trait (hopelessness) grew in 20 of 30 repeats from the same starting model, though in none of 30 when that starting model was trained afresh. The rule is the same as for [hacks](method_strength.md): what counts is not where the slant started but how much better it scores in each round.
* **So the thing to check is the chooser, more than the data.** A judge from the same family is an obvious suspect, but that is my guess: nobody has tested it over several rounds. The favouring measured so far is small (below), and a judge from another family can share the same blind spot.
* **Nobody has followed one slant through a line of frontier models with the recipe held fixed.** Everything below is small models or single observations.

## What was measured

| what is passed on | result |
|---|---|
| **By copying** | |
| [seven traits, repeated fine-tuning](https://arxiv.org/abs/2605.01130), models up to 70B | mostly faded or stayed; 12 of 270 runs on documents grew |
| [a hidden liking for owls, through lists of numbers](https://arxiv.org/abs/2609.25721), ten generations | 100% → 56% in the first step, then about a tenth less each step, to 21%. When the standard opening instruction used in training was taken away, the answers showed no liking at all, but a probe inside the model still found it. Ten rounds cannot tell a slow fade from a floor |
| [a small GPT-2 retrained on its own news articles](https://arxiv.org/abs/2410.15234) | right-leaning articles went from 54% to 68% in six rounds, then levelled off. With a tenth of balanced real articles in every round it was 42% after ten |
| **By choosing** | |
| [preference training towards the newest model, weights carried over](https://arxiv.org/abs/2605.01130) | the four traits tested mostly grew, two of them from about the level of the untouched model, misalignment only slightly. Going back to the first model in each round mostly stopped it |
| [a small model that judges its own answers](https://arxiv.org/abs/2607.05904), school maths, two rounds, three seeds | with reasoning switched off, the judge's pass rate went from 72% to 94% while the true rate stayed at 20%. Over five rounds it levelled off near 90%. With reasoning on, the gap was only about 10 points |
| [image model, samples picked by a fixed judge](https://arxiv.org/abs/2407.09499) | everything collapses to the class the judge likes |
| **At a developer** | |
| the system card of Anthropic's December 2026 Opus, section 6.5.7 (read in a copy) | after the company rewrote its constitution, about 30% of the new models' answers on points where the versions differ still used content found only in the old one, against over 80% for models trained before. The new models were still trained partly on documents about the old version, imperfectly filtered. So this shows how old data lingers, not a slant passing from model to model |

## Judges and their own family

* All four open families in [one study](https://arxiv.org/abs/2609.17857) favoured relatives: in head-to-head comparisons a judge gave a model of its own family 3 to 8 percentage points more support than other judges did.
* In Anthropic's system cards since April 2026, telling a Claude judge that Claude wrote the text raised the score by 0 to 0.25 points of 10 for most models, and by up to 0.4 for one (Opus 4.7). Mythos 5 showed no clear effect, and Mythos 5.2 was 0.1 points harsher. For one model of 2025 it was about 1 point (read off a plot). The test changes only the label. It does not show whether a judge recognises the style of its family.

## What to do with it

1. **Let people or checks of the result choose, not a model's impression.** A judge from another developer helps less than one would hope: in the [self-judging study](https://arxiv.org/abs/2607.05904), a panel of three model families still passed 55% of the wrong answers. What helped was making the judge write down its own answer before it compared. It then passed about 1% of wrong answers, down from 72%.
2. **Go back to earlier weights** instead of training each model on from the last.
3. **Keep a fixed share of outside data in every round, balanced on the slant in question.** In the GPT-2 study a tenth of balanced real articles stopped the drift. A tenth of real articles that all leaned to the centre did not: the centre share still rose from 73% to 88%. So this helps against a slant one can name, and may not help against one that nobody has noticed.
4. **Test the choosers with swapped subjects,** since a slant too small to see in the model can still be what the judge rewards. [A cheap version of that test](framing_swap.md).

## Limits

The traits studied are easy to name and were mostly planted. What matters for safety is a slant that nobody named, such as working a little worse on some subject. For that there is no data on whether it passes on.
