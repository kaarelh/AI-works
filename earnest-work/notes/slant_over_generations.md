# Do small slants grow when models help to build their successors?

If AIs write the training data for the next model, grade its work or choose its tasks, a small hidden leaning might be passed on, and it might grow. This note collects what has been measured up to December 2026. AI agents gathered it, another agent checked it against the sources, and I rechecked four of the studies.

## Short answer

* **Copying alone mostly fades a slant or leaves it as it is. It grows when something keeps choosing for it:** a judge with the same leaning, a preference step, a spec. This is the same law as for [hacks](method_strength.md): what counts is not where the slant started but how much better it scores in each round.
* **So the thing to check is the chooser, more than the data.** A judge from the same family is the likeliest place for a slant to be renewed each round.
* **Nobody has followed one slant through a line of frontier models with the recipe held fixed.** Everything below is small models or single observations.

## What was measured

| what is passed on | result |
|---|---|
| **By copying** | |
| [seven traits, repeated fine-tuning](https://arxiv.org/abs/2605.01130), models up to 70B | mostly faded or stayed; 12 of 270 runs on documents grew |
| [a hidden liking for owls, through lists of numbers](https://arxiv.org/abs/2609.25721), ten generations | 100% → 56% in the first step, then about a tenth less each step, to 21%. A probe inside the model still found it when the answers no longer showed it under the plain prompt |
| [a small GPT-2 retrained on its own news articles](https://arxiv.org/abs/2410.15234) | right-leaning articles went from 54% to 68% in six rounds, then levelled off. With a tenth of balanced real articles in every round it was 42% after ten |
| **By choosing** | |
| [preference training towards the newest model, weights carried over](https://arxiv.org/abs/2605.01130) | traits grew, one of them from close to the starting level, misalignment only slightly. Going back to the first model in each round mostly stopped it |
| [a model that judges its own answers](https://arxiv.org/abs/2607.05904), three seeds | the judge's pass rate went from 72% to 94%, and the true rate stayed at 20% |
| [image model, samples picked by a fixed judge](https://arxiv.org/abs/2407.09499) | everything collapses to the class the judge likes |
| **At a developer** | |
| [Anthropic's Opus 5.6 system card](https://anthropic.com/claude-opus-5-6-sonnet-5-6-system-card), section 6.5.7 (read in a copy) | after the company rewrote its constitution, about 30% of the new models' answers on points where the versions differ still used content found only in the old one, against over 80% for models trained before |

## Judges and their own family

* All four open families in [one study](https://arxiv.org/abs/2609.17857) rated relatives higher, by 3 to 8 points.
* In Anthropic's cards, naming a Claude model as the author moves a Claude judge by about 0.1 to 0.4 points of 10 in most recent models. For one model in 2025 it was about 1 point (read off a plot). The test changes only the label. It does not show whether a judge recognises the style of its family.

## What to do with it

1. **Use a chooser from another origin:** people, checks of the result, or a model line of a different developer.
2. **Go back to earlier weights** instead of training each model on from the last.
3. **Keep a fixed share of balanced outside data in every round.**
4. **Test the choosers with swapped subjects,** since a slant too small to see in the model can still be what the judge rewards. [A cheap version of that test](framing_swap.md).

## Limits

The traits studied are easy to name and were mostly planted. What matters for safety is a slant that nobody named, such as working a little worse on some subject. For that there is no data on whether it passes on.
