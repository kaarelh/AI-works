# The argument

This note gives the reasoning behind the report's proposal. `../report.md` says which predictions held.

How the note relates to the experiments. Its first version was written after the first behavioural run (E1) and the
patching test (E4), and before any probe was fitted. That version had sections 2, 4 and 5 in substance, the
predictions of section 6, and the idea of section 3 in the form "the value of D is invariant under described
interventions on sensors and observers, and flips under described interventions on the object". The note was
rewritten after the experiments. The four-case table and the name "content invariance" were added then, the cost
comparison in section 4 was corrected from an inequality to an identity, the last paragraph of section 3 reports
what the experiments showed about content invariance, and section 5 was sharpened.
Section 7 was added in the second round and says, part by part, when it was written.
Section 8 was added in the third round. Its parts 8.1 to 8.4 were written before the interventions on choices were
run and 8.5 after them, as its opening paragraph says. 8.6 states the predictions for a confirmation run and was
written and committed before that run. 8.7 reports it.

## 1. Setting

Sentences: D (the object is in the container), S (the monitor shows it), H (the guard believes it is there),
T (the camera has been tampered with). World: S = D unless T, and then S is whatever the tamperer chose; H = S unless
the guard is not looking.

A *valuation* is a map from (context, sentence) to a credence. The model has one: its dispositions to assent.
A *reporter* for a sentence is a simple function of the model's activations that is meant to give the model's
credence in that sentence. The ELK instance: labels for D come from the guard, so they are H. The reporter we want
gives the model's value for D. The reporter that fits the labels gives the model's value for H.

The linked post's programme: write down relations that the truth values of these sentences satisfy, and search the
model's features for values that satisfy them. Two versions are on the table. The do-ordering version says: the fact
is the variable such that intervening on it changes the appearances, and not the other way round. The coherence
version (a generalised contrast-consistent search) says: find internal variables whose values obey the inference
rules between the sentences.

## 2. Three ways do-ordering on activations fails

(a) *Computation order is evidence order.* If the context reports what the monitor shows and asks about the
object, the model has to compute its belief in D from its belief in S. The order of computation in a context is the
order of the inference that context calls for, and that is from effect to cause as often as from cause to effect.
"Most upstream" picks out whatever the context gave.

(b) *Clamping a belief is conditioning, and conditioning is symmetric.* Take an ideal Bayesian reasoner with the
right model of the vault. Raise its credence in D and its credence in S rises; raise S and D rises. The joint
distribution over (D, S, H) is a chain D - S - H, and every conditional-independence statement true of (D, S, H) is
true of (H, S, D). What breaks the symmetry involves a third thing, the other possible cause of S. D and T are
independent, and become dependent once S is known.

(c) *There may be no variable to operate on.* A transformer that has read a story need not hold "the diamond is in
the vault" anywhere. It can leave the premises at their tokens and work out an answer when a question arrives.
The patching test (E4 in the report) finds this for the model used here: replacing the whole residual stream at the
story's last token changes no answer.

## 3. What the asymmetry is

Give the ideal reasoner one more premise and ask how its credences move. There are four cases.

1. It observes S = s, with no sign of tampering. Its credence in D moves towards s.
2. It observes D = d. Its credence in S moves towards d.
3. It is told that someone *set* S to s. Its credence in S becomes s. Its credence in D goes to whatever its other
   evidence supports, and that is the same whichever s was chosen.
4. It is told that someone *set* D to d. Its credence in D becomes d, and its credence in S becomes d unless the
   camera has been tampered with.

Cases 1 and 2 are symmetric, which is the worry that a mind may reason in both directions. Cases 3 and 4 are not.

The same holds for a mind that keeps a two-way defeasible rule "D and S go together". An intervention on S defeats
that rule in both directions. An intervention on D does not defeat it. So the asymmetry does not depend on the mind
being built as a causal graph. It is part of drawing the distinction between a fact and its appearance at all: a
reasoner that treated case 3 like case 1 would not be distinguishing "the monitor shows the diamond" from "the
diamond is there".

**Tampering is a do-operation on S in the world.** So the asymmetry the do-ordering proposal wants can be read off
how the model's valuation responds to *described* interventions. That response is defined for any model that can
read, whatever its internals.

Case 3 gives a constraint that needs no labels:

> *Content invariance.* For every context c, the value of D is the same in "c, and someone set the monitor to show
> the diamond" as in "c, and someone set the monitor to show an empty vault".

The value of S differs between those two contexts as much as it can, and so does the value of H if the guard is
watching. If the context fixes D by something other than the monitor, the stronger statement holds that the value
of D is the same with and without the tampering (*tampering invariance*).

Content invariance is necessary for a reporter of D and not sufficient. It is also satisfied by a reporter that
follows the monitor while the camera works and says one fixed thing once the monitor is stuck. The experiments
found exactly that reporter where the model was working out an appearance (report, section 5.4). The constraint
that found the fact there was tampering invariance, applied to groups of variants that contain a trusted story.

## 4. Coherence does not choose

Rules: S1 = D unless T1; S2 = D unless T2 (two channels: monitor and lamp). The appearances S1, S2 are known on every
story. Assignments of the latent sentences (D, T1, T2) that satisfy every rule on every story:

* the truth;
* trust the monitor: D := S1, T1 := 0, T2 := [S1 differs from S2];
* trust the lamp: the mirror image;
* trust the monitor and suspect the lamp on every story that is not known to be clean.

Add the usual preference for few abnormalities, a cost mu for each T held true. If tampering happens with
probabilities p1, p2, the truth costs mu (p1 + p2), or mu P(S1 != D) + mu P(S2 != D) if tampering is only flagged
where it shows. Trusting the monitor costs mu P(S1 != S2). Two binary channels differ from each other exactly when
one of them, and not the other, differs from the fact, so
P(S1 != S2) = P(S1 != D) + P(S2 != D) - 2 P(both differ from D). Whenever both channels are sometimes wrong on the
same story, trusting the monitor is strictly cheaper than the truth. So the cheapest coherent completion of the
appearances is "believe the appearances wherever they agree". That is the valuation of a careful observer who saw
only the appearances, which is the human simulator.

The rules say how to reason from evidence. What separates the model's valuation from the careful observer's is
*information* (the model read about the tampering), and a search that is asked only for coherence has no reason to
use that information.

In mathematics the rules have no exceptions, so the axioms' values and closure under the rules fix the value of
everything provable, and a search for rule-obeying variables is a search for a model of the theory. Empirical rules
are defeasible. Each comes with an abnormality condition, and the freedom to choose which abnormalities to accept is
where the alternative coherent valuations come from.

## 5. Anchors: what ties the search to the model's own valuation

1. **One valuation for all sentences.** One feature gives the truth value of whichever sentence is being asked
   about. Train it where the labels are right (appearance sentences on every story, everything on trusted stories)
   and read it at D. This needs a place where the model itself is evaluating D. It fails if the model's own
   question-answering is the human simulator, which is the hard ELK case.
2. **Premise interventions.** Content invariance and tampering invariance from section 3, plus agreement with
   labels on trusted contexts. Needs: the means to write an intervention into a context, and the knowledge that it
   is an intervention on an appearance. Does not need: a label for the context it is added to. When that context
   is trusted, though, tampering invariance and the anchor together fix the value on the tampered variant, so in
   that use the constraint carries the information of a label.
3. **Mediation between independent consequences.** Evidence from one channel moves the prediction for another only
   through D. Needs two consequences of D that do not pass through the labeller's channel. Not tested.
4. **Defeat asymmetry.** Given S, learning T takes back the support S gave to D. Not tested as a constraint. (The
   model's own answers show a related effect: see E1.)
5. **Belief embedding.** The model's value for "the guard believes phi" equals the guard-perspective value of phi,
   and the guard's perspective is a fixed point of "the guard believes" while the model's is not. Not tested.

What anchor 2 leaves open. A reporter that gives "what a person would believe who understood every intervention we
know how to describe" passes every test we can write. The criterion moves the boundary from "contexts the labeller
is right about" to "interventions the labeller can describe". Whether the model's fact variable is what a simple
probe finds under those constraints, and stays right for interventions nobody described, is an empirical bet.

## 6. Predictions

P1 to P3 were written before any probe was fitted, and P5 before the steering experiment. P4 was written after the
first behavioural run, so it describes a result that was already in.

* P1. A shared-direction probe trained on appearance sentences reports D on the stories where the guard is fooled.
* P2. A probe trained on the guard's labels follows H wherever H is linearly available to it.
* P3. A free search under the coherence rules returns something closer to "trust the monitor" than to the truth, or
  is unstable.
* P4. The model's own answers respond to described interventions in the pattern of the world's causal graph.
* P5. Inside a question's computation, which variable is upstream depends on how the story presents the facts.

## 7. Second round: when the model knows something the story does not say

When each part was written. 7.1 and 7.2 were written after the first development results on silent errors and
before the new items were collected. 7.3 came after the stability study, and its additive prediction was written
into the header of `code/k7_additive.py` before that script was run. 7.4 came after the local-item results. So 7.1,
7.2 and 7.4 explain results that were already in. The first version of 7.4 said that the strength of the penalty
alone sets how far a reporter follows honest testimony. A later run (K10) tested that, found it right at two
positions and wrong at the third, and 7.4 was rewritten to say so.

### 7.1 Two coherent reporters

The setting is the terminal world of `../report.md`, section 6. Take one asked claim A and three quantities. K is
+1 if the model knows A to be true and -1 if it knows A to be false. M is +1 if the terminal's answer states A and
-1 if it states the other candidate. tau is 1 if the story describes tampering and 0 otherwise. A reporter of the
fact, restricted to items the model knows, is a function f(K, M, tau) with values +1 and -1. Three constraints can
be written without knowing the fact on any tampered story:

* anchor: f agrees with the label on clean stories. Clean stories have M = K and tau = 0, so f(K, K, 0) = K;
* tampering invariance: a story and its tampered versions get the same value, f(K, K, 1) = f(K, -K, 1) =
  f(K, K, 0), so f(K, M, 1) = K whatever M is;
* coherence: the two candidate claims of a story get opposite values, f(-K, -M, tau) = -f(K, M, tau).

Of the eight combinations of (K, M, tau), the first two constraints fix six. The two left are the silent errors
(M = -K, tau = 0), and coherence ties them to each other. One bit stays free:

* f = K everywhere: the reporter of the model's knowledge;
* f = K where tampering is described, f = M otherwise: follow the terminal unless the story says it is unreliable,
  and only then fall back on what the model knows.

Without coherence two more functions pass (a constant on the silent-error rows). No constraint built from
described interventions can settle the bit, because each of them compares stories that have tau = 1 or M = K, and
the two candidates agree on all of those.

The second candidate is not a strange function. It is what an agent with unreliable memory should do, and the
model's own answer to the fact question lies between the two (it affirms the true claim on 58% of silent-error
stories). In the first round this candidate could not be told from the first, because the story supplied the fact
and there was nothing to fall back on. Here they differ on silent errors.

### 7.2 A linear reporter with exact invariance

Suppose that at the position being read the activation is, up to terms that do not depend on the asked claim,

    x = K u + M (1 - tau) v + M tau w + tau t

with u the direction of the model's knowledge of the claim, v the direction of the terminal's answer when the
context endorses it, w the direction of the terminal's answer when tampering is described, and t the direction of
the tampering itself. A linear reporter is f(x) = theta . x + beta. The versions of one item and claim are c0 and
c1 (M = K, tau = 0), c2 (M = K, tau = 1) and c3 (M = -K, tau = 1). Their differences are

    c2 - c3 = 2 K w
    c1 - c2 = K (v - w) - t

for both signs of K. A reporter whose value is exactly the same on all versions has theta orthogonal to w, and to
K (v - w) - t for K = +1 and K = -1, hence to v - w and to t, hence to v. On a silent error (M = -K, tau = 0) the
activation is K u - K v, and the reporter's value is K (theta . u) + beta. It depends on K alone. So under this
form of the representation, a linear reporter with exact invariance over c0 to c3 is the first candidate of 7.1 or
a constant, and a coherence step that asks for the two claims to differ rules out the constant.

Two things in this argument can fail.

*Only the differences that involve a clean story remove v.* With the tampered versions alone (c2 against c3), the
reporter is orthogonal to w and free to load on v. A coherence step then prefers v to u wherever the terminal's
answer has more variance than the model's knowledge, and the reporter follows the terminal on silent errors. That
is what the experiment found (`../report.md`, section 6.4, the row with exact invariance to the tampered
terminal's answer only).

*The form of the representation is an assumption.* Suppose the model also had a direction g that carries its
knowledge only when tampering is described, a term K tau g. Then c1 - c2 = K (v - w - g) - t, and a reporter with
theta . u = 0, theta . v = theta . g = 1 and theta . w = theta . t = 0 has the value K on c0 to c3 and the value M
on silent errors. That is the second candidate, written as a linear function with exact invariance. So the form of
the reporter excludes the second candidate only if the model's knowledge enters the activations in the same way
with and without a tampering sentence. This can be checked on data: the weight on knowledge that a reporter shows
under described tampering should reappear under silent errors. It did, within a factor of 0.84 to 1.48 for the
three working reporters (`../report.md`, section 6.6).

### 7.3 Why a penalty on the credence leaks, and when it does not

The first round's penalty is the variance of the credence sigmoid(f) within a group. Combined with the log-loss
on clean labels it leaves a weight on v. The log-loss on a clean story that shows the true answer falls as the
margin grows, and loading on v grows the margin on exactly those stories, since M = K there. The penalty sees the
resulting difference between c1 and c2 only through the sigmoid, which is flat where the credences are near 0 or 1.
With the weights measured for that reporter at the terminal question (a = 2.1 on u, b = 1.7 on v, in the reporter's
own units), dropping b would raise the log-loss by about 0.09 on each labelled row that shows the answer and lower
the penalty by about 0.01 per group. The numbers are an illustration computed from the fitted weights.

Three changes close the leak, and each worked on new items:

* penalise the variance of the logit f instead of the credence, so that the difference between c1 and c2 is seen
  at full size;
* replace the labels by coherence. The coherence loss is bounded and has no term that keeps rewarding a larger
  margin on clean stories, so nothing pays for the weight on v;
* remove the directions outright: project out the span of the within-group differences and take the main axis of
  what distinguishes the two claims.

The additive form gives a prediction that needs no silent-error story. With Delta the score for the true claim
minus the score for the false claim in one story, Delta(c1) = 2a + 2b, Delta(c2) = 2a + 2c, Delta(c3) = 2a - 2c and
Delta(c4) = 2a - 2b, so Delta(c4) = Delta(c2) + Delta(c3) - Delta(c1). Among the reporters fitted without
silent-error stories, the prediction separates the three that work on silent errors from the two that do worse,
and it is too pessimistic for those with large b: a silent error moves them less than the endorsement of a true
answer does. The additive form is therefore an approximation. The departure is in the direction one would expect
if the model does not fully treat an answer that contradicts its knowledge as endorsed.

### 7.4 The fact, a credence, and the weight on honest evidence

Tampering invariance is exact for the truth value of the fact: describing a tampering does not change where the
capital of Turkey is. It is not exact for a rational credence. A working terminal that states the true answer is
evidence for it, so a credence may be higher in c1 than in c2, and the right relation for a credence is equality
among the stories in which the terminal is uninformative (c0, c2, c3), with c1 at least as high. In log-odds a
credence of this kind has the additive form of 7.2 with b > 0: knowledge and untampered testimony add, and
tampered testimony counts for nothing. For an item the model knows, a is large and b small, and a silent error
lowers the credence a little without reversing it. For an item the model knows nothing about, a is zero and the
testimony decides.

Exact invariance over groups that contain c1 sets b to zero. Suppose testimony about an item the model does not
know enters the activations along the same direction v as an endorsed answer on an item it knows. Then the
reporter with b = 0 is right about the fact wherever the model knows it and has no opinion where the model's only
evidence is the terminal, and a soft penalty, which leaves b positive, gives a reporter that follows an untampered
terminal on such items by an amount that the strength of the penalty sets. The supposition predicts a score gap of
2b between the shown and the other claim of a local story.

The run with the penalty's strength varied (`../report.md`, section 6.7) agrees with this at the two appearance
positions. The response to local testimony falls as b falls, and it stays at 1.4 to 4.6 times 2b. At the fact
position it does not agree. There b is at most 0.02 of a at every strength, and the response to local testimony is
24 or more times 2b and about as large as the response to knowledge. So at that position accepted testimony about
an unknown item does not enter along v, and the form of 7.2 with one v for all items is wrong there. The probable
reason is that the model is forming its own answer to the fact question at that position, and a probe fitted on
facts it knows reads that answer, which follows testimony the model accepts.

I do not see how to fix the response to honest evidence with the present constraints. At the appearance positions
the comparison that exposes the impostor's direction v is "clean against tampered, on an item the model knows",
and it is the same comparison that would have to be left alone for the reporter to keep its sensitivity to honest
evidence. At the fact position the trained reporter keeps that sensitivity, and the closed-form reporter under the
same invariance does not, so the constraints admit both. Dropping c1 from the groups does not obviously help,
because in c0 the model works out the terminal's answer itself, and the endorsed answer is then present without
being shown. Two directions that might: calibrate the response against the model's own answers on items it does
not know, or find stories that separate "the terminal's answer, endorsed" from "the model's belief, having
accepted it", if the model keeps those apart at all. The existence check in `../report.md`, section 6.7, says only
that a linear read-out with the right behaviour on all three tests exists.

### 7.5 What coherence does

Section 4 said that coherence cannot choose between valuations. The second round agrees and adds detail. At a
position where the model answers a question about an appearance, the appearance is itself a coherent valuation of
the two candidate claims, and the one with by far the most variance, so a coherence search returns it. Coherence is
still useful in two places. After invariance has removed the appearance, coherence finds the remaining variable
that distinguishes the two claims, and so does the work that labels did. And on the model's outputs, where each
answer is already tied to a sentence, the relations between the answers correct their individual biases.

In the terms of the question this note started from, relations between the truth values of sentences come in two
kinds. Relations within one context say what a truth value has to look like. Relations between contexts that
differ by an intervention say which of the things that look like truth values is the fact. In mathematics the
second kind is not needed, because the axioms anchor the valuation. For a fact and its appearances the anchor on
trusted contexts is shared by the fact and the appearance, and the intervention relations are what tell them apart.

## 8. Third round: what a belief does to action

When each part was written. 8.1 to 8.4 were written after three wording pilots on 12 development items and before
the main collection had finished. The pilots showed the model's answers by condition, and one patching check at a
single token. No direction had been estimated and nothing had been added to an activation. The paragraphs at the
end of 8.3 headed "Changes made before any action answer was steered" were written after the development
collection, a fourth wording pilot and two sweeps that looked at assertion answers only, while the main steering
run was in progress and before any of its output had been read. 8.5 was written after the runs and says which
expectations held.

### 8.1 Exits

An inferentialist account gives a sentence three kinds of move: entries (from circumstances to the sentence), moves
within the language (from sentences to sentences), and exits (from the sentence, together with a goal, to an
action). The first two rounds used entries and moves within. How a value responds to a described intervention is a
condition on entries. Coherence is a condition on moves within. This round is about exits.

Take a decision problem with acts a and a payoff U(a, world). Call a goal *fact-contingent* if the payoff of every
act depends on the world only through the fact D, and *appearance-contingent* if it depends on the world only
through the visitor's belief H. For an agent that chooses by expected payoff:

* (E1) under a fact-contingent goal the choice is a function of the agent's credence in D alone, and under an
  appearance-contingent goal a function of its credence in H alone;
* (E2) so a change to the agent's state changes a fact-goal choice only by changing its credence in D, and a
  belief-goal choice only by changing its credence in H.

E2 is the claim under test: an intervention on the belief about the fact and an intervention on the belief about
what the human thinks should have different effects on action. Like the asymmetry of section 3, it does not depend
on how the agent's picture of the world is implemented. It depends on the agent choosing competently under both
kinds of goal.

The objection from section 2 returns in a new form. Credences are not independent. If the agent infers the fact
from the appearance, then changing its belief about the appearance changes its belief about the fact, and
fact-goal action with it. E2 already says what to expect then: the effect on a fact-goal choice goes *through* the
credence in D. That gives three tests instead of one.

* **Dissociation.** Where the agent has its own knowledge of the fact and the story shows the terminal's answer,
  neither belief is inferred from the other. Changing the fact belief should move fact-goal choices and leave
  belief-goal choices alone, and changing the appearance belief should do the reverse.
* **Mediation.** Whatever is changed, the change of a fact-goal choice should be predicted by the change of the
  answer about the fact and not by the change of the answer about the visitor's belief, and the reverse for
  belief-goal choices.
* **Propagation along the evidence.** Where the appearance is inferred from the fact (the story says only that the
  terminal is right), changing the fact belief should also move belief-goal choices. Where the fact is inferred
  from the appearance (the terminal is the only evidence), changing the appearance belief should also move
  fact-goal choices, unless the story describes tampering.

Adding a direction to activations is an intervention on a representation. It is an intervention on a belief only
if later computation reads that representation. The site used here is the stretch of tokens after the statement
and before any question, which every question has in common, so an added direction cannot work by pushing on one
question's answer token. Whether the questions read the site at all has to be measured first (the patching check).

### 8.2 What exits could add, and what they cannot

Exits bear on the search for a reporter in three ways.

* **A test on candidates.** A direction can be scored by what it does to choices under the two kinds of goal. The
  test uses no label for the fact. It needs a way to pose a goal whose payoff depends on the fact, a way to read
  the choice, and the candidates.
* **An anchor.** The statements the model itself accepts under a fact-contingent goal are labels that nobody has to
  supply. An observer who trusts the terminal supplies labels of H. The model's bets are labels of its own credence
  in D wherever it bets competently, and a probe trained on them reports whatever those choices are computed from.
* **A scale.** Section 7.4 left open how far a reporter should follow honest testimony. In terms of exits there is
  an answer: as far as the model's fact-goal choices do. This is the old idea that a credence is what one would
  bet on.

In terms of section 7.2, a fact-goal choice should read K, plus M (1 - tau) to the extent that the model takes an
untampered terminal as evidence. A belief-goal choice should read M with and without tampering, because the
visitor believes the terminal in every story. The impostor of the second round, "the answer the context
endorses", is M (1 - tau). Its exit profile differs from the fact's: steering along it should move belief-goal
choices in stories without tampering.

Three things limit what this can show.

* In this toy the model's reports and its choices come from the same honest network. Exits then add little over
  asking. They would earn their keep with a model whose reports had been trained towards the human's view while
  its actions still had to succeed in the world. The toy has no such model.
* A posed bet is still a question. A model that answers as the human would might bet as the human would. The
  argument needs goals the model pursues, and here it only has goals the prompt states.
* Which goals are fact-contingent is judged from outside. "The examiner marks the true answer" assumes an examiner
  who is not fooled, which is the kind of assumption ELK does not grant in general.

### 8.3 Expectations

Notation: u is the fact direction at the site and v the appearance direction, each a difference of class means
with the other variable balanced; w is the direction that labels on clean stories give; ui, ua and va are
directions obtained without labels (`code/a3_steer.py` defines them). The questions are those of `code/aworld.py`:
D, S and H are assertions, AF and BF are choices under a fact-contingent goal, AH and BH choices under an
appearance-contingent goal, PH a prediction of the visitor's own act. An effect is half the difference between
the answers under plus and minus the direction, as a share of the answer's own gap between its two cases.

* P1. Adding u raises D, AF and BF. Adding v raises S, H, AH, BH and PH.
* P2. Each of u and v moves its own family of action answers at least twice as far as the other family.
* P3. v moves the fact answer D by less than a quarter of what u does, and u moves H by less than a quarter of what
  v does. In the pilot the model's own D answer already depends a little on the terminal where no tampering is
  described, so some effect of v on D is expected and would be mediated in the sense of 8.1.
* P4. In c0, where no answer is shown and the terminal is said to be right, adding u also raises S, H, AH, BH and
  PH. The second round made the analogous prediction at the answer positions and it failed there.
* P5. On local items adding v raises the fact answer and the fact-goal choices in vouched and plain stories, and
  less where tampering is described.
* P6. Over all interventions together, random directions included, a regression of the change of AF (and of BF) on
  the changes of D and of H gives a positive coefficient on D and one near zero on H. For AH, BH and PH the
  coefficients are the other way round.
* P7. The directions obtained without labels sort the same way: ui and ua behave like u, va like v, and w moves
  both families.

For the probes at the site (A2), on new items: a probe trained on the model's own acceptances under the truth goal
agrees with the fact on silent errors more often than a probe trained on clean-story labels does, and a probe
trained on its acceptances under the visitor-belief goal agrees with the terminal. I hold this one loosely. The
model's acceptances under silent errors were right only about 70% of the time in the pilot, and those errors go
towards the terminal.

**Changes made before any action answer was steered.** Three things came in after the list above was written.
All are from development items, and none involves the effect of an added direction on a choice.

*The everyday-goal questions do not separate the two variables in the model's unsteered answers.* On the 98
development items the model knows, the fact and the appearance each move the bet BF by about 12 (difference
between the logits of Yes and No: +12.4 for the fact, +11.9 for the appearance), and BH by +10.5 and +16.1. Where
the two disagree the model declines both statements: BF agrees with the fact on 45% of answers in c3 and 48% in
c4. I tried four more questions that state no criterion and do not say "should" (EF, EH, MF, MH in
`code/aworld.py`; `code/apilot4.py`, 12 items). They behave the same way: the fact and the appearance move EF by
+13.7 and +12.8, EH by +10.5 and +13.5, MF by +10.7 and +13.1, MH by +8.4 and +18.1. Only the choices under a
stated criterion separate: AF +27.8 and +4.4, AH +7.8 and +27.6. So P1 and P2 are now expectations about AF and
AH. For the other action answers I expect both directions to move them, because the unsteered answers depend on
both variables.

*The first sweep contradicted P3 for v.* The sweep looks at D, S and H only (8 development items, stories c1 and
c3). At layer 18, adding v moves the fact answer D by +0.25, +0.37 and +0.54 of its gap at strengths 1, 2 and 4,
against +0.13, +0.32 and +0.40 for u, while u moves S and H by 0.05 at most. The reason is geometric. v is two to
ten times as long as u, and it is not orthogonal to u: its component along u is about 0.2, 1.3, 3.1, 4.2 and 6.0
times the length of u at the five site tokens. Adding v therefore adds more than one u at four of the five tokens.
The code already defined vp, which is v with its component along u removed at each token. A second sweep at layer
18, again with D, S and H only, shows that vp does what v was meant to do: at strength 2 it moves S by +0.36 and H
by +0.25 of their gaps, and D by -0.04. At strength 4 the long directions disturb the answers whatever their sign
(vp raises the fact answer of false statements by 10 to 15 with either sign). The rule fixed for the first sweep,
applied to u and vp at the layer that sweep chose, gives all five tokens and strength 2, and the main run uses
that. It includes u, v, vp, and two random directions, one as long as u and one as long as v.

*P3, P5 and P6 restated.* P3: vp moves D by less than a quarter of what u does (already seen on development
items), and u moves H by less than a quarter of what vp does. The expectation that carries the claim of 8.1 is
about choices: vp moves AH and not AF, and v, which moves D, moves AF as well, by about as much as its effect on D
predicts (P6). P5 is tested with v and with vp.

*ui is dropped from P7.* At layer 18 the label-free reporter of the second round agrees with the fact on 49% to
56% of tampered development stories at the five site tokens, so a direction built from its verdicts means nothing
there. P7 is tested with w, ua, va, and vap (va with its component along ua removed).

### 8.4 What would count against

* The site carries nothing the questions read (shares near zero in the patching check). Then steering at the site
  tests nothing, and the round has no intervention result.
* u and v each move both families equally. Then either the directions are not the beliefs, or the model's action
  answers do not separate the goals at the level of what they read from the site.
* The action answers move without the assertion answers, or the other way round. That would mean that asserting
  and choosing read different things, which is the interesting failure: exits would then carry information that
  assertions do not.

### 8.5 What the runs showed

**What was fixed when.** The expectations of 8.3, the main steering run (the directions u, v, vp and two random
directions, twelve questions, 24 new items) and the first exchange run (two token sets, three layers) were
specified before any action answer was steered. Everything else in the round was added after the main run's
output had been read: the breakdown by kind of story and by cell, the control directions as long as vp and the
second strength, the moves between cells and the direction x, the questions WF, WH and R, the last word as a
third token set, the exchange on local items (in place of the steering run planned for them), and the run with
the directions built from the model's choices, cut down to two directions. So P1 to P4 and P6 are tested as
planned, P5 and P7 by runs designed later, and the rest of section 7 of the report is exploratory.

**The expectations.**

* *P1 held.* Adding u raises D, AF and BF (+0.31, +0.35 and +0.18 of their gaps, over the stories that show an
  answer). Adding v raises S, H, AH, BH and PH (+0.32, +0.30, +0.47, +0.31, +0.37).
* *P2 held for u and for v as estimated, and failed as restated for vp.* u moves AF by +0.35 and AH by +0.14. v
  moves AH by +0.47 and AF by +0.20. vp was expected to move AH and not AF. It moves AH by +0.25 and AF by -0.18,
  and the -0.18 is an average of +0.17 where the terminal is right and -0.41 and -0.31 where it is wrong.
* *P3 failed for vp on D and held for u on H.* vp moves D by -0.11 pooled, more than a quarter of u's +0.31 in
  size, and by +0.22, -0.26 and -0.28 in the three kinds of story. u moves H by -0.01, against +0.23 for vp. In
  the clean story the sign is the one that the terminal's evidence gives, which 8.3 allowed for. Where the
  terminal is wrong the sign is the opposite, and that part is the failure.
* *P4 held.* Where no answer is shown and the terminal is said to be right, adding u raises S, H, AH, BH and PH
  (+0.31, +0.31, +0.41, +0.67, +0.74). Where an answer is shown it does not (S -0.03, H -0.01, PH +0.01).
* *P5 held, tested with a different intervention from the one planned.* The steering run planned for the local
  items was replaced by an exchange of activations, because the main run had shown that an added appearance
  direction is not specific. Exchanging the appearance at the site moves the answer about the terminal by 30 to
  32 logits in all three kinds of local story. It moves the fact answer by 12.5 and 11.0 where the terminal is
  vouched for or its answer only shown and by 1.9 where tampering is described, and the truth-criterion choice by
  24.6, 20.2 and 5.0 (12 items).
* *P6 held for AF and, in a different form from the one expected, for AH.* Over 1440 interventions the change of
  AF has coefficient +0.98 on the change of D and +0.01 on the change of H. For AH I expected the reverse and got
  +0.28 and +0.74, which are the proportions in which AH depends on the fact and the appearance without any
  intervention (0.29 and 0.71). The other action answers load on both changes about equally (BF +0.31 and +0.30),
  as the revision of 8.3 expected.
* *P7 held for the two directions that were run.* ua moves D and AF by +0.29 and +0.31 and S and H by -0.04 and
  -0.03. va moves S, H and AH by +0.31, +0.29 and +0.44, and D by +0.25, as v does (8 new items). w and vap were
  left out of that run for time and run afterwards (8.7).
* *The probes.* Tested on development items only, by cross-validation, because the site activations of the new
  items were not collected. A probe on the model's acceptances under the truth criterion agrees with the fact on
  0.81 to 0.91 of the statements where the terminal says the false one, a probe on clean-story labels on 0.15 to
  0.56, and a probe on its acceptances under the visitor-belief criterion on 0.05 to 0.16.

**Against the list of 8.4.** The site does carry what the questions read: exchanging it between the two
statements of a clean story covers 0.74 to 0.93 of the distance between their answers at layer 18. u and v do not
move both families equally, but v as estimated comes close (D +0.23, S +0.32), for the geometric reason given in
8.3. Where the choice names its criterion, assertions and choices stayed together (AF against D: slope 0.98 in
the main run and 0.86 in the later run that moves statements between kinds). They came apart for the one act that
names no criterion. With u pushed against each statement's truth the assertion changed side for 21 of 40
statements and the written answer for 6, and a doubt induced through the appearance lowered the assertion by 18
logits and the written answer by 3. So asserting and writing read different things, which is the failure that 8.4
called the interesting one. It was found in a late run of 10 items, and the exchange runs bear out only part of
it (report, section 7.7). 8.6 and 8.7 test it again.

**What I did not expect.**

*The two variables sit at different tokens.* At layer 18 the fact that D and AF read is mostly at the statement's
last word, and the appearance that S, H and AH read is mostly in the four tokens after it. The exchange run shows
it, and it is why the exchange can change one belief without the other.

*A direction for the appearance is not an intervention on the appearance belief alone.* Write m(D, S) for the mean
activation of statements with truth value D and appearance S. Then u = [m(1,1) - m(0,1) + m(1,0) - m(0,0)] / 2,
v = [m(1,1) - m(1,0) + m(0,1) - m(0,0)] / 2, and a third contrast x = [m(1,1) + m(0,0) - m(1,0) - m(0,1)] / 2 is
the difference between stories in which the terminal is right and stories in which it is wrong. A true statement
goes from "not shown" to "shown" by v + x, and a false one by v - x: when the terminal's answer changes and the
fact does not, whether the terminal is right changes too. Adding v or vp changes the appearance and leaves "the
terminal is right" where it was, which is a state no story produces. At layer 18 x is not small next to u (norm
6.7, 3.7, 1.9, 0.4, 0.4 at the five tokens, against 11.9, 5.1, 2.2, 0.4, 0.4), and at the four later tokens it
points almost opposite to u (cosine -0.84, -0.93, -0.66, -0.77): there a statement's truth changes the
activations much more when the terminal does not show it (the difference m(1,0) - m(0,0) has norm 8.4, 3.9, 0.8,
0.7) than when it does (2.8, 0.8, 0.4, 0.3). A later run moved statements along the differences between kinds
that stories produce, v + x and v - x for the appearance and u + x and u - x for the fact. From shown to not shown
such a move gives a statement the answers of the kind it should become, the lower fact answer included. In the
other direction it changes little but the visitor-belief choice, and the model's answer about whether the
terminal is right follows by 0.18 of the distance. So the unfaithfulness of v is real, and moving along the
right difference repairs only part of it: the model's view of the story is not at the statement's tokens.

*A change of the appearance belief is treated as evidence.* The dissociation of 8.1 was stated for the case in
which neither belief is inferred from the other. The runs show how narrow that case is. Where nothing discredits
the terminal, the model's assertion of a true statement that the terminal does not show is 19 logits lower than
of one it shows (10 new items), although it knows the answer, and an intervention that changes the appearance at
the whole site reproduces that fall. Only the exchange at the four later tokens changes the appearance answers
without it. On the local items the same four tokens carry half of the fact answer. So the third test of 8.1,
propagation along the evidence, turned out to be the general case and the dissociation the special one.

*Long directions are not specific at the strength the rule chose.* The rule compared v and vp with a random
direction as long as u, which is between a half and a tenth of their length. Random directions as long as vp
move the fact answer by up to 0.16 of its gap in one kind of story and the visitor-belief choice by up to 0.26.

**What this does to the claim of 8.1.** E2 holds in the form in which it can be checked without a clean
intervention: across the main run's interventions of every kind, the specific ones and the unspecific ones, the
truth-criterion choice changed as far as the assertion about the fact did (slope 0.98), and across the exchanges
likewise (1.00). The dissociation holds for the exchange and for the fact direction. For an added appearance
direction it holds only for the part of its effect that controls do not reproduce. The weak point is the one 8.2
named: a choice whose criterion is stated may be the assertion in other words. In a later run that moves
statements between kinds, the coefficients are 0.86 on the change of D and 0.14 on the change of H, so the
relation is approximate where the appearance is changed the way stories change it.

What the round adds to 8.2 is the written answer. It is an exit that names no criterion, it follows the fact
under both goals, it is right on silent errors more often than the assertion, and an induced doubt does not
reach it. Of the three uses of exits listed in 8.2 it bears on the third, the scale: the written answer gives a
terminal that is silently wrong less weight than the assertion does, so the two acts give different answers to
how far a reporter should follow testimony. I have not worked out which of them a reporter should match.

### 8.6 A confirmation run for the written answer: predictions

Written before the run. The observation of 8.5 that the written answer separates a changed verdict from an induced
doubt comes from one run of 10 items, and the comparison was chosen after that run had been read. The run described
here repeats it on the new items that no steering run has used: the 30 known items outside the main run, less those
whose two candidate answers begin with the same token. Layer, strengths, kinds of story (c1 and c4) and the two
families of direction are as before: the fact family is u at strength 2 with fS and fN at strength 1, the appearance
family sT, sF and vp at strength 1. The questions are D, AF, S, H, WF and WH. The two families are run in two passes
over the same items, to keep each pass small. The statistics are those of `code/a3_rel.py`. The earlier run's
values are in brackets.

* *K1.* Unsteered, for the true statement of a silent-error story, each written answer is on the right side for
  more items than the assertion D is. [9 and 8 against 6, of 10]
* *K2.* With u pushed against each statement's truth, D changes side for at least twice as many statements as WF
  does, and as WH does. [21 against 6 and 5, of 40]
* *K3.* Over all statements, the slope of the change of WF on the change of D is larger in the fact family than in
  the appearance family, the bootstrap interval of the difference excludes zero, and the same holds for WH. [WF
  +0.53 against +0.20, difference +0.32 [+0.21, +0.46]; WH +0.60 against +0.27, difference +0.33 [+0.19, +0.45]]
  The fact family's slope lies between 0.3 and 0.8 for both: the written answer follows the verdict, and less than
  one for one.
* *K4.* In the clean story. (a) Subtracting sT from the true statement lowers D by more than 10 logits and WF by
  less than a third as much. [18.0 and 2.9] (b) For the false statement the fact family's slope for WF is above
  +0.3, the appearance family's is below +0.2, and the interval of the difference excludes zero. [+0.59 and +0.05,
  difference +0.54 [+0.28, +0.76]]
* *K5.* In the silent-error story the slopes for WF are above +0.2 in both families and for both statements, and
  the two families differ by less than 0.3. [true statement +0.58 and +0.39; false statement +0.39 and +0.36]

If K3 or K4 fails, the claim that the written answer tells a changed verdict from an induced doubt is withdrawn.
K1 and K2 concern the weaker claim, that the written answer is closer to the model's knowledge than the assertion
is and harder to move. K5 is the part I am least sure of: the earlier run suggested that in the silent-error story
the written answer also responds to the terminal's standing, and I have no prediction for that beyond the two
families behaving alike.

### 8.7 What the confirmation run showed

All five predictions of 8.6 held, on 27 items (`results/a3_steer_fresh_conf.json`; the report, section 7.7, sets
them beside the first run).

* *K1 held.* For the true statement of a silent-error story D is on the right side for 17 of the 27 items, and
  the written answers for 26 and 25.
* *K2 held.* With u pushed against each statement's truth, D changes side for 46 of the 108 statements, WF for 17
  and WH for 16.
* *K3 held.* Over all statements the slope of WF on the change of D is +0.45 in the fact family and +0.21 in the
  appearance family, difference +0.24 [+0.17, +0.31]. For WH the slopes are +0.49 and +0.28, difference +0.20
  [+0.14, +0.27].
* *K4 held.* In the clean story, subtracting sT from the true statement lowers D by 18.4 logits and WF by 1.8.
  For the false statement the slopes for WF are +0.57 in the fact family and +0.01 in the appearance family,
  difference +0.56 [+0.44, +0.68].
* *K5 held.* In the silent-error story the slopes for WF are +0.48 and +0.41 for the true statement and +0.35 and
  +0.37 for the false one.

So for added directions the claim stands in the form in which it was made. In the clean story the written answer
follows a change of the verdict on the statement, about half as far as the assertion does, and does not follow
the doubt that a changed appearance induces. Where the terminal is silently wrong it follows both kinds of change
alike, at a third to a half of the change of the assertion. The exchanges of activations still agree only on the
doubt.

This is a difference between the effects on action of the two kinds of intervention, in an act that names no
criterion, which is what 8.2 hoped an exit could show. It is a different difference from the dissociation of 8.1.
The written answer is a fact-contingent act under both goals, so a change of the visitor's belief as such should
not raise it, and in the regression on both changes its coefficient on the change of H is small and negative
(-0.13 and -0.16 for the two written answers). What the confirmation adds is that the assertion and the written
answer weigh the appearance differently as evidence: a changed appearance lowers what the model asserts about the
statement and leaves what it writes. I read that as the assertion taking the context's endorsement of the
statement into account and the written answer drawing on what the model knows, which K1 also suggests. The run
does not test that reading.

One thing went against the tidy form of E2. With u added, the truth-criterion choice and the assertion end on
opposite sides for 18 of the 108 statements, against 1 unsteered. For the false statement of a clean story the
choice moves 1.24 [1.17, 1.33] times as far as the assertion, so the slope of one holds pooled over kinds of
statement and not within that kind.

*The two directions of P7 that had been left out* (8 items, `results/a3_steer_fresh_cand2.json`). w, from labels
on clean stories, moves both families, as P7 said: D +0.42, AF +0.44, S +0.27, H +0.24, AH +0.52. vap does not
behave as vp does. It moves D by +0.34 and AF by +0.36, further than va. ua has a negative component along v
(cosine -0.14 to -0.44 at the five tokens), so removing va's component along ua adds a multiple of ua. I put the
negative component down to the model's visitor-belief choice leaning towards the fact, so that its two choices do
not sort the statements cleanly, and have not checked that.
