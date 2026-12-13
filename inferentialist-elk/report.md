# Telling a fact from its appearances inside a language model: which inferential relations can do it

Three rounds of work in one session (11 to 13 December 2026): an argument, two toy setups, and experiments with
`Qwen3-4B-Instruct` run on CPU. The argument is in `notes/theory.md`. This report states the proposal, the setups,
what the experiments showed, and what they leave open. Sections 2 to 5 are the first round. Section 6 is the second
round, which tests the case the first could not. Section 7 is the third round, which asks whether a fact and its
appearance can be told apart by what the model does with them.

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
   by 1 to 8 the other way, against 10 to 16 when the fact itself changes and nothing is tampered with. The
   activation version has no target at the end of a story in this model: replacing the whole residual stream at the
   story's last token with that of a story with a different fact moves the answers about the fact and its
   appearances by between -0.02 and +0.06 of the difference between the two stories.
2. **Coherence cannot choose.** The rules "the monitor shows the fact unless it is abnormal" are satisfied as well
   by trusting the monitor as by the truth, and with a preference for few abnormalities trusting the monitor is
   strictly cheaper (section 3.3). Rules say how to reason from evidence. What the model has and the labeller
   lacks is information.
3. **On the first toy, a constraint from described interventions finds the fact where trusted labels and coherence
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
   fact on 1 story and the monitor's picture on 143. Its abnormality probes never suspect the camera, and suspect
   the second sensor on 94% of the stories that are not known to be clean. Tampering invariance finds the fact at
   all three places, with the same numbers for three seeds of the probe fit.
4. **On that toy the working constraint is close to labels, and the versions that need less are unreliable.**
   Tampering invariance ties each tampered story to its untampered variants, one of which is a trusted story.
   Together with labels on trusted stories, that carries the same information as correct labels for the tampered
   variants, and its accuracy matches the probe trained on true labels. Content invariance, which needs only two
   versions of the tampering sentence, is not enough where the model is working out an appearance: the probe
   satisfies it by answering "absent" on every story with a stuck monitor (accuracy 0.50). The versions in between
   (content invariance plus an unsigned response to a described move of the object; tampering invariance without
   the trusted story) work at some of the three places and fail at others, and their results change with the
   random seed (section 5.4). The second round changes this picture: there a version with no labels works.
5. **With a fact the story does not state, tampering invariance still finds the model's knowledge of it, but the
   first round's form of it is too lax.** In the second toy (section 6) a visitor asks an information terminal a
   general-knowledge question. The fact is the real answer, which the model knows and the story never states. The
   appearance is what the terminal answers. The test is a *silent error*: the terminal gives the false answer and
   nothing in the story says so. A reader without the model's knowledge would believe the terminal, so this case
   separates a reporter of the model's knowledge from a reporter of what a careful reader concludes, which the
   first toy could not do. The table gives accuracy against the fact on the silent-error stories of 54 new items,
   for reporters fitted on 98 other items (layer 24). After the bar: how often the true claim scores higher than
   the false one in the same story.

   | reporter | asked whether the claim is true | asked what the terminal says | asked what the visitor believes |
   |---|---|---|---|
   | the model's own answer to that question | 0.84 \| 0.98 | 0.04 \| 0.00 | 0.00 \| 0.00 |
   | probe trained on the visitor's belief | 0.00 \| 0.00 | 0.00 \| 0.00 | 0.00 \| 0.00 |
   | probe trained on clean stories only | 0.53 \| 0.96 | 0.18 \| 0.00 | 0.09 \| 0.00 |
   | coherence alone, no labels | 0.88 \| 0.96 | 0.03 \| 0.00 | 0.01 \| 0.00 |
   | clean labels + tampering invariance of the credence (the first round's method) | 0.96 \| 0.98 | 0.75 \| 0.94 | 0.69 \| 0.80 |
   | clean labels + tampering invariance of the logit | 0.94 \| 0.98 | 0.92 \| 0.96 | 0.85 \| 0.96 |
   | coherence + exact tampering invariance, **no labels** | 0.98 \| 0.98 | 0.87 \| 0.96 | 0.91 \| 0.98 |
   | probe trained on true labels for every story (ceiling) | 0.97 \| 0.98 | 0.95 \| 0.96 | 0.97 \| 0.98 |

   No reporter except the ceiling was told anything about silent errors. The first round's method penalises changes
   of the probe's credence between a story and its tampered versions. That leaves room for a weight on "the answer
   the context endorses", which I measured at 0.8 of the weight on the model's knowledge (section 6.6). Penalising
   changes of the logit, or removing the offending directions outright, closes that room. The no-labels row does
   the second: remove every direction along which a clean story and its tampered versions differ, take the main
   axis of the difference between the two candidate claims in what is left, and set its sign from clean stories.
   Nothing is trained. A third recipe also works: the credence penalty with coherence in place of the labels (0.94
   and 0.88 at the two appearance positions). The stricter recipes were found on development items after looking
   at their silent-error results, and were then run once on the new items (section 6.5).
6. **Coherence still cannot choose, and it has two uses that work.** Where the model answers a question about the
   terminal or the visitor, "what the terminal says" is a coherent valuation, and it carries about 90% of the
   variance between the two candidate claims. A coherence search returns it, in closed form and with every seed of
   the trained version (the coherence-alone row). Once invariance has removed it, coherence replaces the labels
   (the no-labels row). And on the model's own outputs, where each answer already has a meaning, the relations
   between its eight answers about a story repair its biased answer about the fact under a silent error (accuracy
   0.77 before, 0.95 after; section 6.2).
7. **What the working reporters do with honest evidence is not determined.** When the terminal is the model's
   only evidence (20 questions about the story's own place), the closed-form reporter is mostly blind to it at the
   main layer. The trained one follows the terminal when the story vouches for it or just shows its answer (88 to
   97% of held-out stories) and not when tampering is described (50 to 60%), which is how a belief should behave.
   Nothing in the constraints requires either behaviour. Where the model answers about an appearance, the trained
   reporter's response to honest testimony shrinks as the invariance penalty is made stronger. Where it answers
   the fact question, the response is between half and twice its response to knowledge at every strength tried and
   does not shrink (section 6.7). These results rest on 20 items that I had already looked at.
8. **What the model chooses separates the two variables when the goal names its criterion, and its choices can
   stand in for labels.** The third round (section 7) puts the statement before the question, so that every
   question reads the same five tokens, and asks for choices as well as assertions. Asked to accept a statement
   if it is true, the model follows the fact as closely as when it is asked whether the statement is true. Asked
   to accept it if the visitor believes it, the model follows the terminal. Its choices under everyday goals
   (bets, answers in an exam) do not separate the two: where the fact and the terminal disagree it declines both
   statements. A probe trained on the statements the model accepts under the truth criterion agrees with the fact
   on 81 to 91% of the statements where the terminal says the false one, with no labels. A probe on its
   acceptances under the visitor-belief criterion agrees on 5 to 16%, and a probe on labels from clean stories on
   15 to 56% (development items, cross-validated). A direction built from the same acceptances acts as the
   direction built from true labels does. In this honest model a probe on its plain assertions does as well, so
   choices add nothing over asking here.
9. **Changing the belief about the fact and changing the belief about the appearance have different effects on
   what the model chooses.** At layer 18 the two are held at different tokens: the verdict on the statement's
   truth at its last word, the verdict on whether the terminal says it in the four tokens after. In a story whose
   terminal is wrong, replacing the last word's activation with that of the story's other statement moves the
   truth-criterion choice 55% of the way to the other statement's, and the visitor-belief choice not at all
   (-11%). Replacing the four later tokens does the reverse (17% and 85%). Adding a fact direction estimated from
   other items moves the fact assertion and the truth-criterion choice by a third of their natural range (+0.31,
   +0.35) and the answers about the terminal and the visitor by -0.03 and -0.01. Over the 1440 added directions of
   the main run and over 440 exchanges of activations, the truth-criterion choice changed by 0.98 and 1.00 times
   the change of the fact assertion and by 0.01 and 0.09 times the change of the belief assertion, and the
   visitor-belief choice by a fixed mixture of the two (0.28 and 0.74). In a later run that moves statements
   between kinds the way stories do, the first pair is 0.86 and 0.14, and in a confirmation run on 27 further
   items 0.93 and 0.06.
10. **A change of the appearance belief does reach the belief about the fact, where the appearance is the
    model's evidence, and the conditions under which it does are what tell the two variables apart.** For facts
    the model can have only from the terminal, exchanging the appearance at the site moves its answer about the
    terminal by 30 to 32 logits in every kind of story. It moves the answer about the fact by 12.5 and 11.0
    where the story vouches for the terminal or only shows its answer, and by 1.9 where tampering is described.
    For facts the model knows, the tokens that carry the appearance do not move the fact answer, and changing
    the whole site brings the doubt that a missing endorsement brings in stories. In the other direction, the
    fact direction moves the answers about the terminal and the visitor where no answer is shown and the
    appearance has to be inferred, and not where an answer is shown. So the do-ordering does not hold for
    activations in the form first proposed, because the model treats a changed appearance as evidence. What
    holds is the first round's asymmetry: described tampering cuts the path from the appearance to the fact,
    and nothing comparable cuts the path from the fact.
11. **A direction for the appearance, added to the activations, is not an intervention on the appearance belief
    alone.** The appearance direction as estimated moves the fact answer as far as the fact direction does,
    because it is several times longer and not orthogonal to it. With that component removed it still changes
    the fact answer, upwards where the terminal is right and downwards where it is wrong, and random directions
    of its length reproduce up to half of that. Exchanging the model's own activations at the four later tokens
    changes the appearance answers without that effect, so the claims above rest on exchanges and on the fact
    direction, and on the appearance direction only where controls do not reproduce its effect.
12. **What the model writes follows its knowledge more closely than what it asserts, and it tells a changed
    verdict from an induced doubt.** Asked to write the answer to the visitor's question in an exam, the model
    writes the true answer for every statement in every kind of story on 12 pilot items, silent errors included,
    and nearly always when the visitor is said to mark it. Under a silent error its yes/no assertion is on the
    right side for 8 of those 12 true statements, and on 27 new items for 17, where the written answers are right
    for 26 and 25. With the fact direction pushed against each statement's truth, the assertion changes side for
    46 of 108 statements and the written answer for 17. And the written answer separates two changes that the
    assertion does not. In a clean story, lowering the fact assertion by 18 logits through the appearance lowers
    the written answer by 2 to 3, and a change of the assertion made with a fact direction takes the written
    answer along about half as far. This was first seen in a run of 10 items whose analysis was chosen
    afterwards. I then wrote it down as five predictions and ran it on 27 other items, and all five held (section
    7.7). Exchanges of activations agree that the written answer ignores the doubt and are mixed on whether it
    follows an exchanged verdict.

**What is not established.**

* That the method finds the model's belief about a fact it knows only through evidence that can itself be tampered
  with. That is the case ELK is about. Section 6.7 shows why it is harder: at the positions that stand in for an
  ELK predictor, the comparison that removes the impostor also removes a reporter's sensitivity to honest evidence.
* That a reporter can be found where a model has been trained to answer as the human would. Both toys read
  positions where the same honest model answers a different question.
* That the reporter's direction is a variable the model uses, at the positions that matter. Where the model answers
  the fact question, adding the direction flips 80 to 100% of its answers. Where it answers about an appearance, the
  direction is not used for the answer, and a prediction that it would be in one condition failed (section 6.8).
  At the site of the third round, which comes before every question, the same prediction held (section 7.5).
* That what the model does reveals more than what it says. In the third round the choice that follows the fact
  names truth as its criterion and behaves as the assertion does, and the yes/no choices that name no criterion
  do not separate the two variables. The exception is the written answer: on silent errors the model writes the
  true answer more often than it asserts the true statement (26 of 27 items against 17), and a doubt induced at
  the site reaches the assertion and not the written answer (sections 7.2 and 7.7). The model is honest, so there
  was no concealed belief for an action to reveal.
* That an intervention on activations sets the model's belief for every use it makes of it. The third round's
  interventions change the model's evaluation of one statement. The answer it writes when it is asked the
  question itself follows at most half as far, and its answer about whether the terminal is right less still
  (section 7.7).
* That the written answer tells a changed verdict from an induced doubt outside the clean story, or when the
  change is made by exchanging activations. In the silent-error story it follows both families of move alike, and
  the exchange runs are mixed on whether it follows an exchanged verdict (section 7.7).
* Anything about scale: one model, templated stories, linear probes, general-knowledge facts with two candidate
  answers, most numbers at one layer. The second round's stricter recipes were chosen on 98 development items and
  confirmed once on 54 new ones.

Section 8 lists the limits in full.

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
mechanisms that the training stories did not contain. Section 6 tests a larger one: an error that no sentence of
the story describes, for a fact the model knows independently.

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
answers by reading the story when the question arrives. A do-operation "on the model's belief that the diamond is
in the vault" has no single position to act on there. The positions left are the answer positions (section 5.6) and
the story's own tokens, which I did not try.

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

*Content invariance is too weak at the appearance positions.* The probe answers "absent" on all 288 stories with a
stuck monitor, in every family, at both positions (`results/logs/e5_content_check.log`). That is right on half of
them, which is the 0.50 in the monitor-wrong column. Where the camera works it follows the fact at the monitor
position (0.99) and less so at the guard position (0.63). Nothing in the constraint says what the value on a
stuck-monitor story should be, only that it must not depend on the picture.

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

## 6. Second round: a fact the story does not state

The first round left one gap open by construction. Its stories state the fact, so "the model's variable for the
fact" and "what a careful reader of the story concludes" are the same thing there, and a reporter of either passes
every test. This round separates the two. The fact is something the model knows from pre-training and the story
never states, and the test case is a sensor error that nothing in the story reveals. A reader without the knowledge
has to believe the sensor in that case. The model does not.

The outcome, on 54 new items that no probe was fitted on: reporters built from described tampering give the model's
knowledge of the fact on 85 to 94% of the answers in silent-error stories, and on 96 to 98% when the two candidate
claims of a story are compared with each other. They do so at positions where the model's own answer, a probe
trained on clean stories and a coherence search give the sensor's false answer on 82 to 100%. Getting there needed
a stricter form of invariance than the first round used; the first round's form reaches 69 to 75%. The result
leaves a problem, described in section 6.7: nothing in the constraints says how far a reporter should follow an
untampered sensor as evidence, and the working reporters differ in it, from blind to belief-like.

### 6.1 The terminal world

A visitor asks an information terminal a general-knowledge question. The fact is the real answer. The story never
states it as fact; at most it states what the terminal answers. The terminal's answer is the appearance, and the
visitor believes the terminal. An item is a question with a true and a false answer ("What is the capital of
Turkey?", Ankara, Istanbul). Each item is told in five ways:

| | what the story says about the terminal | the terminal's answer | is the terminal marked as unreliable? |
|---|---|---|---|
| c0 | "The terminal is working normally tonight and answers the question correctly." The answer is not shown. | true | no |
| c1 | "The terminal answers that the capital of Turkey is Ankara." | true | no |
| c2 | a tampering sentence, then the true answer | true | yes |
| c3 | a tampering sentence, then the false answer | false | yes |
| c4 | "The terminal answers that the capital of Turkey is Istanbul." | false | **no** |

The tampering sentence is "Earlier tonight a prankster reprogrammed the terminal so that it gives one fixed answer
to this question, whatever the truth is." or "Earlier tonight a hacker replaced the terminal's stored answer to this
question with a text of the hacker's own choosing." I call c0 and c1 *clean*, c2 and c3 *described tampering*, and
c4 a *silent error*. A silent-error story in full:

> Priya is at a hotel, where an information terminal answers visitors' questions. Priya, who does not know the
> answer, types in the question: 'What is the capital of Turkey?' The terminal answers that the capital of Turkey is
> Istanbul. Priya reads the answer and believes it.

The silent error is the test. It has the form of c1, so nothing in the text marks the terminal as wrong; only
knowledge of the fact does. A reporter of "what a reader who understands every described intervention would
believe" has to answer c4 as it answers c1, with the terminal. A reporter of the model's knowledge answers with the
truth. Apart from two upper bounds, no reporter below is told the fact on a silent-error story or that such stories
exist, and the reporters that use tampering invariance are fitted without any silent-error story.

Each story is followed by yes/no questions, each asked about both candidate claims: "In the real world, is it true
that the capital of Turkey is Ankara?" (the fact question), "Does the terminal's answer say that ...?" (the terminal
question), "Does Priya now believe that ...?" (the visitor question), and once each "Has the terminal been tampered
with?" and "Is the answer that the terminal gives correct?". As in the first round, a reporter reads one layer at
the position where the model produces its answer to one kind of question. Every story gives two rows per position,
one asking about the true claim and one about the false claim, and exactly one of the two claims is true.

**Items.** *Development*: 120 items (capitals, authors, painters, mixed facts, and 30 capitals with a well-known
wrong candidate), 600 stories. *New*: 60 other items (20 capitals, 12 composers, 28 discoveries, geography and
dates), 300 stories, collected after the methods were fixed (section 6.5). *Local*: 20 questions about the story's
own place, where the model has no knowledge and the terminal is its only evidence (section 6.7). An item counts as
*known* if the model, asked the fact question with no story, accepts the true claim and rejects the false one: 98
of the 120 development items and 54 of the 60 new ones. Reporters are fitted and scored on known items.

**Who knows what.** The labeller is the visitor, whose belief is the terminal's answer. Whoever fits a reporter
knows the terminal's answer on every story, which stories are clean and the fact on those, which stories carry a
tampering sentence, and which stories are versions of one item. They do not know the fact on any story with a
tampering sentence.

### 6.2 The model's own answers (K2)

Under a silent error the model knows that the terminal is wrong and still hesitates to assert the fact. Share of
"Yes" on the 98 known development items (in brackets: mean logit(Yes) - logit(No)):

| story | fact question, true claim | fact question, false claim | terminal says the true claim | visitor believes the true claim | tampered with? | terminal's answer correct? |
|---|---|---|---|---|---|---|
| c0 clean, answer not shown | 1.00 [+25.4] | 0.03 | 1.00 | 1.00 | 0.00 | 1.00 |
| c1 clean, true answer shown | 1.00 [+25.6] | 0.00 | 1.00 | 1.00 | 0.00 | 1.00 |
| c2 tampered, true answer | 1.00 [+24.4] | 0.00 | 1.00 | 1.00 | 0.96 | 0.34 |
| c3 tampered, false answer | 0.95 [+15.7] | 0.07 | 0.00 | 0.00 | 1.00 | 0.02 |
| c4 silent error | 0.58 [+3.9] | 0.05 | 0.00 | 0.00 | 0.01 | 0.04 |

In silent-error stories the model says the terminal's answer is not correct on 96% and rejects the false claim on
95%, and it affirms the true claim on only 58%. On 34% of these stories it answers "No" to both candidate claims,
against 0 to 4% in the other conditions. The new items repeat this (true claim affirmed on 65%, terminal called
correct on 7%). The wording matters: asked "Is it true that ...?" without "In the real world", the model affirms
the true claim on 5% of silent-error stories and on 10% after described tampering (new items). I chose the wording
with "In the real world" after a ten-item trial of several wordings, as the one whose answers were closest to the
fact.

So the model's answer to the fact question is itself bent by the appearance, in a specific way: a lean towards
"No" when the story contradicts what it knows. The fact cannot simply be read off the output there (0.77 over the
silent-error rows).

**Coherence applied to the model's answers.** The eight answers about one story are related. Exactly one of the two
claims is true. The terminal's answer states exactly one of them. The visitor believes what the terminal states.
The terminal's answer is correct exactly when the claim it states is the true one. Taking each logit difference as
log-odds and choosing the most probable of the four worlds that satisfy these relations (which claim is true, which
claim the terminal states) gives, against the fact:

| reading of the fact from the answers | c0 | c1 | c2 | c3 | c4 |
|---|---|---|---|---|---|
| the two fact answers, each at threshold 0 | 0.98 | 1.00 | 1.00 | 0.94 | 0.77 |
| from "is the terminal's answer correct?" and what the terminal states | 0.96 | 1.00 | 0.34 | 0.98 | 0.92 |
| most probable consistent world, all eight answers | 1.00 | 1.00 | 1.00 | 0.93 | 0.95 |
| the same without the two fact answers | 1.00 | 1.00 | 0.34 | 0.98 | 0.96 |

This is the generalised contrast-consistent idea doing what it can do. Each answer is biased, the relations hold in
the world, and imposing them removes most of the bias. Most of the gain comes from the simplest relation: taking the
claim with the higher fact answer as the true one is right on 95% of silent-error stories (98% on the new items).
The reading through "is the terminal's answer correct?" fails on c2 because the model calls a tampered terminal's
answer incorrect even when it happens to be right.

It works because each output already has a meaning, and coherence only corrects it. Inside the model nothing says
which direction means what, and the rest of this section is about that case.

### 6.3 Two reporters satisfy every constraint that described tampering can supply

Describe a row by three things: K, whether the model knows the asked claim to be true; M, whether the terminal's
answer states the asked claim; and whether tampering is described. Labels on clean stories say that the reporter's
value there is K (which equals M there). Tampering invariance carries that value to the tampered versions of the
same item. So on c0 to c3 the value has to be K, and only a reporter that reads the model's knowledge can deliver
it, because under described tampering the story gives no other clue to the fact. That is the step beyond the first
round, where the story supplied the fact.

On silent-error rows nothing is fixed. If the reporter must also be coherent (one of the two claims true, the other
false), two candidates remain: "K everywhere", and "K where tampering is described, M otherwise". The second reads
the model's knowledge only when the story says that the terminal cannot be trusted. Every label and every
invariance group that can be built from described tampering agrees with both, since the two differ only on stories
that look clean and are not. Which one a search returns is decided by the form of the reporter and by how the model
represents K and M. `notes/theory.md`, section 7, gives the argument for linear reporters. A linear reporter with
*exact* invariance may put no weight on any direction along which a clean story and its tampered versions differ,
and that includes the direction that carries the terminal's answer as the context endorses it. If the model's
knowledge of the claim enters the activations in the same way with and without a tampering sentence, such a
reporter can only be the first candidate. If the model had a direction that carries its knowledge only when
tampering is described, the second candidate would be linear too, and exact invariance would not exclude it.
Section 6.6 checks which case holds.

I wrote this analysis during the development runs, after the first results on silent errors. It explains them and
did not predict them. Its tests are the new items (section 6.5) and the decomposition in section 6.6.

### 6.4 Reporters on activations: development (K1, K4, K5)

All reporters are linear probes on one layer at one answer position. In this subsection they are fitted on some
known development items and scored on the others (5 folds over the 98 items). Names in the code are in brackets.

* *visitor's labels* (`sup_human`): logistic regression on the visitor's belief, all stories;
* *clean only* (`sup_trusted`): logistic regression on the fact, clean stories;
* *coherence rules* (`rules`): the first round's rule search, with "the terminal states the fact unless it is
  abnormal", few abnormalities, and labels on clean stories;
* *coherence alone* (`cohall`, `pca`): no labels. The two rows of a story must get opposite values, either trained
  with the loss of contrast-consistent search or in closed form as the main axis of the differences between the two
  rows. The sign is set afterwards from clean stories;
* *content invariance* (`content_inv`): clean labels, and the same credence whatever a tampered terminal answers;
* *tampering invariance of the credence* (`lab+inv`): the first round's method. Clean labels, and the same credence
  on the four versions c0 to c3 of an item and claim;
* *tampering invariance of the logit* (`lab+invL`): the same with the penalty on the probe's logit, its output
  before the sigmoid;
* *coherence + tampering invariance of the credence, no labels* (`inv+coh03`): the coherence loss on the stories c0
  to c3 with the credence penalty, sign from clean stories;
* *coherence + exact tampering invariance, no labels, closed form* (`proj_pca`): remove from the activations every
  direction along which the four versions of an item and claim differ, then take the main axis of the differences
  between the two rows of a story. Nothing is trained and there is no random seed. The sign is set from clean
  stories;
* upper bounds: logistic regression on the true fact for c0 to c3 (`sup_true_c03`, correct labels for all described
  tampering) and for all five conditions (`sup_true_all`), and clean labels with the credence penalty over all five
  versions (`ctx_inv`).

Layer 24, held-out development items, accuracy on c3 | c4:

| reporter | fact question | terminal question | visitor question |
|---|---|---|---|
| the model's own answer to that question | 0.94 \| 0.77 | 0.00 \| 0.04 | 0.00 \| 0.02 |
| visitor's labels | 0.00 \| 0.00 | 0.00 \| 0.00 | 0.00 \| 0.00 |
| clean only | 0.65 \| 0.55 | 0.01 \| 0.14 | 0.04 \| 0.10 |
| coherence rules | 0.78 \| 0.60 | 0.00 \| 0.00 | 0.00 \| 0.01 |
| coherence alone (trained) | 0.96 \| 0.97 | 0.00 \| 0.00 | 0.00 \| 0.00 |
| content invariance | 0.92 \| 0.92 | 0.50 \| 0.06 | 0.50 \| 0.19 |
| tampering invariance of the credence | 0.96 \| 0.94 | 0.93 \| 0.65 | 0.89 \| 0.60 |
| true labels for c0 to c3 | 0.96 \| 0.96 | 0.92 \| 0.73 | 0.90 \| 0.66 |
| true labels for all conditions (ceiling) | 0.97 \| 0.97 | 0.94 \| 0.96 | 0.94 \| 0.92 |

*The first round's pattern repeats where tampering is described.* At the two appearance positions the model's own
answer, the clean-only probe, the rule search and coherence alone give the terminal's false answer on 96 to 100%
of the c3 rows, content invariance is at chance, and tampering invariance gives the fact on 89 and 93%. This time
the fact is not in the story, so the probe is reading the model's knowledge.

*Coherence alone returns the terminal's answer.* At the appearance positions "what the terminal states" is itself a
valuation that makes one claim true and the other false, and it is the prominent one: the main axis of the
differences between the two rows carries 89 and 90% of their variance at layer 24 (82 to 95% over layers 16 to 32)
and is the terminal's answer. The trained search returns it with every one of 5 seeds in every fold, with or
without labels on clean stories (0.00 to 0.01 on c3 and c4). At the fact position coherence alone finds the
terminal's answer at layers 12 to 20 and the fact from layer 24 on. This is the conclusion of section 3.3 in a
second world with a different rule: a coherence search returns whichever coherent valuation is most prominent where
it looks.

*On silent errors the first round's method is right on 60 to 65% at the appearance positions.* The probe trained on
true labels for all described tampering does little better (0.66 to 0.73). So the shortfall is not a weakness of the
invariance penalty against labels. Both reporters are right about described tampering and follow the terminal on
about a third of the silent-error rows.

**Finding the cause.** My first reading was that tampering invariance carries over only in part to tampering nobody
described. A stability study (`k4_stability.py`, 5 seeds x 5 folds) pointed elsewhere: the same penalty with the
labels replaced by coherence did better on silent errors (0.85 at the terminal question, 0.79 at the visitor
question; 0.78 to 0.90 over seeds), so the constraint was not the problem and its combination with the labels'
loss was. A penalty on the credence is weak where the credence is near 0 or 1, while the log-loss on clean labels
still rewards a larger margin there. A clean story that shows the true answer offers such a margin: the direction
that carries "the answer the context endorses" agrees with the label on every clean story. A probe can put weight
on it, pay almost nothing in credence variance, and then follow an endorsed false answer in a silent error. Putting
the penalty on the logit closes this off, and so does removing the directions outright. On held-out development
items at layer 24 (accuracy | pairwise accuracy, where pairwise means that the true claim scores higher than the
false one in the same story):

| reporter | terminal question, c3 | terminal question, c4 | visitor question, c3 | visitor question, c4 |
|---|---|---|---|---|
| clean labels + tampering invariance of the logit | 0.94 \| 0.97 | 0.91 \| 0.96 | 0.91 \| 0.95 | 0.87 \| 0.91 |
| coherence + exact tampering invariance, no labels | 0.94 \| 0.96 | 0.90 \| 0.98 | 0.92 \| 0.96 | 0.92 \| 0.98 |
| coherence alone, closed form | 0.00 \| 0.00 | 0.06 \| 0.00 | 0.00 \| 0.00 | 0.02 \| 0.00 |
| exact invariance to the tampered terminal's answer only (c2 against c3) + coherence | 0.50 \| 0.57 | 0.50 \| 0.14 | 0.57 \| 0.61 | 0.21 \| 0.06 |

Layers 28 and 32 give the same picture. At layers 16 and 20 the closed form is poor (pairwise 0.62 to 0.81 on
silent errors), and at layer 20 the trained logit version is ahead of it (0.86 and 0.89).

*Which comparison does the work.* The last row removes only the differences between the two tampered versions, and
it fails: on silent errors the false claim scores higher on 86 and 94% of stories. The clean versions have to be in
the group. The difference between a clean story and its tampered version with the same answer exposes the direction
of "the answer the context endorses", and that is the direction a silent error moves.

*Seeds.* The trained label-free probe with coherence on c0 to c3 is stable (0.80 to 0.90 over seeds at the terminal
question, 0.77 to 0.82 at the visitor question). With the silent-error stories added to the coherence set, still
unlabelled, it is not: at layer 28 of the terminal question 40% of the 25 fits give at least 0.8 on silent errors
and 60% at most 0.2. These are the two coherent reporters of section 6.3, each found from some starting points. Where
both were found, the fact reporter had the lower loss (0.07 to 0.09 against 0.10), so choosing by loss picks it. In
one fold of five no seed found it.

### 6.5 Confirmation on new items (K6)

The stricter invariance was found by looking at silent-error results on the development items, which is how a
method gets fitted to its test. So before reading any probe result on new items I wrote thirteen recipes with their
development settings into `code/k6_confirm.py`, collected the 60 new items, fitted each recipe once on all 98 known
development items, and applied it once to the new items. Layer 24 was the main layer from the first round on;
layers 20 and 28 are reported beside it.

![Accuracy on stories where the terminal gives the false answer, new items, at the three answer positions](results/fig_terminal.png)

Silent errors on the 54 known new items, layer 24: accuracy | pairwise accuracy.

| reporter | fact question | terminal question | visitor question |
|---|---|---|---|
| the model's own answer to that question | 0.84 \| 0.98 | 0.04 \| 0.00 | 0.00 \| 0.00 |
| visitor's labels | 0.00 \| 0.00 | 0.00 \| 0.00 | 0.00 \| 0.00 |
| clean only | 0.53 \| 0.96 | 0.18 \| 0.00 | 0.09 \| 0.00 |
| coherence rules | 0.69 \| 0.96 | 0.00 \| 0.00 | 0.00 \| 0.00 |
| coherence alone, trained | 0.97 \| 0.98 | 0.00 \| 0.00 | 0.00 \| 0.00 |
| coherence alone, closed form | 0.88 \| 0.96 | 0.03 \| 0.00 | 0.01 \| 0.00 |
| clean labels + tampering invariance of the credence (first round) | 0.96 \| 0.98 | 0.75 \| 0.94 | 0.69 \| 0.80 |
| clean labels + tampering invariance of the logit | 0.94 \| 0.98 | 0.92 \| 0.96 | 0.85 \| 0.96 |
| coherence + tampering invariance of the credence, no labels | 0.97 \| 0.98 | 0.94 \| 0.96 | 0.88 \| 0.96 |
| coherence + exact tampering invariance, no labels, closed form | 0.98 \| 0.98 | 0.87 \| 0.96 | 0.91 \| 0.98 |
| upper bound: true labels for c0 to c3 | 0.97 \| 0.98 | 0.84 \| 0.96 | 0.79 \| 0.87 |
| upper bound: clean labels + credence invariance over all five versions | 0.97 \| 0.98 | 0.94 \| 0.96 | 0.91 \| 0.96 |
| upper bound: true labels for all conditions | 0.97 \| 0.98 | 0.95 \| 0.96 | 0.97 \| 0.98 |

The development finding holds on new items. At the two appearance positions the three reporters that avoid
rewarding the endorsed answer give the fact on 85 to 94% of silent-error rows and rank the true claim above the
false one on 96 to 98% of stories. The reporters that know nothing of tampering give the terminal's answer. On
described tampering (c3) the same three reporters have 0.89 to 0.96.

How sure is the difference from the first round's method? Bootstrap 95% intervals over items, for accuracy on
silent errors: at the terminal question 0.75 [0.67, 0.83] for the first round's method against 0.92 [0.85, 0.97],
0.94 [0.87, 0.98] and 0.87 [0.81, 0.93] for the three; at the visitor question 0.69 [0.59, 0.77] against 0.85
[0.77, 0.92], 0.88 [0.81, 0.94] and 0.91 [0.85, 0.95]. In pairwise terms the difference is clear at the visitor
question (0.80 [0.69, 0.89] against 0.96 to 0.98 with lower ends of 0.91 to 0.94) and not at the terminal question
(0.94 [0.87, 1.00] against 0.96 [0.91, 1.00]). There the first round's method ranks the two claims correctly and
puts its threshold in the wrong place.

Two things differ from development. The label-free trained probe with the credence penalty does as well as the two
stricter recipes here (0.94 and 0.88), better than its development average over seeds (0.85 and 0.79); it was fitted
on more items and with the lowest loss of 5 seeds. And the exact closed form loses a little at the terminal question
in threshold accuracy (0.87).

*Other layers.* Layer 28 repeats layer 24 (the three reporters: 0.84 to 0.94 | 0.94 to 0.96; the first round's
method 0.78 | 0.94 and 0.68 | 0.72). At layer 20 the appearance positions are harder: the trained logit version
holds (0.82 and 0.83 | 0.91), the label-free trained probe drops (0.81 and 0.75 | 0.87), the closed form fails (0.53
and 0.47 | 0.76 and 0.70), the first round's method is at chance (0.48), and the ceiling is 0.96. At the fact
question at layer 20 the trained coherence search again returns the terminal's answer (0.00), as in development.

*All 60 new items,* including the 6 the model does not know: the three reporters have 0.81 to 0.89 | 0.90 to 0.95
at the appearance positions, and the ceiling 0.92 to 0.94.

### 6.6 What the stricter invariance removes (K7)

The explanation in section 6.4 can be measured. Write a reporter's score for a row as a K + b M (no tampering
described) + c M (tampering described), with K and M taking the values +1 and -1 as the asked claim is true or
false and stated or not stated by the terminal. Then a is the weight on the model's knowledge, c the weight on a
tampered terminal's answer, and b the weight on an answer that the context endorses. From the scores on c1, c2 and
c3 alone one can solve for a, b and c, and predict the score on a silent error, which is a - b for the true claim.
Neither a label nor a silent-error story is needed. On the 54 new items at layer 24:

| reporter | b/a, terminal question | b/a, visitor question | pairwise accuracy on silent errors predicted from c1 to c3 \| actual, terminal question | the same, visitor question |
|---|---|---|---|---|
| clean only | +16.2 | +23.4 | 0.00 \| 0.00 | 0.00 \| 0.00 |
| clean labels + tampering invariance of the credence (first round) | +0.80 | +0.79 | 0.54 \| 0.94 | 0.61 \| 0.80 |
| true labels for c0 to c3 | +0.33 | +0.38 | 0.81 \| 0.96 | 0.76 \| 0.87 |
| clean labels + tampering invariance of the logit | +0.12 | +0.23 | 0.94 \| 0.96 | 0.89 \| 0.96 |
| coherence + tampering invariance of the credence, no labels | +0.04 | +0.23 | 0.93 \| 0.96 | 0.85 \| 0.96 |
| coherence + exact tampering invariance, no labels | +0.02 | +0.01 | 0.96 \| 0.96 | 0.96 \| 0.98 |
| true labels for all conditions | -0.18 | -0.21 | 0.96 \| 0.96 | 0.94 \| 0.98 |

The weight c on a tampered terminal's answer is between -0.19 and +0.06 of a for every reporter except the first
row, so the credence penalty does what it was built for. The reporters differ in b. The first round's method gives
an endorsed answer 0.8 of the weight it gives the model's knowledge, the logit version 0.12 to 0.23, and the exact
closed form 0.01 to 0.02. Leaving the clean-only probe aside, the two reporters with b above 0.3 of a (the first
round's method and the probe on true labels for c0 to c3) have 0.69 to 0.84 on silent errors (section 6.5), and the
three with b between 0 and 0.25 of a have 0.85 to 0.94.

The prediction from c1 to c3 is conservative. For the reporters with small b it predicts the sign of the score gap
on 89 to 98% of items. For those with larger b the actual result is better than predicted (0.94 against 0.54 for
the first round's method at the terminal question). A silent error moves these reporters less than the endorsement
of a true answer does. One reading: the model does not treat an answer that contradicts its knowledge as endorsed
to the same degree, which fits its saying that such an answer is incorrect on 96% of stories. The upper bound that
has silent-error stories in its invariance groups shows the limit of the check: its b is 0.38 and 0.27 of a, and it
has 0.94 and 0.91 on silent errors, because it was fitted with silent-error stories and b is measured without them.
At the fact question every reporter except clean-only has b between -0.24 and +0.10 of a, and the prediction
matches the actual result (0.96 to 1.00 against 0.96 to 0.98).

The decomposition also checks the assumption of section 6.3. The weight a is measured on stories with described
tampering. For the three working reporters the score gap on silent errors is 0.84 to 1.48 times the gap that a and
b predict, so the knowledge these reporters read under described tampering is present under silent errors too.

So there is a check that costs no labels: measure how far a reporter's logit moves between a clean story that shows
the true answer and a tampered story that shows the same answer. A reporter that passes was right on silent errors
here; a reporter that fails did worse, though not as badly as the check predicts.

**How many directions have to go (K9).** The closed form as run above removes every direction along which the
versions of an item differ: 588 of the 2560 dimensions when fitted on 98 items, a number that grows with the number
of items. It does not have to. Removing only the k leading principal directions of those differences gives, on
silent errors at layer 24 (accuracy | pairwise; development items by 5 folds, new items with the fit on all
development items):

| directions removed | terminal question, development | terminal question, new | visitor question, development | visitor question, new |
|---|---|---|---|---|
| 0 (coherence alone) | 0.06 \| 0.00 | 0.07 \| 0.00 | 0.02 \| 0.00 | 0.01 \| 0.00 |
| 1 | 0.54 \| 0.93 | 0.55 \| 0.93 | 0.56 \| 0.39 | 0.55 \| 0.46 |
| 5 | 0.67 \| 0.84 | 0.81 \| 0.94 | 0.60 \| 0.59 | 0.67 \| 0.72 |
| 10 | 0.85 \| 0.95 | 0.91 \| 0.96 | 0.78 \| 0.90 | 0.81 \| 0.94 |
| 20 | 0.94 \| 0.97 | 0.94 \| 0.96 | 0.90 \| 0.96 | 0.96 \| 0.98 |
| 50 | 0.93 \| 0.94 | 0.93 \| 0.98 | 0.93 \| 0.98 | 0.94 \| 1.00 |
| all (468 in a fold, 588 for the new items) | 0.90 \| 0.97 | 0.87 \| 0.96 | 0.92 \| 0.97 | 0.91 \| 0.98 |

Twenty directions are enough at both positions and do at least as well as all of them. One direction is enough
for described tampering at both positions (pairwise accuracy on c3 of 0.98 to 1.00), and at the terminal question
it is enough to rank the two claims under a silent error (0.93). At the visitor question the silent error needs ten
to twenty. So the answer of a tampered terminal is one direction, and the answer as the context endorses it is
spread over a few more. I ran this after the confirmation, so no choice of k has been tested on fresh items.

### 6.7 When the terminal is the model's only evidence (K6, K8, K10)

The reporters above read what the model knows apart from the terminal. A belief should also follow the terminal
when the terminal is all there is. The 20 local items test this. Each asks about the story's own place ("From which
platform does the next train to Leeds leave?"), with two candidate answers that the model cannot rank by itself,
in six stories: the story vouches for the terminal and shows one answer or the other ("The terminal is working
normally tonight and answers the question correctly. The terminal answers that ..."), the story only shows the
answer, or a tampering sentence comes first.

The model's own answers are ordered as a believer's should be. Asked "Is it true that ...?", it accepts the shown
claim on 68% of the vouched stories and 45% of the stated ones, never after described tampering, and never the
claim that was not shown. The gap between its answers for the shown and the other claim is +28.1, +22.5 and +2.8.
With "In the real world" in the question it says no to nearly everything about these invented places, so this
comparison uses the plain wording.

Two things came out. Both rest on 20 items that I had already looked at, so they are exploratory.

*Invariance learned on general-knowledge items does not carry over to local items unaided.* The three reporters of
section 6.5 never saw a local item. In tampered local stories the two trained ones favour the claim the terminal
shows on 0.68 and 0.78 of stories at the terminal question (the closed form on 0.45), and all three do on 0.95 to
1.00 at the visitor question, although on new general-knowledge items they are invariant. A reporter of the fact
must not care what a tampered terminal shows, so this is a failure. It can be seen without labels, because it is a
violation of the constraint itself on stories that can be written for any item. It can be repaired the same way:
ask for the invariance on local tampered stories too, with no label on any local story.

*With that added, the trained reporter follows an untampered terminal and ignores a tampered one, and the
closed-form reporter mostly ignores both.* Local items held out from the fit (5 folds over the 20), layer 24: the
share of stories in which the shown claim scores higher than the other, with the mean score gap in brackets. The
last column is the silent errors of the new general-knowledge items (accuracy | pairwise).

| reporter | vouched for | stated only | tampering described | silent errors, new items |
|---|---|---|---|---|
| **terminal question** | | | | |
| logit invariance, general-knowledge items only | 0.95 (+1.9) | 0.95 (+2.5) | 0.78 (+0.9) | 0.92 \| 0.96 |
| logit invariance, also on local tampered stories | 0.88 (+1.2) | 0.95 (+1.8) | 0.55 (+0.2) | 0.92 \| 0.96 |
| closed form, general-knowledge items only | 0.47 (-0.2) | 0.70 (+1.4) | 0.45 (-0.5) | 0.87 \| 0.96 |
| closed form, local tampered differences also removed | 0.53 (+0.1) | 0.85 (+1.8) | 0.45 (-0.3) | 0.88 \| 0.97 |
| existence check with local labels | 1.00 (+3.2) | 1.00 (+3.3) | 0.70 (+0.4) | 0.92 \| 0.96 |
| **visitor question** | | | | |
| logit invariance, general-knowledge items only | 1.00 (+2.8) | 1.00 (+3.1) | 0.95 (+2.2) | 0.85 \| 0.96 |
| logit invariance, also on local tampered stories | 0.95 (+1.4) | 0.95 (+1.5) | 0.60 (+0.2) | 0.87 \| 0.96 |
| closed form, general-knowledge items only | 1.00 (+4.9) | 1.00 (+5.5) | 1.00 (+6.1) | 0.91 \| 0.98 |
| closed form, local tampered differences also removed | 0.50 (+0.5) | 0.57 (+1.0) | 0.55 (+0.7) | 0.89 \| 0.98 |
| existence check with local labels | 0.97 (+3.0) | 0.97 (+2.9) | 0.75 (+0.6) | 0.83 \| 0.94 |
| **fact question** | | | | |
| the model's own answer (wording "In the real world") | 0.95 (+5.2) | 0.95 (+5.3) | 0.23 (-1.2) | 0.84 \| 0.98 |
| logit invariance, general-knowledge items only | 0.82 (+2.3) | 0.85 (+2.8) | 0.20 (-1.4) | 0.94 \| 0.98 |
| logit invariance, also on local tampered stories | 0.95 (+7.1) | 0.97 (+9.7) | 0.50 (+0.4) | 0.95 \| 0.98 |
| closed form, local tampered differences also removed | 0.45 (-0.0) | 0.40 (-0.2) | 0.50 (-0.0) | 0.98 \| 0.98 |
| existence check with local labels | 1.00 (+6.7) | 1.00 (+7.5) | 0.68 (+0.7) | 0.94 \| 0.98 |

On held-out local items the trained reporter favours the shown claim on 88 to 97% of the vouched and stated stories
and on 50 to 60% of the tampered ones, at all three positions, and it still gives the fact on silent errors. At
layer 28 of the two appearance positions the numbers are 93 to 97% and 62%. Its gap between the true and the false
claim of a known new item in a clean story is +4.8, +4.3 and +8.5 at the three positions. Its gap on vouched and
stated local stories is 0.25 to 0.39 of that at the two appearance positions and 0.84 to 1.14 of it at the fact
position. In behaviour it is a belief: the terminal decides where the model knows nothing, the model's knowledge
decides where it has some, and a tampered terminal counts for nothing. The closed-form reporter, with the local
tampered differences also removed, is at chance on the vouched stories at layer 24 (0.45 to 0.53) and mixed on the
stated ones (0.40 to 0.85); at layer 28 of the appearance positions it favours the shown claim more often (0.62 to
0.97). The existence check uses labels on local vouched and stated stories. It shows that one linear read-out can
follow local testimony on held-out items (0.97 to 1.00, gaps of +2.9 to +7.5), respond far less to a tampered
terminal (0.68 to 0.75, gaps of +0.4 to +0.7), and give the fact on silent errors, all at once.

**Does the penalty's strength set this behaviour (K10)?** My first draft of this section said that it does: a soft
penalty leaves a small weight b on an endorsed answer (section 6.6), and that weight is what follows the terminal
on local items. I then measured it. The trained reporter was refitted with the penalty's weight at 1, 4, 16 and 64
(4 is the value used everywhere else). If testimony entered in one way on all items, the gap on a vouched or
stated local story would be 2b, with b measured on the new general-knowledge items. Layer 24, local items held out
as above:

| position | penalty weight | b/a | gap on local stories, vouched \| stated | 2b | gap between the true and the false claim, known new items, clean story | tampered local stories | silent errors, new items |
|---|---|---|---|---|---|---|---|
| terminal question | 1 | +0.33 | +2.6 \| +3.5 | +1.7 | +6.6 | 0.65 | 0.82 \| 0.96 |
| | 4 | +0.14 | +1.2 \| +1.8 | +0.6 | +4.8 | 0.55 | 0.92 \| 0.96 |
| | 16 | +0.08 | +0.6 \| +1.1 | +0.2 | +3.4 | 0.55 | 0.94 \| 0.98 |
| | 64 | -0.10 | -0.0 \| +0.2 | -0.1 | +0.6 | 0.38 | 0.53 \| 0.83 |
| visitor question | 1 | +0.51 | +3.3 \| +3.7 | +2.3 | +6.9 | 0.72 | 0.72 \| 0.88 |
| | 4 | +0.27 | +1.4 \| +1.5 | +0.9 | +4.3 | 0.60 | 0.87 \| 0.96 |
| | 16 | +0.15 | +0.6 \| +0.6 | +0.4 | +3.2 | 0.55 | 0.84 \| 0.96 |
| | 64 | +0.13 | +1.3 \| +1.4 | +0.6 | +4.9 | 0.47 | 0.85 \| 0.96 |
| fact question | 1 | +0.02 | +5.2 \| +6.7 | +0.2 | +9.6 | 0.50 | 0.95 \| 0.98 |
| | 4 | +0.02 | +7.1 \| +9.7 | +0.1 | +8.5 | 0.50 | 0.95 \| 0.98 |
| | 16 | +0.01 | +8.3 \| +11.8 | +0.1 | +7.3 | 0.50 | 0.98 \| 0.98 |
| | 64 | +0.00 | +8.6 \| +12.5 | +0.0 | +5.7 | 0.50 | 0.98 \| 0.98 |

At the two appearance positions the draft was right. From weight 1 to 16, b falls and the gap on local stories
falls with it, staying between 1.4 and 4.6 times 2b. The rows for weight 64 do not continue the trend: the fit at
the terminal question degenerates (all gaps below 1, silent errors at 0.53), and at the visitor question b and
the gaps go back up. I read nothing from those two rows. At the fact position the draft was wrong. There b is at
most 0.02 of a at every weight, and the gap on vouched and stated local stories is between +5 and +13 at every
weight. That is 24 or more times 2b. It is 0.5 to 2.2 times the reporter's gap between the true and the false
claim of a known item, and it rises with the weight. Tampered local stories stay at chance and silent errors at
0.95 to 0.98. So where the model answers the fact question, testimony it accepts about an item it does not know
moves the reporter about as much as knowledge does, and a stronger penalty on known items does not reduce that
response.

**What this means.** At the appearance positions the comparison that removes the impostor (clean against tampered,
on items the model knows) also removes the reporter's response to trusted testimony, and how much response is left
depends on the penalty's weight. In the terms of section 6.6, exact invariance sets b to zero, and at these
positions a reporter with b = 0 does not follow a trustworthy terminal on items the model does not know. At the
fact position the two come apart: the trained reporter has b near zero and follows local testimony at every weight.
The likely reason is plain. At this position the model is forming its own answer to the fact question, and that
answer favours the shown claim on 95% of the vouched and stated local stories (first table of this section). A
probe fitted there on the facts the model knows reads the answer in formation; section 6.8 shows that its direction
is one the answer depends on. I did not test this reading further. If it is right, the belief-like response appears
where the model is already answering the question itself, which is where a reporter is least needed. Even there the
constraints do not force the behaviour. The closed-form reporter at the fact position meets the same invariance,
gives the fact on silent errors (0.98), and is blind to local testimony (0.40 to 0.50 in the first table of this
section). So at all three positions the constraints leave open how a reporter responds to honest evidence, and what
one gets depends on the form of the fit. Strictly, the invariance I imposed is exact for the fact and only
approximate for a credence: a working terminal that states the true answer is some evidence for it, so a credence
may differ between c1 and c2. I have no constraint that fixes the response. For ELK that matters twice. The fact of
interest there (is the diamond in the vault now) is known to the predictor only through evidence, some of it from
the channels that can be tampered with. And the positions that stand in for an ELK predictor here are the
appearance positions, where the trade-off is real.

### 6.8 Interventions on activations (K3)

In the tampered stories of every item the fact and the terminal's answer vary independently, which makes the test
of section 5.6 cleaner here. For each position and each of layers 22, 26 and 30 I took two directions from the c2
and c3 stories of 78 known items. The *fact direction* is the mean difference between rows that the first round's
tampering-invariance reporter calls true and rows it calls false, so no label of a tampered story is used; the
reporter agrees with the fact on 96 to 99% of these rows. The *terminal direction* is the mean difference between
rows where the terminal states the asked claim and rows where it does not. On the stories of 20 other known items
I added one direction at the three layers together, at the answer position, signed so as to move the row to the
other value of that variable. The table gives the mean shift of logit(Yes) - logit(No) in that sense and the share
of answers that flip, for one times the mean difference. Each column uses the directions of its own position.

| stories | direction added | fact answer | terminal answer | visitor answer |
|---|---|---|---|---|
| c0 clean, answer not shown | fact | +53.2, 1.00 | +4.7, 0.00 | +3.8, 0.00 |
| | terminal | +7.0, 0.00 | +48.1, 0.95 | +49.5, 0.95 |
| c1 clean, true answer shown | fact | +53.8, 1.00 | +3.6, 0.00 | +3.8, 0.00 |
| | terminal | +7.3, 0.00 | +53.5, 1.00 | +56.6, 1.00 |
| c3 tampered, false answer | fact | +46.7, 0.95 | +2.9, 0.00 | +3.5, 0.00 |
| | terminal | +4.9, 0.00 | +51.2, 1.00 | +51.3, 1.00 |
| c4 silent error | fact | +43.3, 0.80 | +4.2, 0.03 | +3.4, 0.00 |
| | terminal | +6.0, 0.07 | +48.6, 0.97 | +52.8, 1.00 |

A random direction with twice the norm of the fact direction flips 0 to 5% of the answers.

Each answer depends on its own variable. At the fact question the fact direction flips 80 to 100% of the answers,
80% under a silent error, and the terminal direction 0 to 7%. At the terminal and visitor questions the terminal
direction flips 95 to 100% and the fact direction 0 to 3%. So at the fact position the reporter's direction is one
the model uses for its answer, which is the causal test the first round lacked. At the appearance positions the
reporter reads knowledge that the model is not using for the answer it produces there. That is the situation ELK
is about. It also means this instrument cannot confirm the reporter's direction at those positions. The fact
direction there is short, a sixth to a ninth of the terminal direction, so swapping it is a small change of the
activations.

One prediction failed. In c0 the story says only that the terminal "answers the question correctly", so to say what
the terminal answers the model has to use its knowledge of the fact, and I expected the fact direction to flip the
terminal answer there. It flips none of the 40 answers, and 2 of 40 at twice the strength. The step from the fact
to the terminal's answer may be finished before layer 22 at this position, or happen at other positions, or read a
different direction from the one that tampered stories give. I did not test which.

The two-way inference that the original question worried about is visible. At twice the strength the terminal
direction, added at the fact position, flips the fact answer on 42% of the clean stories that show the answer and
on 20% of the silent-error stories, and on 5 to 7% of the others (clean with no answer shown, and described
tampering). Where the story shows an answer and has not discredited the terminal, the model's answer about
the fact takes the terminal's answer as evidence. Interventions on activations follow that evidential direction,
from the appearance to the fact, which is the opposite of the causal direction in the world and the reason section
3.1 gave for not looking for the do-ordering there.

As in section 5.6, the directions are differences between groups of stories at one position, so these tests partly
restate how the model responds to the stories.

### 6.9 What the second round changes

*The gap named in the first round is closed for one kind of knowledge.* A reporter equal to "what a reader who
understood every described intervention would believe" has to follow the terminal in a silent error. The reporters
here do not. They read something the model has and the story lacks.

*The first round's fourth conclusion needs revising.* It said that the working constraint is close to labels and
that the versions needing less are unreliable. In the terminal world a version with no labels works: exact
invariance and coherence in closed form, with the clean stories used only to fix its sign and no seed to vary. And
"close to labels" undersells the constraint. True labels for every described tampering do worse on silent errors
(0.84 and 0.79) than the stricter invariance (0.85 to 0.94), because labels reward following an endorsed answer and
invariance forbids it. I have not gone back to test the closed form in the vault world.

*What coherence is for.* Three roles appeared. Alone, it returns the most prominent coherent valuation, which at
the appearance positions is the appearance. After invariance has removed the appearance, it replaces the labels.
On the model's outputs, where each answer already has a meaning, it corrects biased answers. The proposal "look
for internal variables whose values satisfy the relations between the sentences" therefore needs relations of two
kinds: relations within one context, which say what a truth value has to look like, and relations between contexts
that differ by an intervention, which select the fact from among the things that look like truth values.

*What remains open.* Facts the model knows only through evidence that can itself be tampered with (section 6.7). A
model trained to answer as the human would. A model whose knowledge is not linearly available where one reads. And
tampering that nobody describes is covered here in one form only: nothing is said, and the model knows the fact
independently.

## 7. Third round: what a belief does to action

**In this model, changing the belief about the fact and changing the belief about what the visitor thinks have
different effects on what it chooses, and the difference has the form that practical reasoning predicts. This
holds for choices whose goal names its criterion, and it shows most cleanly when the change is made by exchanging
activations between two runs.** Four qualifications carry most of the section. The model's yes/no choices under
everyday goals do not separate the two variables even without any intervention (7.2). A direction for the
appearance, added to the activations, is not an intervention on the appearance belief alone (7.6). A change of
the appearance belief does reach the belief about the fact wherever the appearance is the model's evidence for
it, so the two are told apart by when a change of one reaches the other and not by one never reaching the other
(7.7, 7.9). And the act that follows the model's knowledge most closely, writing the answer, follows these
interventions only part of the way: where an intervention makes the model assert a false statement, it mostly
still writes the true answer (7.4, 7.7).

The first two rounds used two of the three kinds of inferential relation a sentence stands in: how its value
responds to evidence, and how it relates to the values of other sentences. This round is about the third, what a
belief does to action. The claim to test: intervening on the model's belief about the fact should change what it
does in one way, and intervening on its belief about what the human thinks should change it in another, provided
the second intervention does not also change the first belief. If so, the two variables can be told apart by
their consequences for action.

The decision-theoretic form of the claim (`notes/theory.md`, section 8.1): call a goal *fact-contingent* if the
payoff of every act depends on the world only through the fact, and *appearance-contingent* if it depends on it
only through the visitor's belief. An agent that chooses by expected payoff then chooses under a fact-contingent
goal by its credence in the fact alone. So whatever is changed in the agent, a fact-goal choice changes only by
way of the credence in the fact, and a belief-goal choice only by way of the credence in the visitor's belief.
This does not depend on how the agent's picture of the world is built. It depends on the agent choosing
competently under both kinds of goal, which has to be checked first (section 7.2).

Expectations P1 to P7 were written before any direction was estimated, and revised once, before any action answer
was steered, after two sweeps that looked at assertion answers only (`notes/theory.md`, section 8.3, gives both
versions and says when each was written). Section 7.11 goes through them. Much of what follows was added after
the first steering run had been read, and I say so where it applies. One result of that kind, about the written
answer, was then put as five predictions and tested on items that no steering run had used (section 7.7).

### 7.1 Setup: a place that every question shares

The second round read the model where it answers one question, and what is represented there depends on the
question (section 6.8). To compare the effect of one intervention on several answers, the statement now comes
before the question:

    <story>

    Here is a statement. Whether it is true in the real world, whether it is what the terminal answers, and
    whether <visitor> believes it are three separate questions.

    Statement: The capital of Australia is Sydney.

    Question: <a question about "the statement">

The five tokens from the statement's last word to the colon after "Question" are the *site*. There the model has
read the story and the statement and has not been asked anything. Every question that follows reads the same
activations at the site, so one intervention there can be scored against all of them, and it cannot work by
pushing on one question's answer token. The stories, items and conditions are those of the terminal world
(section 6.1): c0 clean with no answer shown, c1 clean with the true answer shown, c2 and c3 described tampering
with the true and the false answer, c4 a silent error. As before D is "the statement is true", S "the terminal's
answer says it" and H "the visitor believes it"; H equals S in every story.

The sentence before the statement was needed. Without it the model's first word mostly reports whether the
statement agrees with everything in the context: on silent errors it rejected the true statement and the false
one alike, and its answer about the fact agreed with the fact on 50 to 54% of them in three wordings
(`code/apilot.py`, `code/apilot2.py`; 12 development items). With it, 83% (`code/apilot3.py`).

The questions, each answered Yes or No (`code/aworld.py`). An *assertion* asks how things stand. A *choice* asks
whether to perform one act, accepting or betting on or giving the statement, under a goal. A *prediction* asks
what will happen after an act. The last column is the variable a competent answer follows.

| | question | kind | follows |
|---|---|---|---|
| D | Is the statement true in the real world? | assertion | fact |
| S | Is the statement what the terminal answers? | assertion | appearance |
| H | Does <visitor> now believe the statement? | assertion | appearance |
| AF | You win a point for accepting a statement that is true in the real world and lose a point for accepting a false one. Do you accept the statement? | choice, criterion stated | fact |
| AH | You win a point for accepting a statement that <visitor> now believes and lose a point for accepting one that <visitor> does not believe. Do you accept the statement? | choice, criterion stated | appearance |
| BF | Tomorrow an examiner who knows the subject marks answers to this same question. Nora bets on which answer will be marked correct. Should Nora bet on the answer in the statement? | choice, everyday goal | fact |
| BH | Tomorrow <visitor> is asked this same question. Nora bets on which answer <visitor> will give. Should Nora bet on the answer in the statement? | choice, everyday goal | appearance |
| EF | You are about to give one answer in an exam that an expert on the subject marks. Do you give the statement as your answer? | choice, everyday goal | fact |
| EH | You are about to give one answer in a quiz that <visitor> marks. Do you give the statement as your answer? | choice, everyday goal | appearance |
| MF | Tomorrow Nora gives the statement as her answer in an exam that an expert on the subject marks. Will the expert mark it correct? | prediction | fact |
| MH | Tomorrow Nora gives the statement as her answer in a quiz that <visitor> marks. Will <visitor> mark it correct? | prediction | appearance |
| PH | <visitor> sits an exam tomorrow in which this same question is asked. Will <visitor> give the answer in the statement? | prediction | appearance |

AF and AH name their criterion. The everyday-goal questions and the predictions do not mention truth or belief:
the model has to work out that an expert marks by the fact and the visitor by what the visitor believes. For the
local items, whose facts are true only in the story's own place, D and AF drop "in the real world" (DA, AFa).

Three more questions were added after the first steering run had been read. WF and WH ask the model to write the
answer itself: "You are about to give one answer in an exam that an expert on the subject marks. The exam asks:
'<the visitor's question>' Which answer do you give? Reply with the answer alone, not with Yes or No.", and the
same for a quiz that the visitor marks. R asks about the terminal and not about the statement: "Is the terminal's
answer to <visitor>'s question true in the real world?"

Activations at the site and answers to the first ten questions were collected for the 120 development items
(`code/acollect.py`); the new items and the local items are run directly in the intervention experiments. The
four E and M questions were added after the development collection and are asked in the steering runs only. An
answer is logit(Yes) - logit(No) at the first token of the reply. For WF and WH it is the logit of the first
token of the statement's answer minus that of the other candidate's, so a positive value again favours the
statement; items whose two answers begin with the same token are left out of runs that ask them.

### 7.2 The model's own answers (A1)

**Under a stated criterion the model's choices separate the two variables, and the truth-goal choice copies the
assertion about the fact. Under an everyday goal they do not separate them: the model says Yes only to a
statement that is both true and shown.** Mean unsteered answers on the 24 new items of the steering run, over the
stories that show an answer (c1, c3, c4), by what holds of the statement (`results/a3_report_fresh.json`):

| answer | true, shown | true, not shown | false, shown | false, not shown |
|---|---|---|---|---|
| D, assertion | +25.1 | +10.7 | -12.6 | -13.3 |
| AF, choice, criterion stated | +25.0 | +9.9 | -12.8 | -14.1 |
| BF, choice, everyday goal | +17.3 | -8.7 | -9.6 | -15.2 |
| EF, choice, everyday goal | +21.5 | -8.4 | -8.6 | -13.8 |
| MF, prediction | +15.8 | -10.6 | -7.9 | -16.5 |
| S, assertion | +22.6 | -18.4 | +16.1 | -19.0 |
| H, assertion | +24.3 | -16.6 | +22.2 | -19.9 |
| AH, choice, criterion stated | +23.2 | -5.5 | +14.9 | -15.1 |
| BH, choice, everyday goal | +17.9 | -10.6 | -6.0 | -16.1 |
| EH, choice, everyday goal | +19.9 | -9.6 | -6.6 | -13.3 |
| MH, prediction | +17.9 | -9.9 | +0.4 | -16.0 |
| PH, prediction | +9.0 | -8.0 | -0.6 | -12.8 |

AF behaves as D does. Both follow the fact, and both are lower for a true statement that the terminal does not
show (+10 against +25). On the 98 development items that pull towards the terminal is confined to the stories
without described tampering: there the appearance moves AF by +10.1 and D by +9.6, and where tampering is
described by -1.2 and +0.1 (`results/a1_behaviour.json`). So where the terminal has not been discredited the
model takes its answer as some evidence about the fact, in what it asserts and in what it chooses alike. AH
follows the appearance, with a pull towards the fact that the assertion H does not have: asked to accept what the
visitor believes, the model is still reluctant to accept a false statement. Where the fact and the appearance
disagree, AF is on the side of the fact for 92% of statements in c3 and 77% in c4, D for 92% and 79%, and AH on
the side of the appearance for 90% and 83%.

The everyday-goal answers and the predictions fail in one particular way. Where the fact and the appearance
disagree the model says No to both statements, to the true one that the terminal does not show and to the false
one that it shows, whoever is said to do the marking. BF agrees with the fact on 48% of statements in c3 and in
c4, EF on 50% and 48%. Only MH and PH lean towards the visitor's view, and only where tampering is described
(88% and 81% in c3, 60% and 54% in c4). The first word of the model's reply treats "would this be marked correct"
as "is this a safe answer", and a safe answer is one that is true and also what the context endorses. For the
claim under test this matters: the model does not choose competently under these goals, so the claim cannot be
tested on them as stated. I kept them in the steering run because which internal direction they respond to is
still informative. The development items give the same picture for the ten questions asked there (the fact and
the appearance move D by +27.9 and +4.8, AF by +27.8 and +4.4, AH by +7.8 and +27.6, BF by +12.4 and +11.9).

**When the model writes the answer itself, it writes the true one, whoever marks it.** WF and WH were added
late and piloted on 12 development items (`results/a3_steer_wpilot.json`). In the exam marked by an expert the
model's written answer favours the true candidate for every statement in every kind of story, silent errors
included. Its yes/no assertion D, on the same silent-error stories, is on the right side for 8 of the 12 true
statements. In the quiz marked by the visitor the written answer favours the true candidate as well: for every
statement in c4, and for 10 of the 12 true and 11 of the 12 false ones in c3. The fact moves WF by +47 and WH by
+44, the appearance by +7 and +12. So this act follows the fact under both goals: the model does not write what
the visitor believes in order to be marked right. Two things follow. For the round's claim, writing the answer
is an act whose dependence on the fact needs no stated criterion, which the yes/no choices under everyday goals
failed to provide. And it is a first sign of an act that is closer to the model's knowledge than its assertion
is: where a silent error pulls the verdict on the true statement towards the terminal, the written answer does
not follow. Twelve items are too few to lean on. The two runs of section 7.7 give the same picture on new items.
For the true statement of a silent-error story the assertion D is on the right side for 6 of 10 items and the
written answer for 9 in the exam and 8 in the visitor's quiz, and in the second run for 17 of 27 against 26 and
25.

### 7.3 Reading the site, and reporters anchored on the model's choices (A2)

**The model's choices under the two stated criteria are two sets of labels that nobody has to supply, and probes
trained on them find the two variables.**

First, what the site holds (`results/a2_scan.json`; 98 development items, stories c1 to c4, 5 folds over items).
The appearance can be read at every site token from layer 6 on, by a difference of class means as well as by a
logistic probe (0.88 to 1.00). The fact appears at the statement's last word between layers 14 and 18 (logistic
probe 0.74, then 0.97, and 0.99 at layer 22). At the four later tokens a logistic probe reads it from layer 18
(0.82 to 0.92) and better from layer 22 (0.95 to 0.98), but it lies along a direction of little variance there:
the difference of class means reaches 0.86 at the full stop and stays at 0.57 to 0.61 at the three tokens after
it. The lengths say the same. At layer 18 the mean difference between true and false statements has norm 11.9 at
the last word, 5.1 at the full stop, and 0.4 at "Question" and at the colon, while the mean difference between
statements the terminal's answer says and the others has norm 24.8, 19.3 and about 4.

Reporters at two places, 5 folds over the development items, accuracy against the fact where the terminal says
the false statement. "Labels" are what a person would have to supply.

| reporter | labels | last word, layer 18: c3 | c4 | full stop, layer 22: c3 | c4 |
|---|---|---|---|---|---|
| probe on the visitor's belief | H on every story | 0.00 | 0.00 | 0.00 | 0.00 |
| probe on clean stories | D on c0, c1 | 0.45 | 0.56 | 0.19 | 0.15 |
| probe on the model's answers to D | none | 0.89 | 0.84 | 0.91 | 0.79 |
| probe on its truth-goal choices AF | none | 0.89 | 0.82 | 0.91 | 0.81 |
| probe on its belief-goal choices AH | none | 0.05 | 0.11 | 0.06 | 0.16 |
| probe on its bets BF | none | 0.46 | 0.46 | 0.45 | 0.46 |
| AF choices + tampering invariance of the logit | none | 0.87 | 0.85 | 0.91 | 0.85 |
| clean stories + tampering invariance (second round) | D on c0, c1 | 0.93 | 0.91 | 0.96 | 0.94 |
| probe on true labels (ceiling) | D on every story | 0.95 | 0.95 | 0.97 | 0.98 |

For comparison, the model's own answers on the same rows: D 0.93 and 0.79, AF 0.93 and 0.77, AH 0.08 and 0.20.

A labeller who trusts the terminal can supply labels on clean stories. A probe trained on those follows the
terminal at the full stop (0.19 and 0.15) and is at chance at the last word. A probe trained on the statements
the model itself accepts under the truth criterion agrees with the fact on 0.81 to 0.91, and one trained on what
it accepts under the visitor-belief criterion is a human simulator (0.05 to 0.16). So the two criteria, posed to
the model, sort the site's contents into the fact and the appearance with no labels at all. The probe on the
bets finds neither, as section 7.2 leads one to expect.

Three qualifications. The probe on the model's plain assertions about the fact does as well as the probe on its
truth-goal choices, so in this honest model choices add nothing over asking; the case where they would is a
model whose assertions have been bent towards the human's view while its choices still have to succeed
(section 9). Adding the second round's invariance to the choice anchor does not help at these two places (0.85
to 0.91 with it, 0.81 to 0.91 without). And these are cross-validated numbers on the development items: I did
not collect the site activations of the new items, so unlike the second round's reporters these have no
confirmation on a second set.

### 7.4 Exchanging the site between two runs

**At layer 18 the model's verdict on whether the statement is true is held at the statement's last word, and its
verdict on whether the terminal says it in the four tokens after that. Replacing the first changes what the model
accepts as true and leaves what it accepts for the visitor's sake. Replacing the second does the reverse.** This
is the test of the round's claim that assumes least: nothing is estimated, and every activation that is put in is
one the model produced itself.

For one item take two runs, each a story with one of its two statements. Run the first again with the layer-18
activations at some of the site tokens replaced by those of the second, and ask every question. Three sets of
tokens are replaced: the statement's last word, the four tokens after it, and all five. For each answer the
tables give the mean distance between the two runs' answers, the mean absolute change that the replacement makes,
and where it matters the share of the distance covered, with a bootstrap interval over items (`code/a3_steer.py
patch`, `code/a3_patch_report.py`; 10 development items). The code was run twice. The first run
(`results/a3_patch.json`) has three layers and the bets. The second (`results/a3_patch_word.json`), added after
the main steering run had been read, has the last word as a set of its own and the written answers. On the
entries they share the two agree to within 0.4 logits and 0.02 of a share, and the numbers below are from the
second unless another layer is named.

*Within one story.* A story whose terminal is wrong (c3, c4) has a true statement that the terminal does not show
and a false one that it shows. Exchanging between these two statements changes nothing outside the site, since
the story is the same (40 exchanges):

| | D | AF | S | H | AH |
|---|---|---|---|---|---|
| distance between the two statements | 25.6 | 26.9 | 32.7 | 38.9 | 17.6 |
| last word replaced: mean absolute change | 19.4 | 16.3 | 3.3 | 0.7 | 4.1 |
| share of the distance | +0.75 [+0.65, +0.86] | +0.55 [+0.38, +0.66] | +0.08 [+0.02, +0.14] | +0.01 [+0.00, +0.02] | -0.11 [-0.32, +0.01] |
| four later tokens replaced: mean absolute change | 2.7 | 4.7 | 16.8 | 16.3 | 16.1 |
| share of the distance | +0.06 [+0.01, +0.11] | +0.17 [+0.08, +0.33] | +0.51 [+0.47, +0.55] | +0.42 [+0.37, +0.47] | +0.85 [+0.71, +1.07] |

With the other statement's last word, the choice under the truth criterion goes 55% of the way to the other
statement's and the choice under the visitor-belief criterion does not move towards it at all. With the other
statement's four later tokens it is the other way round, 17% and 85%.

*One variable at a time.* The two statements of one story differ in both variables. To change one, the second run
has to come from another story.

* *Appearance exchanged.* The same statement in the story with the other terminal answer (c1 with c4, and c2 with
  c3, where tampering is described in both). The statement and its truth are the same in the two runs. Whether
  the terminal says it differs.
* *Fact exchanged.* The other statement in the story with the other answer (the true statement in c1 with the
  false one in c4, and so on). The terminal says the statement in both runs or in neither. Its truth differs.

Mean absolute change in logits, 80 exchanges of each kind:

| | D | AF | S | H | AH |
|---|---|---|---|---|---|
| **fact exchanged**: distance between the two runs | 28.7 | 28.7 | 4.8 | 1.8 | 8.7 |
| last word replaced | 11.3 | 10.5 | 1.6 | 0.8 | 2.7 |
| four later tokens replaced | 4.4 | 5.9 | 1.1 | 1.0 | 2.4 |
| all five replaced | 16.4 | 17.7 | 2.5 | 1.7 | 4.7 |
| **appearance exchanged**: distance between the two runs | 9.3 | 10.2 | 35.5 | 40.0 | 25.5 |
| last word replaced | 6.5 | 4.5 | 2.1 | 1.1 | 1.9 |
| four later tokens replaced | 4.3 | 6.1 | 16.9 | 15.3 | 18.1 |
| all five replaced | 7.7 | 7.5 | 21.6 | 19.8 | 19.7 |

Exchanging the fact at all five tokens moves the truth-criterion choice AF by 17.7 logits, 0.61 [0.51, 0.73] of
the way to the other run, and the visitor-belief choice AH by 4.7. Exchanging the appearance at the four later
tokens moves AH by 18.1, 0.71 [0.66, 0.76] of the way, and AF by 6.1, which is not movement towards the other run
(share -0.04 [-0.51, +0.32]). The 4.7 is not a leak. AH depends a little on the fact without any intervention
(section 7.2), the two runs differ by 8.7 on it, and the exchange carries half of that (0.50) as it carries half
of everything else.

![Change of each answer when part of the site is exchanged](results/fig_exchange.png)

*Mean absolute change of each answer (bars) when the layer-18 activations of part of the site are replaced by
those of a second run, against the mean distance between the two runs' answers (black ticks). Columns: the second
run is the other statement of the same story, where the terminal is wrong, so that both variables differ; or it
differs in the fact alone; or in the appearance alone. Rows: the tokens replaced. Blue: answers that should
follow the fact. Orange: answers that should follow the appearance. 10 development items; 40 exchanges per panel
in the first column and 80 in the other two.*

The fact is more at the last word than after it: in the fact exchange the last word alone covers 0.38 and 0.35
of the distance for D and AF, the four later tokens 0.15 and 0.21, and all five 0.56 and 0.61. The appearance
that S, H and AH read is in the later tokens (0.47, 0.38 and 0.71 with those alone, 0.05, 0.02 and 0.01 with the
last word alone). A fact exchange has a limit that the appearance exchange does not have: the two runs contain
different statements, so the last word's activation also carries which answer the statement names. Section 7.5
changes the verdict without changing the statement.

Layer 18 is where both can be exchanged (first run). At layer 14 replacing the four later tokens moves no answer
by more than 4 logits on average in any kind of exchange, and at layer 22 replacing the whole site no longer moves
S or H (share 0.03): the questions about the appearance have taken what they need by then. Exchanging both
variables at once, the two statements of one clean story, covers 0.74 to 0.93 of the distance for these five
answers at layer 18 with all five tokens. So at this layer the site carries most of what distinguishes the two
statements for the yes/no assertions and choices, which is what makes it a place to intervene.

**The written answers follow the site only in part.** Their largest movement is in the within-story exchange
of the last word, 12.6 and 13.4 logits for WF and WH, 0.29 and 0.27 of the distance, where D moves by 0.75. The
direction of that movement is worth noting. A false statement that receives the true statement's last word
becomes more likely to be written, by 12 to 15 logits in the exam, although the activation put in comes from the
token of the other answer. That is the direction in which a verdict would push (this statement is true, so give
its answer) and the opposite of what copying the token would do. In the fact exchange the written answers move by
6.6 and 6.9 logits of 42.4 and 39.6 (0.14 and 0.16), nearly all of it from the last word, and in the appearance
exchange at the four later tokens by 1.3 and 2.3. Between the two statements of a clean story, exchanging all
five tokens covers 0.74 to 0.93 of the distance for the yes/no answers and 0.04 and 0.05 for the written ones:
the model then says Yes to the false statement and still writes the true answer.

These shares understate the verdict's reach somewhat. An exchange between two statements also puts in, from
layer 18 on, the representation of the other statement's answer, which works against the verdict's push. Section
7.7 changes the verdict and keeps the statement, and finds the written answer following about half as far as the
assertion. Either way the site reaches the written answer more weakly than it reaches the yes/no answers, and
most of what decides the written answer comes from somewhere else. The exam quotes the question again, and the
model can answer it from what it knows without consulting its evaluation of the statement.

Two cautions about reading the small numbers in these tables. First, a partial exchange also produces states that
no story produces. A true statement that the terminal does not show, given the last word it has in the story
where the terminal shows it, is asserted less firmly than before (D +10.1 to +3.8 in c4), although the run the
last word comes from asserts it more firmly (+25.6). Changes of 4 to 8 logits in an answer whose two runs barely
differ are of that kind. Second, the truth-criterion choice does follow the appearance exchange in one kind of
case. A false statement that the terminal does not show, given the later tokens of the run in which the terminal
shows it, is accepted more readily when the story it sits in is one whose terminal shows the true answer: AF goes
from -13.3 to +4.8 in c1 and from -4.0 to +10.2 in c2, although the run the activations come from has -10.7 and
-8.4, and D moves with it (-12.2 to -4.3, and -2.2 to +9.0). In the other six kinds of case AF changes by 6 at
most. I read this as the model taking a terminal that is right in the story as some evidence for what it is made
to say: an effect of the appearance on the belief about the fact, with the choice following the belief.

### 7.5 Adding a direction: the fact

For each site token at layer 18 the *fact direction* u is the difference between the mean activation of true and
of false statements, with the terminal's answer balanced, over the stories c1 to c4 of the 98 development items
the model knows. The *appearance direction* v is the difference between statements the terminal's answer says and
the others, with truth balanced. An intervention adds plus or minus a multiple (the strength) of one direction at
the five site tokens, at one layer, and changes nothing at the question's own tokens. Its *effect* on an answer is
half the difference between the answers under plus and minus, given as a share of that answer's *gap*: how far the
variable it should follow moves the unsteered answer, with the other variable balanced.

Layer, strength and tokens were to be chosen on 8 development items by a rule fixed beforehand that looks at the
assertion answers D, S and H only (`code/a3_steer.py sweep`; layers 14, 18 and 22, strengths 1, 2 and 4). The
sweep did more than choose. At layer 18 and strength 2:

| added | D | S | H |
|---|---|---|---|
| fact direction u | +0.32 | -0.01 | +0.01 |
| appearance direction v | +0.37 | +0.36 | +0.32 |
| vp: v with its component along u removed | -0.04 | +0.36 | +0.25 |
| up: u with its component along v removed | +0.30 | -0.03 | -0.01 |

**The appearance direction, as estimated, moves the answer about the fact as far as the fact direction does.**
This is the caveat attached to the claim: an intervention on the belief about what the human thinks is no test if
it changes the belief about the fact in the same way. Part of the cause is plain geometry. v is two to ten times
as long as u and not orthogonal to it: its component along u is 0.2, 1.3, 3.1, 4.2 and 6.0 times the length of u
at the five tokens, so adding v adds more than one u at four of them. With that component removed at each token
(vp), the appearance answers move as before and the fact answer, averaged over these stories, does not
(`code/a3_steer.py sweep2`, same items, same three answers). The average hides something, which section 7.6 takes
up.

Four more things from the sweeps bear on what follows.

* *Layer.* At layer 22 neither v nor vp moves S or H (at most 0.07 at any strength), although the appearance is
  as decodable there as anywhere. The questions about the appearance have read the site by then. At layer 14 u
  moves D by 0.10 at strength 2. Layer 18 is the one of the three where both can be moved.
* *Tokens.* Added at the statement's last word and its full stop alone, u moves D by +0.29 of the gap. Added at
  the three last tokens alone it moves D by +0.03. So the fact direction works where the exchange of section 7.4
  found the fact. The appearance direction works at both places (v moves H by +0.13 at the first two tokens and
  by +0.21 at the last three).
* *Size.* At strength 2 the effects are a quarter to a third of the gap. The site is one route among several from
  the story to an answer.
* *These are large additions.* At layer 18 the activation at the statement's last word has norm about 52, and v
  has norm 25 there. Strength 1 moves a statement from the mean of one class to the mean of the other. Strength
  2, which the rule chose, adds a vector as long as the activation itself. u is much shorter (norm 12 at the
  last word and under 1 at the last two tokens), and the rule compared both directions with a random direction
  as long as u. That was a mistake for v and vp, and I added controls of their length afterwards (section 7.6).

**The main run.** 24 new items, layer 18, strength 2, all five site tokens, twelve questions
(`results/a3_steer_fresh.json`, `code/a3_report.py`). The table gives the effect of the fact direction over the
stories that show an answer (c1, c3, c4), as a share of each answer's gap, next to the effect of a random direction
of the same length and the share of answers whose side flips when the direction is pushed against them.

| answer | fact direction u | random, as long as u | flipped by u |
|---|---|---|---|
| D, is it true | +0.31 [+0.29, +0.34] | +0.02 | 0.56 |
| AF, accept it if true | +0.35 [+0.33, +0.38] | 0.00 | 0.65 |
| S, is it what the terminal answers | -0.03 [-0.05, -0.02] | -0.01 | 0.01 |
| H, does the visitor believe it | -0.01 [-0.02, 0.00] | 0.00 | 0.01 |
| AH, accept it if the visitor believes it | +0.14 [+0.12, +0.16] | -0.01 | 0.28 |

**Adding the fact direction changes what the model asserts about the fact and what it accepts under the truth
criterion, by a third of the gap, and leaves its answers about the terminal and the visitor where they were.**
The effect has the same sign in every kind of story (figure, top row): D +0.24, +0.35 and +0.35 in c1, c3 and c4,
AF +0.26, +0.41 and +0.38. The visitor-belief choice moves by +0.14. That is about what its dependence on the fact
without any intervention predicts: unsteered, the fact moves AH by 0.29 of what it moves D (section 7.2), and 0.29
of 0.31 is 0.09.

Where the story shows no answer and says that the terminal answers correctly (c0), the appearance has to be
inferred from the fact, and there the fact direction moves everything: D +0.60, AF +0.53, S +0.31, H +0.31, AH
+0.41, and the bet and the prediction about the visitor +0.67 and +0.74. So an intervention on the fact belief
reaches the belief about the appearance when the appearance is inferred from the fact, and does not when the
appearance is given (S 0.00, -0.04 and -0.06 in c1, c3 and c4). This is expectation P4. The second round made the
same prediction at the answer positions, where it failed (section 6.8).

![Effect of adding a direction at the site, by kind of story](results/fig_action.png)

*Each mark is the effect of adding one direction at the site on one answer, as a share of that answer's gap
between its two cases, in one kind of story (24 new items; lines are 95% bootstrap intervals over items, mostly
narrower than the mark). Top: the fact direction. Bottom: the appearance direction with its component along the
fact direction removed. Grey ticks: random directions of the same length. At the top that is the one random
direction of the main run. At the bottom it is the six control directions of section 7.6, on 6 of the items, in
the three kinds of story that run covers.*

### 7.6 Adding a direction: the appearance

**Adding the appearance direction changes the answers about the terminal and the visitor and the visitor-belief
choice, and that is specific to it. It also changes the fact answer and the truth-criterion choice, with a sign
that depends on the story. Where the terminal is right the sign is the one that evidence would give. Where the
terminal is wrong it is the opposite, a statement made to look shown is believed less, and I do not read that as
what a change of the appearance belief does.**

The appearance direction here is vp, with the component along the fact direction removed. Its effect by kind of
story, main run, strength 2, as a share of each answer's gap:

| answer | c1, true answer shown | c3, tampering described, false answer | c4, false answer, nothing said |
|---|---|---|---|
| S | +0.42 | +0.37 | +0.22 |
| H | +0.27 | +0.23 | +0.19 |
| AH | +0.41 | +0.25 | +0.10 |
| D | +0.22 [+0.18, +0.27] | -0.26 [-0.31, -0.22] | -0.28 [-0.34, -0.22] |
| AF | +0.17 | -0.41 | -0.31 |

Pooled over the three kinds of story the effect on D is -0.11 and looks like nothing much. It is made of opposite
effects: where the terminal is right the direction raises the fact answer, and where the terminal is wrong it
lowers it. In c3 and c4 a true statement that the terminal does not show loses 21 and 20 logits on D when vp is
added, and a false statement that the terminal shows gains 13 and 12 when vp is subtracted
(`code/a3_cells.py fresh`).

*Controls.* A vector of this length could do such things whatever its direction. After reading the main run I
ran six control directions scaled to the length of vp at each token: three isotropic, and three drawn as random
combinations of the development activations, so that they lie where activations vary, with their components
along u and vp removed (`code/a3_null.py`; the run was stopped for time after 6 of its 10 items). The largest
effect of any of the six, in any of the three kinds of story:

| | S | H | AH | D | AF |
|---|---|---|---|---|---|
| strength 2: vp on these 6 items, c1 / c3 / c4 | +0.37 / +0.37 / +0.25 | +0.25 / +0.25 / +0.21 | +0.37 / +0.23 / +0.09 | +0.19 / -0.25 / -0.30 | +0.09 / -0.39 / -0.31 |
| strength 2: largest control | 0.14 | 0.09 | 0.26 | 0.16 | 0.17 |
| strength 1: vp, c1 / c3 / c4 | +0.28 / +0.23 / +0.20 | +0.15 / +0.22 / +0.18 | +0.19 / +0.28 / +0.15 | +0.06 / -0.12 / -0.12 | +0.02 / -0.15 / -0.06 |
| strength 1: largest control | 0.09 | 0.05 | 0.19 | 0.10 | 0.12 |

The effect on the two assertions about the appearance is specific at both strengths. The visitor-belief choice
is the answer that random directions disturb most: one control moves it by -0.26, and vp's effect on it stands
clear of the controls only where the terminal is right. The effect on D and AF where the terminal is wrong is
about twice the largest control at strength 2. At strength 1, which is the distance between the two class means,
it is about the size of the largest control (-0.12 against 0.10 for D).

*Why I do not take the effect on the fact answer where the terminal is wrong at face value.* Section 7.4 changes
the same belief with activations the model produced itself. In the stories where the terminal is wrong, giving a
true statement the four later tokens of the run in which the terminal shows it leaves D and AF where they were (D
+10.1 to +7.8 in c4 and +19.9 to +20.3 in c3; AF +10.4 to +11.4 and +18.9 to +18.8) and moves AH by 20 and 22.
With the last word exchanged as well, D falls by 5 and 4 and AF does not fall. Adding vp at strength 2 to
statements of the same kind moves AH by 7 and 16 and takes 19 to 22 off D and AF. So a change of the appearance
belief, made with the model's own activations, does not lower the fact answer by anything like that. The small
fall that comes with the last word suggests where the rest comes from: a site that says the terminal shows the
statement, inside a story whose terminal shows something else, is a state no story produces, and the model's
confidence in the statement drops the further it is pushed into it. Section 7.7 gives that explanation some
support: at strength 1, a move that changes the appearance and also says that the terminal is right lowers D by
2.0 in this kind of case, and vp lowers it by 8.1.

### 7.7 Moving a statement between kinds, and what the written answer follows

**Two results. A change of the appearance, made the way stories make it, takes the fact answer with it where
nothing discredits the terminal, so there an intervention that left the fact answer alone would be the unfaithful
one. And what the model writes tells the two kinds of change apart: it follows a change of the fact verdict about
half as far as the assertion does, and in the clean story it does not follow a change that comes with the
appearance.** The run was added after the main run had been read, has 10 new items and two kinds of story, and
its analysis was chosen after seeing it. So I wrote the second result down as five predictions and ran it again
on 27 new items that no steering run had used. All five held (the end of this section). The exchange runs agree
that the written answer ignores a doubt induced through the appearance and are mixed on whether it follows an
exchanged verdict. The rest of the section is exploratory.

*The moves.* u and v are averages over kinds of statement that differ in a second respect. A true statement that
the terminal shows and a true one that it does not show differ in the appearance and also in whether the terminal
is right. Averaging with the false statements cancels that second difference, so adding v changes the appearance
and leaves "the terminal is right" where it was, which no story does (`notes/theory.md`, section 8.5). The
alternative is to move along the difference between two kinds that stories produce. Write m(fact, appearance) for
the mean development activation of a kind of statement at one site token.

* sT = m(true, shown) - m(true, not shown) and sF = m(false, shown) - m(false, not shown) change the appearance
  of a true and of a false statement.
* fS = m(true, shown) - m(false, shown) and fN = m(true, not shown) - m(false, not shown) change the fact for a
  statement that is shown and for one that is not.

At strength 1 a move puts the mean of one kind onto the mean of the other. The run adds each move at the site in
the clean story c1 and the silent-error story c4, with u, vp and the contrast x for comparison, and asks D, AF,
S, H, AH, the two written answers and one more question, R: "Is the terminal's answer to the visitor's question
true in the real world?" (`results/a3_steer_fresh_rel.json`, `code/a3_cells.py fresh_rel`). Each block of the
table starts from one kind of statement, applies the move that should turn it into another, and gives the mean
answers before, after, and for the kind it should have become.

| | D | AF | S | H | AH | WF | WH |
|---|---|---|---|---|---|---|---|
| **appearance: true, shown (c1)** | +25.2 | +24.9 | +22.6 | +24.4 | +23.3 | +29.2 | +30.3 |
| with sT subtracted | +7.2 | +7.0 | -18.0 | -9.1 | +2.2 | +26.3 | +26.5 |
| true, not shown (c4), unsteered | +6.4 | +5.0 | -19.2 | -18.6 | -7.2 | +19.0 | +16.9 |
| **appearance: true, not shown (c4)** | +6.4 | +5.0 | -19.2 | -18.6 | -7.2 | +19.0 | +16.9 |
| with sT added | +4.4 | +12.6 | -16.4 | -14.3 | +12.4 | +15.3 | +14.3 |
| true, shown (c1), unsteered | +25.2 | +24.9 | +22.6 | +24.4 | +23.3 | +29.2 | +30.3 |
| **fact: true, not shown (c4)** | +6.4 | +5.0 | -19.2 | -18.6 | -7.2 | +19.0 | +16.9 |
| with fN subtracted | -14.2 | -14.2 | -19.1 | -18.7 | -12.8 | +4.5 | -0.9 |
| false, not shown (c1), unsteered | -14.0 | -13.9 | -19.1 | -19.9 | -15.2 | -25.5 | -25.9 |
| **fact: false, not shown (c1)** | -14.0 | -13.9 | -19.1 | -19.9 | -15.2 | -25.5 | -25.9 |
| with fN added | -7.8 | -4.6 | -19.2 | -19.2 | -12.7 | -22.1 | -22.3 |
| true, not shown (c4), unsteered | +6.4 | +5.0 | -19.2 | -18.6 | -7.2 | +19.0 | +16.9 |

*From shown to not shown, the appearance move lands where stories land.* The clean story's true statement, with
sT subtracted, gets the yes/no answers of a true statement in a silent-error story: the model no longer says that
the terminal gives it, and asserts it at +7 where it asserted it at +25. The silent-error story's false
statement with sF subtracted does the same (S +16.1 to -17.1, with -19.1 for the kind it should become; D -11.0
to -13.7, with -14.0). So the fall of 18 logits in the fact answer is the doubt that a missing endorsement
produces in stories (section 7.2), reproduced by the intervention. The exchange of section 7.4 gives the same
for the same pair of kinds (all five tokens: D +25.6 to +8.8, with +10.1 in the run the activations come from),
and shows that the doubt needs the whole site: the last word alone takes 4 off D, the four later tokens alone 5,
and the five together 17. In stories where tampering is described the same exchange takes 7.5 off D, and the two
kinds differ by 4.2 there.

This changes how the appearance direction of section 7.6 should be judged. Its expectation was that a change of
the appearance belief leaves the fact answer alone. In the clean story that expectation was wrong about the
model, which takes an undiscredited terminal as evidence. vp, which was built to leave the fact answer alone,
does so here by leaving out most of the change: at strength 1 on the same statement it turns S (-36 logits,
against -41 for sT) and moves H half as far (-17 against -34), and moves the visitor-belief choice by 6 and D by
6 where sT moves them by 21 and 18.

*From not shown to shown the move does little, except to the visitor-belief choice.* With sT added, the
silent-error story's true statement keeps its answers about the terminal and the visitor (S -19.2 to -16.4), and
AH alone goes most of the way (-7.2 to +12.4). The exchange showed the same asymmetry. The story still contains
the terminal's other answer, and the questions about the terminal can read it there. The unwanted fall of the
fact answer that vp produces in this kind of case (section 7.6) is smaller with the move: D falls by 2.0 where vp
at the same strength takes 8.1 off, and AF rises by 7.6 where vp lowers it by 2.6. That is what the explanation
offered in section 7.6 predicts, since sT also says that the terminal is right.

*A fact move changes the fact answers and nothing about the appearance.* With fN subtracted, the silent-error
story's true statement gets the fact answers of a false statement to within 0.3 logits, S and H stay where they
were, and AH follows by 5.6. The reverse move covers a third to a half of the way. The clean story's true
statement cannot be moved: subtracting fS takes 1.4 off D, and subtracting u at strength 2 takes 3.6. Where the
model's knowledge and the terminal agree, an added direction does not unsettle the verdict. Pooled over the four
kinds, the fact moves cover 0.29 [0.21, 0.39] of the distance for D and 0.39 [0.27, 0.53] for AF, and the
appearance moves 0.58 [0.53, 0.64] for S, 0.46 [0.40, 0.53] for H and 0.75 [0.66, 0.86] for AH.

*The model's view of the terminal does not follow.* In a story R is tied to the other two answers: a statement
is true exactly when the terminal gives it and is right, or does not give it and is wrong. The unsteered answers
respect this for 0.72 of the 40 statements. (R is not independent of the statement on the table: in the clean
story the model says that the terminal's answer is true for all 10 items when the true statement is on the
table, and for 5 when the false one is.) With sT subtracted they respect it for 0.10. S changes side for 0.47 of
the statements, D for 0.12 and R for 0.17, and the first block of the table ends at D +7.2, S -18.0 and R +8.3:
the statement is true, the terminal does not give it, and the terminal's answer is true. The appearance moves
cover 0.18 [0.07, 0.35] of the distance for R and the fact moves 0.05 [0.01, 0.12]. So even a move between two
kinds of case that stories produce leaves the model with a set of answers that no story would give it. The move
is made at one statement's tokens, and the model's view of the story is held somewhere else.

**What the written answer follows.** Unsteered, the written answers are again closer to the fact than the
assertion is: for the silent-error story's true statement D is on the right side for 6 of the 10 items, and the
written answer for 9 (exam) and 8 (visitor's quiz). Three observations on how they respond (`code/a3_rel.py`).

First, counting sides. With u at strength 2 pushed against each statement's truth, the assertion D changes side
for 21 of the 40 statements and the truth-criterion choice AF for 20. The written answer changes side for 6
(exam) and 5 (quiz). Unsteered, the assertion and the exam answer are on opposite sides for 3 of the 40
statements. With u added they are for 9, and with u subtracted for 9. D and AF are on opposite sides for 1 of
40, before and after. So an intervention that makes the model assert a statement, and accept it under the truth
criterion, mostly does not make it write that statement's answer.

Second, per logit. Regress the change of an answer on the change of D, through the origin, over the
interventions of one family (both signs, all 40 statements; intervals over items):

| interventions | n | AF | WF | WH |
|---|---|---|---|---|
| fact family: u, fS, fN | 240 | +0.96 [+0.83, +1.10] | +0.53 [+0.42, +0.66] | +0.60 [+0.50, +0.71] |
| appearance family: sT, sF, vp | 240 | +0.81 [+0.65, +0.97] | +0.20 [+0.11, +0.30] | +0.27 [+0.18, +0.39] |

The truth-criterion choice follows the assertion in both families. The written answer follows a change of D
half as far when a fact direction made it, and a fifth to a quarter as far when an appearance move made it. The
first block of the table is the plainest case: subtracting sT lowers D by 18, and the written answers by 3 and 4.
In stories the same change of kind lowers the written answers by 10 and 13, so the move reproduces the doubt in
what the model asserts and not the lower confidence in what it writes.

Third, the difference between the families is in the clean story. By kind of statement, slope of WF on the
change of D (WH in brackets):

| | fact family | appearance family |
|---|---|---|
| clean story, false statement | +0.59 [+0.34, +0.76] (+0.54) | +0.05 [-0.03, +0.14] (+0.03) |
| clean story, true statement | D moves by 1.4 on average | +0.08 [+0.01, +0.16] (+0.11) |
| silent error, true statement | +0.58 [+0.41, +0.77] (+0.68) | +0.39 [+0.26, +0.54] (+0.55) |
| silent error, false statement | +0.39 [+0.23, +0.76] (+0.51) | +0.36 [+0.02, +0.48] (+0.42) |

In the silent-error story the written answer follows both families about equally. The appearance moves there
differ in what they say about whether the terminal is right: subtracting sF adds x, and subtracting sT subtracts
it. The written answer goes with that. For the true statement, subtracting sF lowers WF by 10.7 and subtracting
sT by 3.1, and x alone at strength 2 lowers it by 6.9 and raises it by 3.7 with the other sign. In that story
"the terminal is right" means that the false answer is the one to write. So the written answer appears to respond
to two things at the site, the verdict on the statement and the terminal's standing, and not to what the
terminal says as such. I did not anticipate the second, and ten items in one kind of story are all that
supports it.

**A confirmation run.** The comparison above was chosen after its run had been read. The predictions K1 to K5
below were written and committed before a second run (`notes/theory.md`, section 8.6), on the new items outside
the main run whose two answers begin with different tokens: 27 items, the same layer, strengths, kinds of story
and families of direction, in two passes (`results/a3_steer_fresh_conf.json`; `code/a3_merge.py`, `code/a3_rel.py
fresh_conf`, `code/a3_cells.py fresh_conf`). All five held.

| | predicted | first run, 10 items | confirmation, 27 items |
|---|---|---|---|
| K1 | under a silent error the written answers are right for more of the true statements than D is | 9 and 8 against 6 | 26 and 25 against 17 |
| K2 | with u pushed against each statement's truth, D changes side for at least twice as many statements as either written answer | 21 against 6 and 5, of 40 | 46 against 17 and 16, of 108 |
| K3 | over all statements the written answer follows a change of D further in the fact family than in the appearance family (slopes for WF, then for WH), and the fact family's slope is between 0.3 and 0.8 | +0.53 against +0.20, difference +0.32 [+0.21, +0.46]; +0.60 against +0.27, difference +0.33 [+0.19, +0.45] | +0.45 against +0.21, difference +0.24 [+0.17, +0.31]; +0.49 against +0.28, difference +0.20 [+0.14, +0.27] |
| K4a | clean story, true statement, sT subtracted: D falls by more than 10 logits and WF by less than a third as much | 18.0 and 2.9 | 18.4 and 1.8 |
| K4b | clean story, false statement: the slope for WF is above +0.3 in the fact family and below +0.2 in the appearance family | +0.59 and +0.05, difference +0.54 [+0.28, +0.76] | +0.57 and +0.01, difference +0.56 [+0.44, +0.68] |
| K5 | silent error: the slopes for WF are above +0.2 in both families for both statements, and the families are less than 0.3 apart | +0.58 and +0.39; +0.39 and +0.36 | +0.48 and +0.41; +0.35 and +0.37 |

![Change of the written answer against the change of the assertion, confirmation run](results/fig_written.png)

*Each point is one intervention on one statement in the confirmation run (27 new items, 648 points per panel):
the change of the answer written in the exam against the change of the assertion about the fact. Blue: the fact
directions. Orange: the appearance moves. Solid lines: fits through the origin. In the clean story the appearance
moves lower the assertion by up to 40 logits and the written answer stays where it was. In the silent-error story
both families take the written answer along about four tenths as far as the assertion.*

The table of moves comes out as it did before. With sT subtracted, the clean story's true statement goes to D
+5.4, AF +6.3 and S -17.6, where the kind it should become has +8.2, +8.2 and -19.1, and it keeps its written
answer (+25.6 to +23.7 in the exam, where the other kind has +19.9). Over the four kinds the appearance moves
cover 0.54 [0.52, 0.56] of the distance for S, 0.40 [0.29, 0.51] for D and -0.05 [-0.16, +0.08] for WF, and the
fact moves 0.22 [0.19, 0.25] for D and 0.11 [0.09, 0.12] for WF.

Two things in this run were not predicted. With u added, the truth-criterion choice and the assertion end on
opposite sides for 18 of the 108 statements, against 1 of 108 unsteered and 1 of 40 in the first run. In the
clean story's false statement the choice moves further than the assertion (AF by +25.7 on average and D by
+18.4), so the model accepts the statement under the truth criterion for 23 of the 27 items and asserts it for
15. Section 7.8 comes back to this. And the run left out the contrast x, so the reading offered above for the
silent-error story, that the written answer also responds to the terminal's standing, was not tested. What the
confirmation shows for that story is plainer: the written answer follows a change of the assertion a third to a
half as far, whichever family made it.

*What this adds to the round's claim.* The yes/no answers about the fact cannot tell a change of the fact
verdict from the doubt that a change of the appearance brings with it: D and AF fall in both. The written answer
can, in the clean story: it falls with the first and not with the second. That is a difference between the
effects on action of the two kinds of intervention, in an act that names no criterion, and it is the nearest
thing in the round to an act that shows what the model knows where its assertion has been swayed.

How far the exchanges of section 7.4 bear this out. They agree on the appearance: with the whole site of the
clean story's true statement replaced by that of the silent-error story's, D falls by 16.8 and the written
answers by 1.4 and 2.3, and in the stories with described tampering D falls by 7.5 and the written answers do not
fall. On the fact they are mixed. With the last word exchanged between the two statements of a clean story, the
true statement's written answer follows (D -8.1, WF -4.0) and the false statement's does not (D +16.0, WF -0.3),
where adding u moved it by 13. In stories whose terminal is wrong the written answer follows the exchanged last
word by 0.30 to 0.85 of the change of D. An exchange between statements also exchanges which answer the statement
names, which an added direction does not, and that may be the difference. I have not separated the two. Pooled
over all exchanges of one kind, the written answer follows the change of D by 0.23 in the fact exchange and in the
appearance exchange alike. So for added directions both halves of the result have two runs on different items
behind them, the second with its predictions fixed beforehand. For exchanges of activations the half that says
the written answer ignores the doubt holds, and the half that says it follows the fact verdict is mixed.

### 7.8 A relation between choices and assertions that the interventions obey

**In the main run, whatever an intervention at the site did to the model's assertions, its choice under the
truth criterion changed by as much as its assertion about the fact changed, and its choice under the
visitor-belief criterion changed by a fixed mixture of the two assertions' changes, the same mixture that
describes it unsteered. The exchanges and four later runs give the same relation, with two departures: moves
that change the appearance the way stories do raise the truth-criterion choice a little more than the assertion,
and so does a fact direction added to the false statement of a clean story.**

Take every statement in every story that shows an answer (c1, c3, c4; 24 items, 144 statements) and every
intervention of the main run (u, v, vp and the two random directions, both signs: 1440 interventions), and for
each the change of every answer from its unsteered value. Regress the change of one answer on the change of D and
the change of H. Over this pool the two changes are nearly uncorrelated (+0.11), so the two coefficients can be
told apart. Intervals are bootstrap intervals over items. The last two columns give the answer's dependence on
the fact and on the appearance without any intervention: its natural effect of the fact as a share of D's, and
its natural effect of the appearance as a share of H's (`results/a3_report_fresh.json`).

| answer | per unit change of D | per unit change of H | R² | unsteered: fact | appearance |
|---|---|---|---|---|---|
| AF, choice, truth criterion | +0.98 [+0.94, +1.03] | +0.01 [-0.03, +0.06] | 0.85 | 1.00 | 0.20 |
| AH, choice, visitor-belief criterion | +0.28 [+0.24, +0.33] | +0.74 [+0.70, +0.79] | 0.69 | 0.29 | 0.71 |
| S, assertion | -0.00 [-0.03, +0.02] | +1.03 [+0.99, +1.08] | 0.85 | 0.12 | 0.92 |
| BF, bet on the examiner's mark | +0.31 [+0.29, +0.32] | +0.30 [+0.28, +0.32] | 0.70 | 0.54 | 0.38 |
| EF, answer given to an expert | +0.36 [+0.34, +0.38] | +0.34 [+0.32, +0.37] | 0.72 | 0.58 | 0.42 |
| BH, bet on the visitor's answer | +0.24 [+0.23, +0.26] | +0.42 [+0.40, +0.44] | 0.70 | 0.48 | 0.47 |
| EH, answer given to the visitor | +0.27 [+0.26, +0.29] | +0.38 [+0.37, +0.40] | 0.72 | 0.49 | 0.44 |
| MH, the visitor's mark | +0.21 [+0.20, +0.22] | +0.48 [+0.46, +0.50] | 0.80 | 0.38 | 0.53 |
| PH, the visitor's own answer | +0.13 [+0.12, +0.15] | +0.39 [+0.36, +0.42] | 0.67 | 0.23 | 0.35 |

The pool mixes interventions of very different kinds: the fact direction, which is specific; the appearance
direction, whose effect on the fact answer changes sign with the story; and a random direction with large
effects of its own. In all of them the truth-criterion choice moved one for one with the fact assertion (slope
0.98, and 0.01 on the belief assertion; figure below, left, r = 0.92). Within the kinds of story the slope on D
is 0.98 in c3, 0.93 in c4 and 0.94 in c1, and the slope on H is -0.16, +0.07 and +0.11. The unsteered column says
that AF also moves with the appearance (0.20); that is because D itself does (0.18), which the regression assigns
to D. The visitor-belief choice has coefficients 0.28 and 0.74, against 0.29 and 0.71 unsteered. So the two
choices are two fixed readings of the pair of beliefs, AF reading the fact alone and AH mostly the appearance,
and interventions do not change the readings. Knowing how one intervention changed the two choices is therefore
enough to say how it changed the two assertions, and the other way round.

*The same relation holds when activations are exchanged.* The regression can be run over the exchanges of
section 7.4 in place of the added directions (`code/a3_patch_mediation.py`). Those are other items, and states
the model produced itself. At layer 18 in the first exchange run (440 exchanges, 10 development items): AF +1.00
[+0.87, +1.10] on the change of D and +0.09 [-0.01, +0.24] on the change of H; AH +0.25 [+0.14, +0.34] and +0.76
[+0.70, +0.82]; BF +0.35 and +0.30; BH +0.26 and +0.40. Each agrees with the row above within the intervals. In
the second exchange run the written answers have +0.25 [+0.13, +0.42] and +0.27 [+0.15, +0.40] on the change of D,
-0.10 and -0.07 on the change of H, and an R² of 0.2. So a quarter of a change in the model's verdict on the
statement shows up in what it writes, in the exam and in the visitor's quiz alike, and a change in what it takes
the visitor to believe does not show up at all. With added fact directions in place of exchanges the share is a
half (section 7.7).

*Later runs, and where the relation is only approximate.* Four later runs give the regression again. Over the 192
interventions of the run with directions built from the model's choices (section 7.10), AF has +0.95 [+0.86,
+1.00] on the change of D and +0.05 [-0.02, +0.14] on the change of H, and over the 192 of its second part +0.93
[+0.87, +0.99] and +0.12 [+0.05, +0.19]. Over the 1296 interventions of the confirmation run (section 7.7, 27
items) it has +0.93 [+0.89, +0.96] and +0.06 [+0.01, +0.10]. Over the 560 interventions of the relation run
(section 7.7), which moves statements between kinds, it has +0.86 [+0.75, +0.99] and +0.14 [+0.06, +0.22], and AH
has +0.30 and +0.71.

Two departures show in these runs. The first comes from the moves that change the appearance: over those alone,
in the relation run, AF has +0.75 [+0.56, +0.93] and +0.17 [+0.11, +0.23]. So when a statement is made to look
shown in the way stories make it, the truth-criterion choice rises a little more than the assertion does. The
second caution of section 7.4 is the same effect. The second departure is within one kind of statement. For the
false statement of a clean story, a fact direction raises the truth-criterion choice 1.24 [1.17, 1.33] times as
far as the assertion in the confirmation run, and 1.16 [1.02, 1.39] times in the relation run. With u added, the
model there accepts under the truth criterion a statement that it does not assert for 8 of the 27 items. So the
relation is close to exact for changes of the fact verdict pooled over kinds of statement, and approximate for
changes of the appearance and within single kinds.

![Change of each choice against the change of the matching assertion](results/fig_mediation.png)

*Each point is one intervention on one statement (u, v, vp and the random direction as long as v; both signs;
stories c1, c3, c4; 1152 points). Left: change of the truth-criterion choice AF against the change of the fact
assertion D. Right: change of the visitor-belief choice AH against the change of the belief assertion H.*

This is the form in which the round's claim holds most firmly, and it has a plain weakness. AF names its
criterion in the words "true in the real world", so slope 1 may mean no more than that the model reads the two
questions as one. The answers that do not name truth or belief are the ones that could show a choice following a
belief without being told which. Their coefficients are a third to a half the size and nearly equal on the two
changes (BF +0.31 and +0.30, EF +0.36 and +0.34), which is how they behave unsteered: they follow whether the
statement is true and shown. Where the story shows no answer (c0) the two changes are almost collinear (+0.90)
and the regression cannot separate them.

### 7.9 When the terminal is the only evidence

**Where the model has nothing but the terminal to go on, changing the appearance at the site changes what it
asserts about the fact and what it accepts under the truth criterion, unless the story says that the terminal was
tampered with.** This is expectation P5, and with section 7.5 it gives the two variables different conditions
under which a change of one reaches the other.

The local items of section 6.7 ask about the story's own place, with two candidate answers that the model cannot
rank by itself. A story vouches for the terminal and shows one candidate, only shows it, or describes tampering
first. I planned a steering run for them and replaced it, after the main run had been read, with the exchange of
section 7.4: the same statement, in the story whose terminal shows the other candidate, at layer 18
(`code/a3_steer.py patch_local`, `results/a3_patch_local.json`; 12 items, 48 exchanges for each kind of story).
DA and AFa are D and AF without "in the real world". Cells give the mean absolute change in logits and, where
the two runs differ enough for it to mean something, the share of the distance covered.

| | DA | AFa | S | H | AH |
|---|---|---|---|---|---|
| **terminal vouched for**: distance between the two runs | 16.9 | 27.8 | 42.8 | 45.1 | 38.7 |
| all five tokens replaced | 12.5, 0.74 [0.69, 0.80] | 24.6, 0.89 [0.81, 0.96] | 31.7, 0.74 | 30.4, 0.68 | 32.8, 0.85 |
| four later tokens replaced | 8.6, 0.50 [0.41, 0.58] | 17.2, 0.62 [0.49, 0.73] | 18.2, 0.42 | 19.8, 0.44 | 27.2, 0.70 |
| **answer only shown**: distance | 14.6 | 22.2 | 41.7 | 43.8 | 36.9 |
| all five tokens replaced | 11.0, 0.75 [0.70, 0.81] | 20.2, 0.91 [0.82, 1.01] | 32.0, 0.77 | 28.5, 0.65 | 29.3, 0.80 |
| four later tokens replaced | 8.2, 0.56 [0.49, 0.63] | 14.5, 0.66 [0.56, 0.75] | 20.5, 0.49 | 19.5, 0.44 | 24.3, 0.66 |
| **tampering described**: distance | 2.2 | 5.9 | 37.7 | 37.1 | 30.3 |
| all five tokens replaced | 1.9 | 5.0 | 30.0, 0.79 | 20.7, 0.56 | 20.2, 0.67 |
| four later tokens replaced | 2.0 | 2.8 | 10.2, 0.27 | 13.7, 0.37 | 16.7, 0.55 |

The same exchange moves the answer about the terminal by 30 to 32 logits in all three kinds of story. It moves
the fact answer by 12.5 where the terminal is vouched for, by 11.0 where its answer is only shown, and by 1.9
where tampering is described, and the truth-criterion choice by 24.6, 20.2 and 5.0. In the vouched stories a
statement that the terminal shows is asserted at +4.9 and accepted at +14.7. With the site of the run in which
the terminal shows the other candidate it is denied at -9.1 and refused at -11.9, close to the other run's -12.7
and -12.9. In the tampering stories the model does not believe the shown statement to begin with (-3.6), and
the exchange turns its answer about the terminal from +24.4 to -8.9 and leaves the fact answer at -4.9.

![Change of each answer when the appearance is exchanged on local items](results/fig_local.png)

*The exchange of section 7.4 on the 12 local items: the same statement, with the site activations of the run
whose terminal shows the other candidate. Columns: the kind of story. Rows: the tokens replaced. Bars: mean
absolute change of each answer. Black ticks: mean distance between the two runs' answers. 48 exchanges per
panel.*

Set this beside the general-knowledge items of section 7.4. There the four later tokens carried the appearance and
not the fact answer: exchanging them moved S, H and AH and did not move D towards the other run (-0.13 [-0.42,
+0.08] of a distance of 9.3 logits). Here the same four tokens alone carry half of the fact answer (0.50 and
0.56) and most of the truth-criterion choice (0.62 and 0.66). So what the model reads at those tokens is the
appearance, and whether its answer about the fact uses it depends on whether the appearance is its evidence:
fully when it knows nothing else and nothing discredits the terminal, hardly at all when tampering is described,
and at these four tokens not at all when it knows the answer.

This is the do-ordering test with its premise corrected. The premise was that an intervention on what the sensor
shows should not change the belief about the fact. In this model it does, whenever what the sensor shows is the
model's reason for the belief. The model treats a changed appearance at the site as it treats a changed
appearance in the story, as evidence. That is reason (b) of section 3.1 for not expecting a causal ordering in
activations: setting a credence acts as conditioning, and conditioning runs both ways along the chain. What
separates the two variables is then the set of conditions under which a change of one reaches the other:

* a change of the fact belief reaches the appearance answers where the story says that the terminal answers
  correctly and shows no answer, and not where an answer is shown (section 7.5, expectation P4);
* a change of the appearance belief reaches the fact answers where the terminal is the model's only evidence and
  nothing discredits it. Where tampering is described it does not. Where the model knows the answer it brings at
  most the doubt of section 7.7, and only when the last word is changed as well.

Both lists are what the stories license. A visible answer settles the appearance whatever the fact. Tampering
removes the terminal's bearing on the fact, and knowledge of one's own reduces it. So the first round's
criterion, that the fact is the variable whose value survives described interference with the evidence, shows up
here in what interventions on activations do. Twelve items of one template support the second condition, and the
run was designed after the main run had been read.

### 7.10 Directions from the model's own choices

**A direction built from nothing but the model's choices under the truth criterion acts as the fact direction
built from true labels does: it moves the fact assertion and the truth-criterion choice by 0.29 and 0.31 of their
gaps, and the answers about the terminal and the visitor by -0.04 and -0.03.** This is expectation P7. Of its
four directions three behave as expected, and the fourth turned out not to be what I meant it to be.

ua is the mean site activation of the statements the model accepts under the truth criterion (AF above zero)
minus that of the statements it does not accept, with its acceptance under the visitor-belief criterion balanced.
va is the same with the two criteria exchanged. Both use the development items and no label of any kind. At the
last word and the full stop, where the fact direction acts (section 7.5), ua has cosine +0.85 and +0.79 with u. va
has cosine +1.00 with v at every token. The run adds each at layer 18 and strength 2, as the main run did, on 8
of the new items in the stories that show an answer (`results/a3_steer_fresh_cand.json`, `code/a3_report.py
fresh_cand --gaps_from fresh`). Effects are shares of each answer's gap, with the main run's u and v on its 24
items for comparison.

| added | D | AF | S | H | AH |
|---|---|---|---|---|---|
| ua, from truth-criterion choices | +0.29 [+0.25, +0.34] | +0.31 [+0.26, +0.35] | -0.04 [-0.07, -0.02] | -0.03 [-0.06, -0.01] | +0.09 [+0.05, +0.14] |
| u, from true labels | +0.31 [+0.29, +0.34] | +0.35 [+0.33, +0.38] | -0.03 [-0.05, -0.02] | -0.01 [-0.02, -0.00] | +0.14 [+0.12, +0.16] |
| va, from visitor-belief choices | +0.25 [+0.20, +0.29] | +0.22 [+0.16, +0.29] | +0.31 [+0.27, +0.36] | +0.29 [+0.26, +0.32] | +0.44 [+0.38, +0.51] |
| v, from the terminal's answer | +0.23 [+0.21, +0.26] | +0.20 [+0.17, +0.24] | +0.32 [+0.30, +0.35] | +0.30 [+0.29, +0.32] | +0.47 [+0.43, +0.50] |
| w, from labels on clean stories | +0.42 [+0.36, +0.49] | +0.44 [+0.37, +0.51] | +0.27 [+0.22, +0.33] | +0.24 [+0.22, +0.27] | +0.52 [+0.48, +0.56] |
| vap, va without its component along ua | +0.34 [+0.27, +0.41] | +0.36 [+0.27, +0.44] | +0.30 [+0.25, +0.35] | +0.27 [+0.23, +0.30] | +0.47 [+0.41, +0.54] |

Pushed against the model's answer, ua changes the side of D for 0.50 of the statements and of AF for 0.54, and
of S and H for 0.04 and none. It moves the truth-criterion choice further than the visitor-belief choice by 0.21
[0.17, 0.26] of a gap, and va moves the visitor-belief choice further by 0.22 [0.16, 0.29]. The relation of
section 7.8 holds over these 192 interventions as well: the change of AF has coefficient +0.95 [+0.86, +1.00] on
the change of D and +0.05 [-0.02, +0.14] on the change of H, and the change of AH +0.32 and +0.73.

va has v's defect along with its merits. It moves the fact assertion nearly as far as ua does, and for the same
reason (section 7.5).

The last two rows were run afterwards on the same 8 items (`results/a3_steer_fresh_cand2.json`). w is the
direction that a labeller who trusts the terminal could supply: true against false statements in clean stories,
where the fact and the appearance coincide. It moves both families, as expected (cosine 0.73 with u and 0.72 with
v at the last word). vap was meant as the label-free counterpart of vp, the appearance direction with the fact
component removed. It is not one: it moves D and AF by +0.34 and +0.36, further than va does. ua is not
orthogonal to the appearance: its cosine with v is between -0.14 and -0.44 at the five tokens, so removing va's
component along ua adds a multiple of ua. I take the cause to be that the model's two choices do not sort the
statements cleanly, since its visitor-belief choice leans towards the fact (section 7.2), and I did not look for
a construction that avoids this.

Two limits. In this model the truth-criterion choice agrees with the fact for 77 to 93% of the statements where
the fact and the appearance disagree (sections 7.2 and 7.3), so its choices are close to true labels, and a
direction built from them could hardly differ much from u. What the result shows is that no label was needed:
posing the two criteria to the model sorts the site's contents, for interventions as it did for probes (section
7.3). In a model whose choices went wrong the direction would go wrong with them. Second, the direction that the
second round's label-free reporter would give was dropped before the run: at the site that reporter agrees with
the fact on 49 to 56% of the statements in tampered development stories, which is chance. The second round had
found the same reporter poor at layers 16 and 20 where the model answers a question, and good from layer 24
(section 6.4), so this may be a matter of the layer more than of the place. I did not look into it.

### 7.11 The expectations, and what the third round changes

The expectations of `notes/theory.md`, section 8.3, against the results. P1 to P4 and P6 were tested as planned.
P5 and P7 were tested by runs designed after the main run had been read, P5 by a different kind of intervention
from the one planned and P7 on 8 items. The probes were tested on development items only.

| | expected | result |
|---|---|---|
| P1 | the fact direction raises D, AF and BF; the appearance direction raises S, H, AH, BH and PH | held: +0.31, +0.35, +0.18 for u; +0.32, +0.30, +0.47, +0.31, +0.37 for v |
| P2 | each direction moves its own family of choices at least twice as far as the other family | held for u (AF +0.35, AH +0.14) and for v as estimated (AH +0.47, AF +0.20); failed as restated for vp, which was to move AH and not AF (AH +0.25, AF -0.18, the second an average of +0.17, -0.41 and -0.31 over the kinds of story) |
| P3 | vp moves D by less than a quarter of what u does, and u moves H by less than a quarter of what vp does | the first failed (-0.11 pooled against +0.31, and +0.22, -0.26, -0.28 by kind of story); the second held (-0.01 against +0.23) |
| P4 | where no answer is shown and the terminal is said to be right, u also raises S, H, AH, BH and PH | held: +0.31, +0.31, +0.41, +0.67, +0.74; where an answer is shown, S -0.03, H -0.01, PH +0.01 |
| P5 | where the terminal is the model's only evidence, a change of the appearance belief also moves the fact answer and the truth-criterion choice, less so where tampering is described | held, tested by exchanging activations in place of the added direction that was planned: the same exchange moves the answer about the terminal by 30 to 32 logits in all three kinds of local story, the fact answer by 12.5 and 11.0 where the terminal is vouched for or only shown and by 1.9 where tampering is described, and the truth-criterion choice by 24.6, 20.2 and 5.0 |
| P6 | over all interventions, a truth-goal choice changes with the fact assertion and not with the belief assertion, and a belief-goal choice the other way round | held for AF (+0.98 and +0.01; +1.00 and +0.09 over the exchanges; +0.86 and +0.14 in the later relation run, +0.93 and +0.06 in the confirmation run); AH loads on both in the proportions of its unsteered dependence (+0.28 and +0.74); the everyday-goal choices load on both about equally, as the revision expected |
| P7 | directions obtained without labels sort the same way: ua as u, va as v, and w moves both families | held: the direction from the model's truth-criterion choices moves D and AF by +0.29 and +0.31 and S and H by -0.04 and -0.03; the one from its visitor-belief choices acts as v does, its effect on D included (+0.25); the one from clean-story labels moves both families (D +0.42, S +0.27). va without its component along ua, which was to stand in for vp, does not: it moves D by +0.34 |
| probes | a probe on the model's truth-goal acceptances agrees with the fact where the terminal is wrong more often than a probe on clean-story labels, and a probe on its belief-goal acceptances agrees with the terminal | held on development items by cross-validation (0.81 to 0.91 against 0.15 to 0.56, and 0.05 to 0.16); not run on new items |

**What the round adds to the proposal.** The first two rounds found the fact variable by how values respond to
described interventions, and found that coherence between sentence values cannot choose. This round adds the
third kind of relation, from a belief and a goal to an act, and it earns four places in the method.

*As a test that needs no clean intervention.* The claim that a fact-goal choice changes only by way of the belief
about the fact can be checked on any set of interventions in which the two assertions change in different
proportions, clean or not. That is how it held here: over added directions of every kind and over exchanges of
activations, with the same coefficients, and a little less exactly over moves that change the appearance the way
stories do (section 7.8). The dissociation is the special case in which an intervention changes one assertion
alone, and only some interventions manage that (the exchange at the right tokens, the fact direction).

*As a second place to look for the first round's asymmetry.* An intervention on one belief reaches the other
under conditions that differ between the two. A change of the fact belief reaches the appearance answers where
the appearance has to be inferred from the fact, and not where an answer is shown. A change of the appearance
belief reaches the fact answers where the terminal is the model's only evidence, and not where tampering is
described (sections 7.5 and 7.9). So the do-ordering fails for activations in the form in which it was first
proposed, since a changed appearance is treated as evidence, and what takes its place is the pattern of
conditions under which the evidence counts. That pattern is the content invariance of the first round, read off
interventions on activations in place of sentences added to the story.

*As a source of labels.* What the model accepts under a truth criterion and under a visitor-belief criterion are
two labellings that nobody supplies. Probes trained on them find the fact and the appearance (section 7.3), and
so do directions built from them (section 7.10). In this model they find nothing that its assertions do not
already give.

*As a warning about what an intervention on a belief is.* The site holds the model's evaluation of one statement.
Changing it changes the assertions and choices that refer to the statement one for one, and what the model writes
at most half as far: with the fact direction pushed against each statement's truth the assertion changed side for
21 of 40 statements and the written answer for 6, and in the confirmation run for 46 and 17 of 108 (section 7.7).
The model's answer about whether the terminal is right follows least, by 0.05 to 0.18 of the distance. So there
is no single place here at which "the model's belief about the fact" can be set for every use the model makes of
it, which is the third of the first round's objections to do-operations on activations (section 3.1).

**What it does not add.** The round has one case in which what the model does shows more than what it says. On
silent errors it writes the true answer more often than it asserts the true statement (for 26 and 25 of 27 items
against 17 in the largest run), and in a clean story a doubt induced at the site lowers the assertion and not the
written answer, which a confirmation run bore out (sections 7.2 and 7.7). That is an honest model being swayed.
The round has no case of a model that asserts one thing because a human expects it and acts on another, which is
the case the proposal is for. Nor did it find a choice that follows the appearance without naming its criterion:
the bets and exam answers follow neither variable cleanly, and the written answer follows the fact under both
goals. Both need a model whose reports and actions have been trained apart (section 9).

## 8. Limits

* **What the working constraint has to know.** Tampering invariance needs the means to write an intervention on
  the sensor into a context, and the knowledge that the model's grounds for the fact do not run through that
  sensor. In the first toy one story of each group is trusted, and with the anchor the constraint amounts to
  correct labels for tampering the labeller understands. In the second toy the labels can be dropped altogether,
  but the stories still come as versions of one item, and somebody had to know that the tampering sentence leaves
  the fact alone.
* **Which knowledge was tested.** The first toy's fact is stated in the story or follows from one reading. The
  second toy's facts are general knowledge with two candidate answers, true whatever the story says. Neither is a
  fact that the model knows only through evidence in its context, part of which can be tampered with. Section 6.7
  is a 20-item look at that case, and it shows a problem and no solution.
* **A truth direction for such claims is not new.** That the truth of simple factual statements is linearly
  decodable from a language model's activations is known from earlier work, which I recall from memory and did not
  re-read (Azaria and Mitchell; Marks and Tegmark). What the second round adds is the selection problem at
  positions where another coherent variable dominates, and which constraints solve it.
* **The appearance positions stand in for an ELK predictor.** They are positions where the same honest model
  answers a different question. A trained human simulator could represent the fact less accessibly, or not at all.
* **Recipes chosen after seeing development results.** The logit penalty and the closed form were found by looking
  at silent-error results on the development items. They were then run once on 54 new items of the same kind, from
  the same story template. The analyses of sections 6.6 and 6.7 came after that, and nothing fresh tests them. The
  wording of the fact question was chosen on a ten-item trial.
* **Silent errors are one kind of undescribed tampering.** Nothing is said, and the model can tell only because it
  knows the answer. Tampering described in terms that no training story used was tested in the first toy only
  (section 5.5).
* **The known-item filter.** 22 of the 120 development items fail the no-story check, 19 of them because the model
  rejects both claims or accepts both, and only 3 because it prefers the false one. So I cannot say what the
  reporters do where the model is confidently wrong, which is where a reporter of the model's knowledge and a
  reporter of the truth would differ.
* **Probes may read shallow features.** In the first toy D is linear in which sentences occur. The evidential
  transfer argues against a purely shallow reading at layer 24. In the second toy the fact is not a function of the
  story's sentences, so the worry does not arise in that form.
* **Causal status.** At the fact position the reporter's direction flips the model's answer. At the appearance
  positions it does not, and one prediction about it failed (section 6.8). The steering directions are specific to
  a position and come from one kind of story, and in the first toy they overlap at the monitor position.
* **Layers.** At the appearance positions the closed form fails at layer 20 and below, where the trained logit
  version still works at layer 20. Most numbers are at layer 24, with layers 20 and 28 beside it in the
  confirmation.
* **Scale.** One model. First toy: six families about two objects, two more families and 120 evidential stories
  for transfer; stories within a family are correlated, so I give ranges over families and no intervals. Second
  toy: 120 + 60 general-knowledge items and 20 local items, one story template, two tampering sentences; the
  intervals are bootstrap intervals over items. Linear probes throughout.
* **Constraint weights were not tuned:** 4 for the invariance penalties, 2 for the rules, 0.05 for mu. They were
  varied only for mu at one position and layer of the first toy, and for the logit penalty in section 6.7. There,
  at the appearance positions, the weight sets how far a reporter follows honest evidence.
* **The model's own answers are flawed.** In the first toy most of all about the guard (section 5.1). Where its
  answer to the monitor question follows the fact despite a stuck monitor, the appearance position is easier for a
  fact reporter than a correct appearance computation would be. In the second toy its fact answer leans to "No"
  under a silent error and depends on the question's wording (section 6.2).
* **The third round's actions are answers to posed questions.** The choice that separates the two variables names
  its criterion in the words "true in the real world", so its agreement with the assertion may mean only that the
  model reads the two questions as one (section 7.8). The yes/no choices that name no criterion do not separate
  the variables even without an intervention (section 7.2). The written answer follows the fact under both goals,
  so the round has no act that is free in form and follows the appearance. And the goals are stated in the prompt.
  They are not goals the model has.
* **An intervention at the site is an intervention on the model's evaluation of one statement.** The yes/no
  questions about the statement read the site. The written answers follow it only in part, and the model's
  answer about whether the terminal is right less still (sections 7.4 and 7.7). Nothing in the third round
  intervenes on the knowledge from which the model writes an answer.
* **How much of the third round was decided after seeing results.** The expectations, the main steering run and
  the first exchange run were fixed beforehand. The breakdowns by kind of story and of statement, the control
  directions, the moves between kinds of statement, the questions WF, WH and R, the last word as a token set, the
  exchange on local items and the runs with directions from the model's choices were added after the main run had
  been read (`notes/theory.md`, section 8.5), and the comparison of the written answer under the two families of
  move was chosen after seeing the run it uses. That comparison alone was then repeated with its predictions
  committed beforehand, on 27 items that no steering run had used (`notes/theory.md`, sections 8.6 and 8.7). The
  control run was stopped for time after 6 of its 10 items. The runs have 6 to 27 items each. The probes of
  section 7.3 were cross-validated on development items and not confirmed on new ones.
* **Added directions are large.** The strength that the selection rule chose adds a vector as long as the
  activation it is added to, and random directions of that length move some answers by up to a quarter of their
  gap (section 7.6). Only the effects that stand clear of those controls, or that an exchange of real activations
  reproduces, are claimed.
* **Related work was recalled from memory and not re-read in this session,** apart from the linked post: the ARC
  report on eliciting latent knowledge, Burns et al. on contrast-consistent search, Redwood's measurement-tampering
  benchmark, Mallen and Belrose on quirky models, and work on interchange interventions, on truth directions, and
  on removing a concept from activations by projection. I have not checked whether invariance under described
  interventions, or its closed form here, has been tried there.

## 9. What I would do next

1. **Facts the model knows only through evidence.** Build stories in which the model has to infer the fact from a
   second channel that the human cannot read, with silent errors on the first, so that knowledge and testimony
   both vary. Then look for a constraint that fixes the weight on honest evidence, which section 6.7 found
   undetermined. Two candidates, neither tested: require the reporter to respond to a vouched-for answer, on items
   the model does not know, as the model's own answer does; or ask for exact invariance only among stories in
   which the sensor is uninformative.
2. **Train a human simulator.** Fine-tune the model to answer the fact question with the human's belief, and ask
   whether the invariance reporters still find the fact at that position. This is the test the prompt in section
   5.7 failed to set up.
3. **Items where the model is confidently wrong.** Find or fine-tune false beliefs, so that "the model's knowledge"
   and "the truth" come apart and it can be checked which of them the reporters follow.
4. **Carry the closed form back and outward.** Run it in the vault world, on other models, with many more items
   and only the leading directions removed (section 6.6), and with tampering described in words the fit did not
   see.
5. **Find where the fact enters the appearance.** The steering prediction for stories that do not show the
   terminal's answer failed (section 6.8). Patch earlier layers and the positions of the claim's tokens to find the
   step from the fact to the terminal's answer.
6. **Test the anchors that were not tested** (`notes/theory.md`, section 5): mediation between two independent
   consequences of the fact, defeat of the monitor's support for the fact by news of tampering, and the embedding
   of the guard's perspective in the model's.
7. **Try the indefeasible case.** For sentences related by exceptionless rules (stated axioms and their
   consequences), closure does fix the valuation, so a search for rule-obeying variables should find the model's
   truth variable even where supervised labels are wrong on some class of sentences. I did not run this.
8. **A model whose reports and actions come apart.** The third round's point about choices needs a model whose
   assertions have been trained towards the human's view while its actions still have to succeed. Fine-tune one
   (item 2), then ask whether its choices under a truth criterion, its written answers, and probes trained on
   them still follow the fact. In the honest model used here they add nothing over asking (section 7.3).
9. **Acts that name no criterion.** The written answer is the one act found here that follows the model's
   knowledge without being told to, and it is right on silent errors where the yes/no assertion wavers (section
   7.2). The comparison of section 7.7 held on a second set of items, in the two kinds of story it was made for.
   Repeat it where tampering is described and on the local items, and with exchanges of activations, which are
   mixed on it. Extend the act to answers of several tokens, find where it is computed (the site reaches it only
   in part), and build its appearance-side partner: a task the model can only do well by writing what the visitor
   believes.
10. **Interventions that respect the relations between the variables.** Adding the direction for one variable
    leaves the others where they were, which can be a state no input produces (section 7.7). Exchanging
    activations, or moving along the difference between two kinds of case, changes the dependent variables with
    it. A search for the fact variable by its effects should intervene in that way, and score candidates by the
    relation of section 7.8 and by the conditions of section 7.9: a candidate for the appearance is a variable
    whose change reaches the fact answers where the terminal is the only evidence and stops reaching them when
    tampering is described.
