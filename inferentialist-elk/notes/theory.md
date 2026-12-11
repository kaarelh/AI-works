# The argument

This note gives the reasoning behind the report's proposal. `../report.md` says which predictions held.

How the note relates to the experiments. Its first version was written after the first behavioural run (E1) and the
patching test (E4), and before any probe was fitted. That version had sections 2, 4 and 5 in substance, the
predictions of section 6, and the idea of section 3 in the form "the value of D is invariant under described
interventions on sensors and observers, and flips under described interventions on the object". The note was
rewritten after the experiments. The four-case table and the name "content invariance" were added then, the cost
comparison in section 4 was corrected from an inequality to an identity, the last paragraph of section 3 reports
what the experiments showed about content invariance, and section 5 was sharpened.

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
