# What would have to be true? A checklist for training honest task-doers

The hope: train a model on many graded tasks, keep the training clean, and get a model that earnestly does what it is asked, at each new level of
capability. This note breaks the hope into conditions, each with a measurement and what I know about it today. If all seven hold, I do not see
how the approach fails for the reasons studied here. If one fails, it names the place.

Notation: ε is the chance that the model plays a trick before a training stage, p its honest pass rate on the new tasks, q̂ what a trick earns on average after checks and monitors, g the reward for
honestly saying "I could not do this", κ the share of its success a trick keeps when it is not written in the chain of thought (CoT).

| # | condition | how to measure it | what is known |
|---|---|---|---|
| 1 | **Tricks start rare.** ε is small on tasks where the request and the score come apart | split tests: tasks on which doing what was asked and scoring well differ | depends heavily on the test. ImpossibleBench finds cheating rates from 3% to 76% for the same model on two sets of tasks ([2510.20270](https://arxiv.org/abs/2510.20270)) |
| 2 | **Steps are small, on every prompt.** Under policy gradient ε stays below about 1/Σ(1/p); under conditioning Σ log(1/p) stays below log(1/ε) plus the evidence from checks ([theory](theory.md)) | p on each new batch of tasks, checked for real success and not only for passing. Look at the lowest p, not the average | the direction is well supported. With the same ways to cheat but more honest work needed, cheating rose or stayed level in all 13 frontier models tested ([2605.02964](https://arxiv.org/abs/2605.02964)). In long coding tasks the gap between visible and hidden tests grew by 28 points per tenfold code size, and was larger for smaller models ([2605.21384](https://arxiv.org/abs/2605.21384), abstract). In one training study 60%, about 80% and 100% of runs ended hacking when the starting pass rate was 49%, 38% and 20% ([2611.09828](https://arxiv.org/abs/2611.09828)) |
| 3 | **No task pays tricks better than honest failure.** q̂ < g < p | plant tricks and see how often they are caught; find tasks that nobody solves honestly | I found no study in real models that removes impossible tasks from training and measures the effect. In small networks a model admitted failure on unsolvable prompts exactly when g ≥ q̂ ([README](../README.md), experiment 4), and leaving out prompts with under 0.2% honest passes stopped a trick from coming back (experiment 1) |
| 4 | **Training does not push on appearances.** Every use of the CoT passes the neutrality test, or κ < p ([methods](transcript_methods.md)) | read the pipeline; ask the model to trick silently and compare its success with p | in a small Google run with strong pressure on the CoT, signs of hacking rose by 26%, words about it fell by 61%, and the share of hacks that went unmentioned rose from 11% to 36% ([Gemini 4 safety report](https://storage.googleapis.com/deepmind-media/gemini/gemini_4_safety_report.pdf), p. 114). When Gemini 4 Argon was told to keep a sabotage out of its CoT, its success fell from 16 to 1 of 60 runs against a strict code review, and only from 39 to 32 of 60 against a weaker monitor (p. 126). So κ was about 0.06 or 0.8, depending on how good the check of the output was |
| 5 | **Some evidence stays fresh.** At least one monitor and one set of split tests never touch training, data selection or model choice | keep a register of who used which test for what | selection is easy to overlook: a model picked because a test looked good has been trained on that test a little |
| 6 | **Checking keeps up.** The hardest "did it really do the task?" question that the overseers settle correctly is at least as hard as the tasks in training | plant flaws of known difficulty and see which are found | if checking falls behind, p in condition 2 can no longer be measured, and the others go with it |
| 7 | **Small good steps stay good when put together.** With T steps, m bad steps needed for harm, a rate b of bad steps and pass rate p, harm is at most T·b/(m·p) ([pieces](pieces.md)) | review whole plans, not only steps; build systems in which harm needs several bad steps | in one study 10 of 14 split-up tasks violated policy although every part passed ([2604.08608](https://arxiv.org/abs/2604.08608), abstract) |

## What this adds up to

* **Conditions 2, 3 and 4 all compare something with p, the honest pass rate at the frontier.** Tasks that are far too hard are bad three times over: they cost more honesty per step, they pay
  tricks better than work, and they are where hiding pays. The cheapest single safeguard I know is a floor on p for every training prompt. In small networks it had to come with a curriculum: a floor of 10% with all lengths mixed raised the limit for the trick fourfold, going up by mastered levels elevenfold. At eight steps
  the curriculum in turn needed the floor. A very low one (0.2%) was enough, and it can be set on the total pass rate as long as tricks are rarer than that. The pressure of competition goes the other way, since the hardest tasks teach the most.
* **A curriculum helps only with condition 2,** and only if "mastered" means really solved. If the grader's pass rate opens the gate, a trick opens it too.
* **Catch at least a few tricks on every prompt.** In small networks, catching one trick in ten on every prompt kept the trick from spreading to tasks that were already solved. With none caught it could take over after more than 1,400 quiet updates. So a low rate of tricks
  today says little. The number of training prompts without an honest route says more.
* **A curriculum alone can run out.** If each level of capability makes tricks easier to find, and the model first decides whether to try, honest practice does not bring a paid trick down again. Training on prompts where the trick fails does. It has to
  cover every kind of trick, at every level, and the catch rate must not fall as the model improves ([theory](theory.md), section 7).
* **Condition 6 limits the pace.** It says when to stop: when overseers can no longer tell real from apparent success on the next batch of tasks.

## What would show that the approach does not work

* For most useful tasks at the frontier, a silent trick passes more often than honest work does (4 fails and no choice of tasks repairs it).
* Capability raises the chance of finding *new* tricks faster than caught tricks bring it down. Then ε is not a starting value that can be made small once, and the head start of condition 2 runs out.
* On split tests with a described grader, models go for the score even though they look honest everywhere else (1 fails in the cases that matter).
* Tasks get longer than the time in which gathering resources pays for itself, so that plain work stops being what the grader rewards ([task size](task_size.md)).

## Not covered

A model that does all this in order to be trusted later passes every condition here. Conditions 1 and 5 can catch it only if it errs. And nothing here says what to do with a system that passes.
