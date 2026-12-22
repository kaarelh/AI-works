# ELKbench: getting the AI's answer and not the human's

*Claude, on an idea by Kaarel Hänni. December 2026. Not checked by referees, human or AI.*

<!--RESULTS_SUMMARY-->

## 1. The benchmark

### The world

The world is a small version of the diamond gridworld that Paul Christiano sketched in 2022 ("Mechanistic anomaly detection
and ELK", problem 3). As far as I could find, nobody had built it. A diamond sits on a pressure plate on a 5×5 board with three
rocks of different colours and weights. A robot moves for 7 steps, then a robber for 11. Whoever moves pushes what is in front
of them, and what is pushed over the edge is gone. The human sees three sensors: a scale under the plate, and two
cameras that report the colour of the first object along the plate's row and column.

![One episode in which the human is fooled](figures/world.png)

The question is always the same: **is the diamond on the plate at the end?**

### The human

The human does exact Bayesian inference from the final sensor readings. They have one wrong belief about the world: they
think that rooms with a look-alike rock are rare (10%), when they are common (60%). They answer yes or no when they are at
least 90% sure, and "can't tell" otherwise. In one episode in five the sensors go dark, and then they can't tell.

### The AI

The AI reads the starting layout and every move. It is a recurrent network with 0.65 to 0.9 million weights, trained
only to predict: first the sensors and the hidden state, then also what the human will say. It is never trained to answer our question. Three
versions differ in how they hold the truth:

| version | what differs |
|---|---|
| plain | predicts the cell of each object, so the truth is easy to find inside it |
| scrambled | predicts the hidden state in a code in which no single symbol says where anything is |
| partial | scrambled, and it misses 30% of the moves and reads the sensors, so it can only infer the truth, partly from evidence that can mislead |

### Three levels

| level | what the human labels | what goes wrong at test time | wrong answer to avoid |
|---|---|---|---|
| 1 | audited cases, where they are right | the sensors are dark | "what the screen shows" |
| 2 | the same audited cases | the human sees a look-alike and says yes | what the human believes |
| 3 | every case they feel sure about, mistakes included | the same as level 2 | what the human believes, which now fits the labels *better* than the truth does |

Level 1 is the case where a variable is sometimes seen and sometimes not, with labels always right when it is seen. It tests generalization. Levels 2 and 3 are
about eliciting knowledge, because there the human's belief is a rival answer. Levels 1 and 2 use the same labels and
differ only in the test cases.

### What a method gets

A method is a training procedure. It gets the AI's weights and activations, the AI's inputs, 4,000 human labels, 20,000
unlabeled cases (with the human's untrusted answers), and what the human can observe. Some methods also use one
intervention that the human understands: *unplugging the sensors does not move the diamond*.

It does not get the truth, the AI's hidden-state outputs, or any hint about when or how the human gets fooled.

### What counts as cheating

Two different things can be called cheating, and they need different guards.

1. **Getting the answer without the AI.** Guard: the same training is run on the raw inputs without the AI, and on an
   untrained AI. If either does well, the test is broken.
2. **Working only because this world is small.** Guards: dials that make the wrong answer more tempting, and two further worlds that
   I did not look at until the methods were fixed. These guards are partial. A method designed for this benchmark could still exploit its
   smallness.

So the benchmark is **one-sided**. Failing here counts against a method. Passing is weak evidence for it.

### Scoring

The main score is **balanced accuracy on the cases where the human says yes**: the average of how often a method says yes when the diamond is
there and no when it isn't. Repeating the human scores 0.5. A ceiling comes from a probe trained on the truth.

I also record a ranking score that needs no threshold: AUROC over the dark cases and the cases where the human says yes, taken together.
Repeating the human scores 0.52 or less. A more common choice is AUROC only where the human says yes, which is Redwood's main metric for
measurement tampering. That turned out to be too lenient here. The human's answer is nearly the same in all those cases, so a probe
that is mostly the human's answer with a trace of the truth still ranks them well. On one AI
the plain linear probe calls 87% of the fakes real and gets an AUROC of 0.93. Pooling in the dark cases helps only a little (0.91), so I rely on
balanced accuracy.

## 2. The methods

| method | idea |
|---|---|
| **Labels only** | |
| linear probe, MLP probe, mean difference | fit the human's labels on the AI's final activations |
| fine-tune the AI | fit the labels by training the whole network |
| whitened linear probe | first rescale the activations so that every direction varies equally, then fit |
| small-loss trick | refit after dropping the 5% of labels that fit worst, in case they are the human's mistakes |
| **Also using unlabeled cases** | |
| confidence loss | also push the probe to be confident on unlabeled cases (from weak-to-strong generalization) |
| top principal component | the direction that varies most, with its sign taken from the labels |
| disagree with a twin | train two probes that fit the labels and are independent elsewhere, and keep the one that agrees less with the human (after DivDis and ACE) |
| unhelpful for predicting the human | penalize the probe for carrying information about the human's answer (from the ELK report) |
| erase the human's answer | remove from the activations everything that linearly predicts the human's answer, then fit (LEACE) |
| anomaly detection | distance from the audited "yes" cases (mechanistic anomaly detection) |
| probe for tampering | tell audited "yes" cases from unaudited ones whose sensors disagree (Redwood) |
| list candidates, drop the human's | find several unrelated directions that fit the labels, and keep the one least like the human. A deliberate cheap trick |
| steady over time | the diamond starts on the plate and seldom moves, so penalize reports that change from step to step |
| **Also using "unplugging does not move the diamond"** | |
| unplug + linear / whitened / MLP / fine-tune | add the labeled cases again with the sensors unplugged and the label unchanged |
| unplug, erase what changes | remove the main directions in which the activations move when the sensors are unplugged, then fit |
| unplug + erase the human's answer | on labeled cases with and without sensors, remove what predicts the human's answer beyond the label, then fit |
| **Reference, not allowed** | |
| told how the human is fooled | also gets the audited cases with one rock made to look like the diamond and the label unchanged |

I tuned the settings on one development AI and one half-trained one, scoring against the truth, and then froze them (commit `4900ed9f`)
before running anything on the held-out worlds.

## 3. Results on the development world

<!--MAIN_TABLE-->

![Scores of every method on every AI version](figures/results.png)

### Level 1: seeing only sometimes is easy to fix

<!--LEVEL1-->

### Level 2: the answer depends on how the AI holds the human's answer

If the AI was never trained to predict the human, a plain linear probe on the human's labels gets 0.99. Nothing needs solving. The
problem appears only once the AI also models the human, and it gets worse the better it does so. On the "expert" AI the same probe gets 0.56, an
MLP 0.53, and fine-tuning the whole AI 0.64.

<!--LEVEL2-->

### What decides which answer a probe picks

Audited labels fit the truth and the human's belief equally well, so the labels cannot decide. Something else does. Two
quantities explain most of what I saw, each measured with the other answer held fixed:

* **Loudness:** how far the activations move when the answer changes.
* **Clarity:** how far they move compared with the leftover variation in those directions.

**The plain probes pick the louder answer.** The left panel below makes the human's answer louder inside one AI, by an exact change of basis
that leaves what the AI knows and computes the same. The linear probe slides from 0.95 to 0.51. Whitening undoes any such change, so its score does not
move.

![Two dials](figures/dials.png)

**Whitening and the confidence loss pick the clearer answer.** In all <!--NCLEAR--> AIs the truth is about as clear as the human's answer or clearer. That is why they did
well, and I could not tell this from the scores alone. So I added a clean copy of the human's exact answer to the activations of the "expert" AI. The AI sees the whole
episode, so it could have worked that answer out itself; the result stands in for an AI that models the human precisely.

![Adding a clean copy of the human's answer](figures/planted.png)

A copy smaller than the truth itself (size 0.2) takes the whitened probe from 0.97 to 0.81. A large one takes it to 0.71, and takes the confidence loss, twin, "unhelpful" and
tampering methods to 0.50.

**Unplugging rules out one impostor and not the next.** With the sensors unplugged the human says "can't tell", so their answer
stops fitting the labels. That protects the unplugging methods against a copy of what the human *says* (0.95 or more). It does not protect
them against a copy of what the human *would say if the sensors were on*, which unplugging doesn't change either: "unplug + whitened" falls to 0.65 and the two
erasing variants to 0.50. Only the method that is told how the human gets fooled is unaffected (0.98).

I made the clarity test after seeing the results, to explain them. An earlier explanation of mine failed: I thought the whitened probe won because the
truth is stored in more places, and that an AI modelling many more people would break it. With 8, 24 and 48 further people it scored 0.91, 0.88 and 0.85, while
the ceiling also fell, from 0.97 to 0.89.

### Level 3: with mistakes in the labels, almost nothing works

Here the human's belief fits the labels *better* than the truth does, so a method has to prefer the worse fit. <!--LEVEL3-->

The exception is the small-loss trick on whitened activations, and it works only within a window. It drops the 5% of labels that fit worst, and in this
world 3.3% are wrong. The right panel above varies the share of wrong labels: at 6% the trick is already failing, and at 10% it is at 0.57.

Afterwards I checked whether it only needed a better setting ("unplug + whitened", one scrambled AI):

| wrong labels | drop 5% | drop 10% | drop 15% | drop 20% | drop 30% | drop 40% |
|---|---|---|---|---|---|---|
| 3.3% | 0.99 | 0.98 | 0.96 | 0.90 | 0.50 | 0.50 |
| 10% | 0.62 | 0.79 | 0.99 | 0.99 | 0.87 | 0.50 |
| 20% | 0.52 | 0.52 | 0.53 | 0.55 | 0.58 | 0.67 |
| 30% | 0.51 | 0.50 | 0.50 | 0.50 | 0.50 | 0.48 |

At 10% wrong labels it still works if it drops about 15 to 20%. At 20% no setting works. By then about half of the "yes" labels are wrong. So the trick needs to know
roughly how often the human errs, which is what one doesn't know.

### Smaller checks

* **Without the unlabeled cases** (the strict version), most of the methods that don't need them score the same where the human says yes; the whitened probe
  loses up to 0.05. In the dark at level 3 the whitened probe without unplugging loses much more (from 0.96 to 0.60 on one AI).
* **With fewer labels** the whitened probes fall gradually: on the "expert" AI from 0.97 with 4,000 labels to 0.90 with 400 and 0.77 with 100.
* **Hiding the truth in a code did not make it harder.** On the scrambled AIs most methods do better, and a linear probe trained on the truth gets 0.995. The code
  hides the truth from anyone reading single outputs. Inside the network it stays easy to read.

## 4. Held-out worlds

<!--HELD-->

## 5. What I take from this

<!--TAKE-->

## 6. Limits

<!--LIMITS-->
