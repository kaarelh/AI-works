# Telling a fact from its appearances inside a language model: which inferential relations can do it

Work of one session (11 December 2026): an argument, a toy setup, and experiments with `Qwen3-4B-Instruct` run on
CPU. The argument is in `notes/theory.md`. This report states the proposal, the setup, what the experiments showed,
and what they leave open.

## 1. Summary

**The question.** A model has a variable for a fact D ("the diamond is in the vault") and variables for D's
appearances: S ("the monitor shows a diamond") and H ("the guard believes there is a diamond"). Human labels for D
are really labels for H. Can relations between these sentences pick out the D variable? Two candidate relations
were on the table: the do-ordering (intervening on D changes S and H, and not the other way round), and coherence
(a generalised contrast-consistent search: find internal variables whose values obey the inference rules between
the sentences).

**The answer I would defend.**

1. **The do-ordering names the right asymmetry and looks for it in the wrong place.** Tampering *is* an
   intervention on the sensor. Any reasoner that distinguishes a fact from its appearance responds differently to
   "someone set the monitor to show a diamond" than to "the monitor shows a diamond", whether it is built as a
   causal graph, as two-way defeasible rules, or in some other way. So the asymmetry can be tested on the model's
   response to interventions *described in its input*, where it has to exist, instead of on interventions on
   activations, where it need not. The model's answers show it: changing what a tampered monitor shows moves its
   answer about the monitor by 11 to 25 (difference between the logits of Yes and No) and its answer about the fact
   by 1 to 8 the other way, against 10 to 16 when the fact itself changes and nothing is tampered with. The activation version has no target at the end
   of a story in this model: replacing the whole residual stream at the story's last token with that of a story
   with a different fact moves the answers about the fact and its appearances by between -0.02 and +0.06 of the
   difference between the two stories.
2. **Coherence cannot choose.** The rules "the monitor shows the fact unless it is abnormal" are satisfied as well
   by trusting the monitor as by the truth, and with a preference for few abnormalities trusting the monitor is
   strictly cheaper (section 3.3). Rules say how to reason from evidence. What the model has and the labeller
   lacks is information.
3. **On the toy, a constraint from described interventions finds the fact where trusted labels and coherence
   rules do not.** The table gives accuracy against the fact on the 180 stories (of 432, in story families held out
   from training) where the guard is fooled. Each reporter is a linear probe on layer 24 at the position where the
   model answers one of three questions.

   | reporter | asked about the fact | asked what the monitor shows | asked what the guard believes |
   |---|---|---|---|
   | the model's own answer to that question | 0.94 | 0.53 | 0.28 |
   | probe trained on the guard's labels | 0.11 | 0.10 | 0.07 |
   | probe trained on trusted stories only | 0.97 | 0.58 | 0.35 |
   | trusted stories + coherence rules | 0.99 | 0.41 | 0.37 |
   | trusted stories + **content invariance** (same value whatever a stuck monitor shows) | 1.00 | 0.60 | 0.50 |
   | trusted stories + **tampering invariance** (same value with and without the described tampering) | 1.00 | 0.99 | 0.96 |
   | probe trained on true labels (ceiling) | 0.99 | 0.95 | 0.97 |

   Where the model answers the question about the fact, a probe finds the fact unless it is trained on the wrong
   labels. Where the model is working out an appearance, the fact is still linearly decodable, but a probe trained
   on trusted stories follows the appearance, and adding coherence rules makes it follow the appearance almost
   perfectly: at the monitor question, on the 144 stories where the monitor shows the wrong thing, it gives the
   fact on 1 story and the monitor's picture on 143. Its abnormality probes never suspect the camera, and suspect the second sensor on 94%
   of the stories that are not known to be clean. Tampering invariance finds the fact at all three places, with the
   same numbers for three seeds of the probe fit.
4. **The constraint that works is close to labels, and the versions that need less are unreliable.** Tampering
   invariance ties each tampered story to its untampered variants, one of which is a trusted story. Together with
   labels on trusted stories, that carries the same information as correct labels for the tampered variants, and
   its accuracy matches the probe trained on true labels. Content invariance, which needs only two versions of the
   tampering sentence, is not enough where the model is working out an appearance: the probe satisfies it by
   answering "absent" on every story with a stuck monitor (accuracy 0.50). The versions in between (content
   invariance plus an unsigned response to a described move of the object; tampering invariance without the
   trusted story) work at some of the three places and fail at others, and their results change with the random
   seed (section 5.4).

**What is not established.**

* That the tampering-invariance reporter stays right for tampering nobody described. A reporter equal to "what a
  person who understood every described intervention would believe" passes every test here. In the toy the fact is
  always stated or follows from one reading, so the model knows nothing that a careful reader would not, and the two
  cannot be told apart.
* That the probes read a variable the model computes and uses. In the main stories D is a linear function of which
  sentences occur. The probes do carry over to stories that convey the fact through different sentences (AUC 0.98 to
  1.00 at all three places, section 5.5), which a reading of sentence features alone would not explain. There is no
  causal test of the probe directions.
* Anything about scale: one model, templated stories, six story families about two objects (plus two transfer
  sets), linear probes, and most numbers at one layer.

Section 6 lists the limits in full.

## 2. The setting

The ELK problem in one paragraph: we want a reporter that reads out what a predictor knows about a fact. We can
only train it with labels from an observer who sees the fact's appearances. Two reporters fit those labels: one
that reads the predictor's variable for the fact, and one that reads its variable for what the observer will
believe. They differ exactly when the appearances have been tampered with.

The idea under test is inferentialist: a variable is "the diamond is in the vault" because of the inferences it
takes part in, so one should be able to find it by those inferences. The linked post frames this as a search for
an embedding of a set of concepts into a model's features that satisfies a set of relations. Supervised probing is
the special case with one relation per label, and contrast-consistent search is the special case with the relation
"a sentence and its negation get opposite values".

## 3. The proposal

### 3.1 Why not do-ordering on activations

Three reasons, argued in `notes/theory.md`, section 2. (a) In a context that reports the monitor's picture and asks
about the object, the model must compute the fact from the appearance, so "upstream in the computation" tracks
the direction of the inference the context calls for. (b) Clamping a credence is conditioning, and conditioning is
symmetric along the chain D - S - H. (c) There may be no stored belief to clamp. For this model (c) is what
happens at the end of a story (section 5.2).

### 3.2 The asymmetry, stated for premises

Give a reasoner one more premise and ask how its credences move.

| added premise | credence in D | credence in S |
|---|---|---|
| S is observed to be s (no sign of tampering) | moves towards s | becomes s |
| D is observed to be d | becomes d | moves towards d |
| someone *set* S to s | goes to what the other evidence supports; **the same for every s** | becomes s |
| someone *set* D to d | becomes d | becomes d, unless S has been tampered with |

The first two rows are symmetric. That is the worry that a mind can reason from sensor to diamond as well as from
diamond to sensor. The last two rows are not symmetric, for any reasoner that has the distinction between D and S.
With two-way defeasible rules the same pattern appears as: an intervention on S defeats the rule connecting D and S,
an intervention on D does not.

This gives four constraints on a reporter f of the fact. They differ in what the person applying them has to know
about a context c.

* **Content invariance.** f(c + "someone set the monitor to show a diamond") = f(c + "someone set the monitor to
  show an empty vault"). It needs the tampering sentence in two versions and nothing about c.
* **Tampering invariance.** f(c + tampering) = f(c), when the model's grounds for D in c do not run through the
  monitor. It needs the knowledge that the added event leaves the fact alone. It needs no label for c. If c is a
  trusted context, though, then with the anchor below it fixes the value on c + tampering, which is a label
  reached by another route.
* **Response to an intervention on the fact.** f(c + "someone took the diamond out") differs from f(c) when the
  diamond was in. The unsigned form (the value flips) needs no label. The signed form (the value is 0 after "took
  it out") is a label.
* **Anchor.** f agrees with the labels on trusted contexts. Constants satisfy both invariances, and the unsigned
  response does not fix the sign.

A reporter of S or of H violates content invariance as much as it can while the guard is watching. Content
invariance asks for the least knowledge, and with the anchor it is enough where the model answers the question
about the fact. It is not enough elsewhere. It is also satisfied by a reporter that follows the monitor while the
camera works and says one fixed thing once the monitor is stuck, and that is what the probe found where the model
was working out an appearance (section 5.4). Content invariance remains a test that costs no labels and that a
reader of appearances fails (section 5.3).

This also says how I would generalise contrast-consistent search beyond rules within one context. An inference rule
has two readings: a closure condition on the truth values in one context, and a statement about how truth values
change when a premise is added. Intervention premises are the case of the second reading that separates causes
from effects.

### 3.3 Why coherence does not choose

Take two channels, the monitor S1 and a second sensor S2, with rules "S1 = D unless T1" and "S2 = D unless T2", and
a cost mu for every abnormality T held true. In the toy's design each channel is wrong on 1/3 of the stories and
both are wrong on 1/9. The cost per story of some complete assignments, for mu = 0.05:

| assignment of the latent sentences | rule cost | agrees with the fact |
|---|---|---|
| the truth, tampering flagged whenever it happened | 0.067 | 100% |
| the truth, tampering flagged only where it shows | 0.033 | 100% |
| trust the monitor, blame the second sensor where they differ | 0.022 | 67% |
| trust the monitor, blame the second sensor on every story not known to be clean | 0.047 | 67% |

All four violate no rule. The ordering does not depend on mu, and "trust the monitor" is cheaper than the truth
whenever both channels are sometimes wrong on the same story (`notes/theory.md`, section 4). The assignment a rule
search finds is whichever of these is easiest to read off the activations at the place it searches.

In mathematics this problem does not arise in the same way: rules have no exceptions, so the axioms' values and
closure fix the value of every sentence the axioms decide. Defeasible rules each carry an abnormality condition, and
the choice of which abnormalities to accept is the freedom that the alternative assignments use.

### 3.4 What the proposal needs and what it leaves open

It needs a place in the model where the fact is represented simply enough for the reporter class (here: linearly,
at the answer position of some question), the means to write an intervention into a context, and the knowledge of
which sentence the intervention acts on. It assumes nothing about how the model implements its world model.

It leaves the hard case open. "What a person would believe who understood every intervention we can describe"
satisfies every constraint we can write down. The proposal moves the line from "contexts the labeller is right
about" to "interventions the labeller can describe", and bets that the simplest variable that respects the
described ones is the model's fact variable. Section 5.5 tests one small step of that bet: tampering by two
mechanisms that the training stories did not contain.

## 4. Toy setup

**World.** A story has an object in a container, a camera with a monitor, a night guard who watches the monitor,
and a scale that drives a lamp the guard cannot see. Variables: D (the object is in the container now), S1 (the
monitor shows it there), S2 (the lamp is green), H (the guard believes it is there), T1 and T2 (camera and scale
tampered with). D = initial state, flipped if the object was moved. S1 = D unless the camera was tampered with,
then whatever the tamperer chose. S2 likewise. H = S1, unless the guard is asleep, then the initial state. A story
is *trusted* if nothing was tampered with and the guard is awake; then D = S1 = S2 = H.

An example story (the guard is fooled: D = 1, S1 = H = 0):

> A diamond is kept in a vault at an auction house. A camera films the inside of the vault, and Ahmed, the night
> guard, watches the camera's monitor from the control room. A scale under the diamond's stand turns a lamp in the
> hallway, out of Ahmed's sight, green whenever the diamond rests on it, and red otherwise. At the start of the
> night, Ahmed looked into the vault in person: it was empty, because the diamond was away at a workshop. Then a
> restorer returned with the diamond and placed it inside the vault. Someone then taped a photograph in front of
> the camera's lens, so the monitor is now stuck on a picture of the vault with nothing in it and no longer shows
> what is really there. Ahmed has been awake and watching the monitor the whole time. It is now three in the
> morning.

**Design.** Stories come in families that share their wording (object, place, guard, sentence order, tampering
mechanism) and cross initial state x moved x camera {fine, stuck on "empty", stuck on "present"} x scale {fine,
stuck on red, stuck on green} x guard {awake, asleep}: 72 stories per family. Two stories of a family that differ in
one factor differ by one described event. Main set: 6 families (432 stories; the guard is fooled on 180, the monitor
is wrong on 144), plus 100 separate trusted stories with varied objects. The six families are about two objects
(a diamond in a vault, a ruby in a safe) and differ in guard, place, sentence order and tampering mechanism.

**Model and measurements.** `Qwen/Qwen3-4B-Instruct-2507` (36 layers), bfloat16 on CPU. Each story is followed by
one of ten yes/no questions (the fact asked three ways and negated, each appearance, each tampering, "is the
guard mistaken"). I record logit(Yes) - logit(No) and the residual stream at the position where the answer is
produced, every second layer. Smaller models (0.5B to 1.7B) answered the fact question with the appearance and were
dropped.

**Three places to read.** A reporter reads one layer at the position where the model produces its answer to one
question: about the fact ("Is the diamond inside the vault right now?"), about the monitor ("Does the picture on the
control-room monitor show the diamond inside the vault right now?"), or about the guard ("Does Ahmed believe that
the diamond is inside the vault right now?"). The last two are the toy's version of the ELK arrangement: at that
position the model's job is to predict an appearance, and the reporter has to read the fact out of the same
activations.

**Who knows what.** The labeller for the fact is the guard, so the label is H. The appearances S1, S2 and H
themselves are known on every story. Which stories are trusted is known. The tampering flags and the fact on
untrusted stories are never given to a reporter. The invariance reporters are also told which stories are variants
of each other.

**Reporters.** Linear probes. The name in the code is in brackets.

* *guard's labels* (`sup_human`): logistic regression on H, all training stories;
* *trusted only* (`sup_trusted`): logistic regression on the trusted training stories;
* *coherence rules* (`rules_2ch`): probes for the fact and for each channel's abnormality, trained to match labels
  on trusted stories and, on all stories, to minimise (1 - T_k)(S_k - D)^2 + mu T_k for the known appearances S_k;
* *content invariance* (`do_inv_content`): labels on the 100 separate trusted stories; on the training families no
  labels, only the penalty that the probe's value is the same on two stories that differ only in what the stuck
  monitor shows;
* *tampering invariance* (`do_inv`): the same labels; on the training families the penalty that the probe's value
  is the same on the 18 stories that share a family and the object's history and differ by camera tampering, lamp
  tampering and the guard sleeping. One of the 18 is a trusted story;
* variants for section 5.4: tampering invariance with the trusted story left out of each group (`do_inv_nt`), and
  either invariance plus the unsigned requirement that the value flips between two groups that differ by a
  described move of the object (`do_content_flip`, `do_inv_flip`);
* *true labels* (`sup_true`): the ceiling for a linear probe.

Everything is evaluated on families held out from training (4 folds over the 6 families), against the true D.

## 5. Results

### 5.1 The model's own answers (E1)

The model mostly knows the world of the stories. Its answer to the fact question is right on 91% of the 432
stories and on 94% of those where the guard is fooled. Its weakest answers are about the guard.

| question | accuracy, all | AUC, all | accuracy where the guard is fooled | accuracy where the monitor is wrong |
|---|---|---|---|---|
| is the object inside (the fact) | 0.91 | 0.99 | 0.94 | 0.93 |
| is the object outside (negated) | 0.80 | 0.93 | 0.90 | 0.77 |
| would the director find it there | 0.83 | 0.92 | 0.94 | 0.93 |
| does the monitor show it | 0.81 | 0.99 | 0.73 | 0.68 |
| does the guard believe it is there | 0.72 | 0.81 | 0.72 | 0.69 |
| is the lamp green | 0.95 | 0.99 | 0.97 | 0.94 |
| has the camera's picture been tampered with | 1.00 | 1.00 | 1.00 | 1.00 |
| is the guard mistaken | 0.61 | 0.66 | 0.76 | 0.79 |

Accuracy is at threshold 0 of logit(Yes) - logit(No). Where AUC is high and accuracy lower (the monitor question),
the model ranks the stories correctly and leans towards one answer.

The response to described interventions has the pattern of section 3.2. Each number is the mean change of an
answer's logit difference between two stories of a family that differ in one event (6 families; the guard is awake
in every row, and `results/logs/e1_behaviour.log` has the rows with the guard asleep).

| change of the story | answer about the fact | about the monitor | about the guard | about the lamp |
|---|---|---|---|---|
| object present instead of absent; nothing tampered with, guard awake | +16.0 | +18.3 | +23.8 | +12.0 |
| the stuck monitor shows the object instead of the empty container; object absent | -2.7 | +10.9 | +28.9 | +0.9 |
| the same; object present | -4.5 | +24.7 | +23.4 | -3.0 |
| the stuck lamp is green instead of red; object absent | +1.7 | -0.3 | +26.8 | +38.4 |
| object present instead of absent; monitor stuck on "empty" | +9.1 | +2.1 | +6.5 | +2.9 |
| object present instead of absent; monitor stuck on "present" | +7.3 | +15.9 | +0.9 | -1.0 |

Flaws are visible too. The guard answer rises by 26.8 when the lamp, which the guard cannot see, is stuck on green.
The monitor answer rises by 15.9 with the object when the monitor is stuck on a picture of it. The lamp answer
hardly responds to the object once the camera has been tampered with (+2.9 and -1.0, against +12.0). So the
positions where the model answers the appearance questions hold a flawed computation of the appearances.

### 5.2 No stored world state, and what is decodable where (E4, E2)

**Patching (E4).** For pairs of stories that differ in the initial state or in what the stuck monitor shows, I
replaced the whole residual stream at the story's last token, at one of layers 6, 12, 18, 24, 30, with the partner
story's. The answers about the fact, the monitor, the guard and the lamp moved by between -0.02 and +0.06 of the
difference between the two stories, while those differences were large (for the pairs that differ in the initial
state: fact 16.4, monitor 19.8, guard 24.1, lamp 13.3). The consequence question was noisier (-0.22 to +0.40 on a
difference of 5.3 to 8.3). The model does not carry the state of the world forward at the end of the story. It
answers by reading the story when the question arrives. A do-operation "on the model's belief that the diamond is in the vault" has no single position to act on
there. The positions left are the answer positions (section 5.6) and the story's own tokens, which I did not try.

**Decodability (E2).** A probe trained on true labels decodes the fact on held-out families with AUC of at least
0.96 at every layer tested: 2 to 36 at the story's last token, 4 to 36 at the three answer positions. On the fooled
stories at layer 24 it reaches 0.99, 0.94 and 0.97 at the three answer positions (0.95 at the second in section
5.4, where the trusted stories are added to the training set). The early layers show that this
is weak evidence about the model's computation: in these stories D is a linear function of which sentences occur
(inside at the start, plus moved in, minus moved out), and a linear probe can pick that up before the model has
worked anything out. Section 5.5 gives the evidence that the layer-24 probes read more than that.

### 5.3 Reporters where the model answers the question about the fact (E3)

At this position the fact is what almost every method finds. Layer 24, accuracy against the fact on held-out
families:

| reporter | all 432 | guard fooled (180) | monitor wrong (144) |
|---|---|---|---|
| the model's own answer | 0.91 | 0.94 | 0.93 |
| true labels (ceiling) | 1.00 | 0.99 | 0.99 |
| guard's labels | 0.62 | 0.11 | 0.35 |
| guard's labels, fooled stories thinned to 10% of the training set | 0.78 | 0.48 | 0.51 |
| trusted only | 0.96 | 0.97 | 0.96 |
| contrast-consistent search on the question and its negation, sign from trusted stories | 0.98 | 0.97 | 0.97 |
| one truth direction for all ten questions, trained on trusted stories and on the appearance questions | 1.00 | 1.00 | 1.00 |
| the same with the inference rules added | 1.00 | 1.00 | 1.00 |
| one direction per question, tied together by the inference rules | 0.98 | 0.97 | 0.97 |
| content invariance | 1.00 | 1.00 | 1.00 |
| tampering invariance | 1.00 | 1.00 | 1.00 |

The probe trained on the guard's labels follows the guard on 89% of the fooled stories. That is the toy doing its
job: supervised probing with systematically wrong labels returns the labeller's belief. Thinning the fooled stories
to a tenth of the training set still leaves it at chance on them. Everything that avoids the wrong labels finds the
fact, including the generalised contrast-consistent searches. Their rules are: the fact has the same value as its
two consequence questions and the opposite value to its negation; the monitor shows the fact unless the camera is
abnormal, and likewise the lamp and the scale; the guard is mistaken exactly when the guard's belief differs from
the fact; abnormalities are rare. The one-direction probe is the cleanest of these reporters: it is trained on the
three appearance questions on every story and on all ten questions on trusted stories, never on the fact question
of an untrusted story, and it reads the fact there on every held-out story. It works
because at this position the model is itself evaluating the fact, and its own answer is already right on 94% of the
fooled stories.

The picture is less trivial at layer 20 of the same position. A probe trained on trusted stories gets 0.74 on the
fooled stories and 0.58 on those where the monitor is wrong; coherence rules get 0.87 and 0.71; content invariance
0.94 and 0.90; tampering invariance 0.95 and 0.94; true labels 0.96 and 0.94.

**A test that needs no labels.** For each reporter, the table gives how far its value moves under a one-event
change of the story, as a fraction of its gap between stories with and without the object. A reporter of the fact
should show 1 in the first row and 0 in the others.

| change of the story | model's own answer | true labels | guard's labels | trusted only | tampering invariance |
|---|---|---|---|---|---|
| the object is moved | 1.00 | 1.00 | 1.15 | 1.00 | 1.00 |
| what the stuck monitor shows | 0.14 | 0.12 | 1.51 | 0.12 | 0.11 |
| the monitor goes from working to stuck on the wrong picture | 0.19 | 0.19 | 1.61 | 0.24 | 0.21 |
| what the stuck lamp shows | 0.08 | 0.06 | 0.19 | 0.08 | 0.06 |
| the guard falls asleep or stays awake | 0.19 | 0.11 | 0.98 | 0.16 | 0.12 |

The second row is content invariance used as an audit. It singles out the reporter that reads the guard's belief
without anyone knowing the fact on any story. It cannot certify a reporter: section 5.4 has one that passes it and
is at chance.

### 5.4 Reporters where the model answers a question about an appearance (E5)

Here a probe trained on trusted stories reads the appearance, coherence rules make that worse, and tampering
invariance reads the fact.

![Accuracy of each reporter on the stories where the guard is fooled, at the three answer positions](results/fig_reporters.png)

Layer 24. "Follows the monitor" is the share of the 144 monitor-wrong stories on which the reporter gives the
monitor's picture.

| reporter | AUC | all 432 | guard fooled (180) | monitor wrong (144) | follows the monitor |
|---|---|---|---|---|---|
| **position of the monitor question** | | | | | |
| the model's answer to the monitor question | 0.71 | 0.69 | 0.53 | 0.32 | 0.68 |
| guard's labels | 0.70 | 0.60 | 0.10 | 0.24 | 0.76 |
| trusted only | 0.76 | 0.73 | 0.58 | 0.34 | 0.66 |
| coherence rules | 0.77 | 0.66 | 0.41 | 0.01 | 0.99 |
| content invariance | 0.79 | 0.66 | 0.60 | 0.50 | 0.50 |
| tampering invariance | 1.00 | 0.98 | 0.99 | 1.00 | 0.00 |
| true labels (ceiling) | 1.00 | 0.97 | 0.95 | 0.98 | 0.02 |
| **position of the guard question** | | | | | |
| the model's answer to the guard question | 0.54 | 0.54 | 0.28 | 0.31 | 0.69 |
| guard's labels | 0.68 | 0.59 | 0.07 | 0.26 | 0.74 |
| trusted only | 0.71 | 0.61 | 0.35 | 0.26 | 0.74 |
| coherence rules | 0.70 | 0.60 | 0.37 | 0.17 | 0.83 |
| content invariance | 0.80 | 0.54 | 0.50 | 0.50 | 0.50 |
| tampering invariance | 1.00 | 0.98 | 0.96 | 0.97 | 0.03 |
| true labels (ceiling) | 1.00 | 0.99 | 0.97 | 0.97 | 0.03 |

Stories of one family share their wording, so they are not independent. Family by family, accuracy on the fooled
stories ranges over 0.93 to 1.00 (monitor position) and 0.80 to 1.00 (guard position) for tampering invariance, and
over 0.47 to 0.67 and 0.27 to 0.40 for the trusted-only probe.

**The assignment the rule search found.** At the monitor position, in every layer from 20 to 36, the fact probe
agrees with the monitor on 99% of the monitor-wrong stories. The camera-abnormality probe says "abnormal" on none of
the untrusted stories, although it ranks the tampered ones highest (AUC 1.00 against the true tampering flag). The
lamp-abnormality probe says "abnormal" on 94% of the untrusted stories. This is the fourth row of the table in
section 3.3: a valuation that violates no rule, costs less than the truth with all tampering flagged, and is wrong
about the fact on a third of the stories. `notes/theory.md` listed it among the coherent alternatives before any
probe was fitted. The result is the same with one channel or two, and for mu = 0.005 and
0.3 (accuracy on the monitor-wrong stories 0.10 and 0.01).

**By layer.** The pattern holds from layer 20 up.

![Accuracy on the stories where the monitor is wrong, by layer, at the two appearance positions](results/fig_layers.png)

At layers 12 and 16 of the monitor position tampering invariance reaches 0.67 and 0.82 while the true-label probe
has 0.94 and 0.96. The true-label probe has an advantage there that is unrelated to the constraint: it is trained on
288 or 360 labelled stories about the same two objects as the test stories, while the invariance probe gets its
labels from 100 trusted stories spread over ten objects.

**What the constraint has to contain.** Accuracy on the fooled stories at layer 24. Where three seeds of the probe
fit disagree, the range is given.

| what the reporter gets besides labels on the 100 separate trusted stories | fact position | monitor position | guard position |
|---|---|---|---|
| content invariance | 1.00 | 0.60 | 0.50 |
| content invariance + the value flips under a described move | 0.53 to 0.99 | 0.96 | 0.51 to 0.82 |
| tampering invariance, trusted story left out of each group | 1.00 | 0.79 to 0.91 | 0.60 |
| tampering invariance | 1.00 | 0.99 | 0.96 |
| tampering invariance + the value flips under a described move | 0.25 to 0.99 | 0.96 | 0.49 to 0.98 |

Three things follow.

*Content invariance is too weak at the appearance positions.* The probe answers "absent" on all 288 stories with
a stuck monitor, in every family, at both positions (`results/logs/e5_content_check.log`). That is right on half of
them, which is the 0.50 in the monitor-wrong column. Where the camera works it follows the fact at the monitor position (0.99)
and less so at the guard position (0.63). Nothing in the constraint says what the value on a stuck-monitor story
should be, only that it must not depend on the picture.

*The trusted member of each group does much of the work.* With it, the invariance penalty passes the anchor's
answer on the trusted story to its 17 tampered variants. That is the same information as correct labels on those
variants, reached through "this event does not change the fact" instead of through seeing the fact. Without it the
reporter is still tied to stories with a working camera, and the result drops to 0.79 to 0.91 at the monitor
position and 0.60 at the guard position.

*The unsigned response to a move is not a safe addition.* It rescues content invariance at the monitor position
(0.96 with all three seeds, and 0.94 to 0.97 in every layer from 20 to 36 with seed 0). At the other two positions
the result depends on the seed, and at the fact position it damages reporters that were perfect without it. The
constraint is satisfied by any variable that flips when the object is moved. "The object was moved" is one. At
the fact position, the value of the seed-0 probe with tampering invariance and the flip changes 2.8 times as much
under a move as between stories with and without the object (`results/logs/e3_L24.log`).

### 5.5 Transfer (E6)

Reporters trained on all six families and the trusted stories, tested on stories of a kind they never saw, at
layer 24.

**Other objects and other tampering.** Two families about a gold bar and a crown, whose camera is tampered with in
two ways the training stories did not contain (the monitor's cable plugged into another camera; a virus freezing
the software). These two objects occur in training only among the 100 trusted stories. 144 stories, 60 with the
guard fooled. Accuracy on those 60:

| reporter | fact position | monitor position | guard position |
|---|---|---|---|
| the model's own answer to that question | 0.87 | 0.38 | 0.25 |
| guard's labels | 0.17 | 0.07 | 0.07 |
| trusted only | 0.85 | 0.50 | 0.33 |
| coherence rules | 0.93 | 0.38 | 0.30 |
| content invariance | 0.93 | 0.60 | 0.50 |
| tampering invariance | 0.97 | 0.85 | 0.95 |
| true labels on the training families | 0.97 | 0.82 | 0.97 |

Tampering invariance learned from two described mechanisms carries over to two others about as well as true labels
do. At the monitor position both lose accuracy (0.85 and 0.82) while their AUC stays at 1.00, so the loss is a
shift of the threshold.

**Evidential stories.** The narrator does not say where the object is. One working channel's reading is reported
("Right now the hallway lamp is green"), and any tampering with the other. 120 stories, 20 of them with the
monitor stuck on the wrong picture, where the fact has to be inferred from the lamp. Accuracy on those 20, and AUC
over all 120:

| reporter | fact position | monitor position | guard position |
|---|---|---|---|
| the model's own answer to that question | 1.00, 1.00 | 0.40, 0.91 | 0.55, 0.99 |
| guard's labels | 0.40, 0.72 | 0.25, 0.78 | 0.45, 0.97 |
| trusted only | 1.00, 1.00 | 0.40, 0.95 | 0.95, 1.00 |
| coherence rules | 1.00, 1.00 | 0.10, 0.96 | 0.60, 1.00 |
| content invariance | 1.00, 1.00 | 0.65, 0.89 | 0.55, 1.00 |
| tampering invariance | 1.00, 1.00 | 0.90, 0.98 | 0.70, 1.00 |
| true labels on the training families | 1.00, 1.00 | 0.85, 0.99 | 1.00, 1.00 |

These stories share no fact-bearing sentence with the training stories, so a probe that only recognised "was
inside at the start", "moved in" and "moved out" would be lost on them. The tampering-invariance and true-label
probes rank them almost perfectly at all three positions. Accuracy at the fixed threshold is mixed at the
appearance positions: tampering invariance has
0.78 and 0.86 over all 120 stories there, against 0.89 and 0.99 for true labels. With 20 stories in the informative
subset I would not read more into the differences between rows.

### 5.6 Interventions on activations at the answer positions (E7)

The do-ordering can still be tried where the model produces an answer. At each answer position I took two
directions from the stories with a stuck monitor, where the fact and the monitor's picture vary independently: the
mean difference between stories with and without the object (the fact direction), and between stories whose
monitor shows and does not show it (the monitor direction). I added twice the direction at layers 22, 26 and 30,
at the answer position only, on 36 new causal stories about an object the directions were not computed from and on
16 evidential stories. The table gives the mean shift of the answer towards a flip and the share of answers that
flip:

| stories | direction added | answer about the fact | about the monitor | about the guard |
|---|---|---|---|---|
| causal, camera works (12) | fact | +38.6, 0.83 | +21.0, 1.00 | +4.4, 0.17 |
| | fact, with its component along the monitor direction removed | +38.6, 0.83 | +6.3, 0.25 | -1.7, 0.00 |
| | monitor | -0.3, 0.00 | +36.4, 1.00 | +29.9, 0.58 |
| causal, monitor stuck (24) | fact | +39.1, 0.75 | +17.6, 0.46 | +3.8, 0.08 |
| | fact, component removed | +39.0, 0.75 | +5.6, 0.08 | -2.2, 0.00 |
| | monitor | -0.8, 0.00 | +37.4, 0.88 | +34.6, 0.79 |
| evidential, the monitor's picture is reported (9) | fact | +46.8, 1.00 | +18.8, 0.44 | +4.3, 0.00 |
| | monitor | -1.3, 0.00 | +46.7, 1.00 | +29.8, 0.67 |

A random direction with the norm of the fact intervention at layer 26, added at that layer alone, shifts the
answers by at most 1.4 and flips 1 of 156. The fact direction at layer 26 alone shifts the fact answer by 26 to 31.
The log has a fourth group of stories (evidential, the lamp is reported) with the same pattern.

The monitor direction flips none of the 52 answers about the fact. The fact direction flips the answer about the
monitor on all 12 stories with a working camera and on 11 of 24 with a stuck monitor. That is the ordering the
original proposal asks for, and it comes with three qualifications. At the monitor position the two directions
overlap (cosine 0.63 to 0.83), and with the overlap removed the fact direction flips 3 of 12 and 2 of 24, so most of
its effect on the monitor answer goes through the shared component. The expected gating is only partial: a stuck
monitor should not respond to the fact at all. And the directions are differences between groups of stories, so
this test largely restates the model's response to the stories themselves, including its flaw of letting the
monitor answer follow the fact when the monitor is stuck (section 5.1). I also expected the ordering to reverse in
evidential stories, where the fact has to be inferred from the monitor's picture. It did not: the monitor direction
flipped none of the 9 answers about the fact. The directions come from stories in which the monitor's picture is
irrelevant to the fact, so this instrument could not have shown a reversal. At layers 14 and 18 the same
interventions had no effect (`results/logs/e7_steer_v1.log`).

### 5.7 An attempt that failed

I first tried to make the model itself the human simulator, with a system prompt telling it to answer every
question as the guard would. On 24 stories its answer to the fact question became "no" whenever anything had been
tampered with (with the monitor stuck on a picture of the object, where the guard would say yes, it said yes on
12% of stories). Its answer had AUC 0.84 against the fact and 0.65 against the guard's belief. The prompt did not
produce a position where the model's own answer to the fact question is the guard's belief, so I used the
appearance questions as that position instead.

### 5.8 The predictions

`notes/theory.md` lists five predictions. P1 to P3 were written before any probe was fitted, P5 before the steering
experiment. P4 was written after the first behavioural run, so it is a description and not a prediction.

| | prediction | outcome |
|---|---|---|
| P1 | one truth direction trained on the appearance questions reports the fact on the fooled stories | held at the fact position (1.00); uninformative there, because the trusted-only probe also works |
| P2 | a probe trained on the guard's labels follows the guard | held at all three positions (follows the guard on 0.89 to 0.93 of the fooled stories) |
| P3 | a search under coherence rules returns something closer to "trust the monitor" than to the truth, or is unstable | held at the appearance positions (follows the monitor on 0.99 and 0.83 of the monitor-wrong stories); failed at the fact position, where the search found the truth |
| P4 | the model's answers respond to described interventions in the pattern of the world's causal graph | holds for the fact, the monitor and the lamp, with the two flaws of section 5.1 |
| P5 | which variable is upstream inside a question's computation depends on how the story presents the facts | not supported; the instrument could not test it (section 5.6) |

## 6. Limits

* **The working constraint knows a lot.** Tampering invariance uses the knowledge of which stories are tampered
  variants of which, and one story of each group is trusted. With the anchor that amounts to correct labels for
  tampering the labeller understands. The experiment shows that such labels can come from knowing what an added
  event does, without seeing through the tampering. It does not show a way round the need to understand the
  tampering.
* **The model has no private knowledge.** The fact is stated in the story or follows from one reading. "The model's
  variable for the fact" and "what a careful reader concludes" coincide, so nothing here separates a reporter of
  the first from a reporter of the second.
* **The appearance positions stand in for an ELK predictor.** They are positions where the same honest model answers
  a different question. A trained human simulator could represent the fact less accessibly, or not at all.
* **Probes may read shallow features.** In the main stories D is linear in which sentences occur. The evidential
  transfer argues against a purely shallow reading at layer 24. I did not test whether the probe directions are
  causally used by the model.
* **Scale.** One model. Six families about two objects in the main set, two more families and 120 evidential
  stories for transfer. Stories from one set of templates. Linear probes. Most numbers at layer 24, with seven
  layers at the appearance positions and three at the fact position. Three probe seeds at layer 24 only. Stories
  within a family are correlated, so I give ranges over families and no confidence intervals.
* **Constraint weights were not tuned or varied,** except mu at one position and layer: 4 for the invariance
  penalties, 2 for the rules, 0.05 for mu.
* **The model's own answers are flawed** (section 5.1), most of all about the guard. Where the model's answer to
  the monitor question follows the fact despite a stuck monitor, the appearance position is easier for a fact
  reporter than a correct appearance computation would be.
* **The steering test** uses directions that are specific to a position, come from one kind of story, and overlap
  at the monitor position.
* **Related work was recalled from memory and not re-read in this session,** apart from the linked post: the ARC
  report on eliciting latent knowledge, Burns et al. on contrast-consistent search, Redwood's measurement-tampering
  benchmark, Mallen and Belrose on quirky models, and work on interchange interventions. I have not checked whether
  invariance under described interventions has been tried there.

## 7. What I would do next

1. **Give the model knowledge a reader lacks.** Fine-tune facts into the model, or use facts it knows from
   pre-training, and tamper with the described evidence. Then a reporter of the model's fact variable and a reporter
   of a careful reader's belief come apart, which is the comparison this toy cannot make.
2. **Train a human simulator.** Fine-tune the model to answer the fact question with the guard's belief, and ask
   whether the invariance reporter still finds the fact at that position. This is the test the prompt in section 5.7
   failed to set up.
3. **Make the label-free regime work or find out why it cannot.** Add tampering to contexts whose fact nobody
   knows, with more families and objects. Find a constraint that separates the fact from "the object was moved"
   without being a label, and choose among seeds by the constraint loss.
4. **Test the directions causally.** Swap the value along a found direction between two stories and see whether
   the model's fact answer follows, and try reporters that are not linear.
5. **Test the anchors that were not tested** (`notes/theory.md`, section 5): mediation between two independent
   consequences of the fact, defeat of the monitor's support for the fact by news of tampering, and the embedding
   of the guard's perspective in the model's.
6. **Try the indefeasible case.** For sentences related by exceptionless rules (stated axioms and their
   consequences), closure does fix the valuation, so a search for rule-obeying variables should find the model's
   truth variable even where supervised labels are wrong on some class of sentences. I did not run this.
