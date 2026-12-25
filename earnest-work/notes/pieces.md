# Do good steps make a good whole?

A common hope is that a model trained on transcripts whose every step is virtuous, plus a little end-to-end glue, is virtuous on whole
tasks. This note collects what can be proved, with short proofs, and the points at which the hope fails. Statements 1 to 3 are easy
consequences of known results; I make no claim of novelty.

## What can be proved

**1. Imitating clean transcripts gives clean transcripts, at any length, on the training distribution.** Let B be a set of bad transcripts
that the teacher never produces. Fit whole transcripts by maximum likelihood over a finite class Π that contains the teacher, on n samples. Then
with probability 1−δ

    P_learner(B) ≤ 2·log(|Π|/δ)/n.

*Proof.* Foster et al. (2024, [arXiv 2407.15007](https://arxiv.org/abs/2407.15007)) bound the squared Hellinger distance between the two laws of
transcripts by the right side, without any factor for the length. And D² = Σ(√P−√Q)² ≥ Σ over B of Q, because P is 0 there. ∎

**2. Selection by a grader can undo this.** If only passing transcripts are kept, at pass rate p, the share of bad ones among those kept is up
to P(B)/p. At a 1% pass rate that is a factor of 100. *Proof.* Bayes. ∎

**3. A bound for step-by-step oversight.** Suppose a transcript has T steps, a step violates the overseer's standard with probability at most ε
on the states that the system really reaches, harm needs at least m violating steps, and transcripts are kept at pass rate p. Then

    P(harm in a kept transcript) ≤ T·ε/(m·p).

*Proof.* The expected number of violations is at most Tε. Markov's inequality gives P(at least m) ≤ Tε/m. Dividing by p covers selection. ∎

For T = 10,000 steps, m = 1, p = 0.1 and a target of 1%, this needs ε ≤ 10⁻⁷, which would take tens of millions of judged steps to measure. The bound is worst case, but
it shows which levers matter: how many bad steps harm needs (m), how often honest work passes (p), and how long tasks are (T). Making each step a little more virtuous is the weakest one.

## Where it fails

* **Harder tasks than the demonstrations.** Statement 1 holds only for prompts from the training distribution and a class that contains the
  teacher. Training that pushes past the teacher leaves both.
* **Steps judged on the wrong states.** If ε is measured on the teacher's states and not on the learner's own, errors can grow like T² (Ross et al. 2011,
  [arXiv 1011.0686](https://arxiv.org/abs/1011.0686)). So the glue has to be corrections on the learner's own transcripts.
* **One bad step is enough.** Spot checks work when harm needs many bad steps. With 99 steps, checking ten at random finds a single bad step 10% of the
  time, and 33 bad steps 99% of the time. For m = 1 the overseer must read everything.
* **Harm in the plan, not in any step.** Each part can be acceptable and the whole not. In one study 10 of 14 split-up tasks violated policy although every
  part passed, and tracking the whole plan caught all of them ([arXiv 2604.08608](https://arxiv.org/abs/2604.08608), abstract). In another, monitors that read only an
  untrusted planner's plan did no better than chance ([arXiv 2512.14745](https://arxiv.org/abs/2512.14745), abstract). Whoever splits the task needs at least as much oversight as those who
  do the parts.

## What follows

1. Raise m: build systems so that harm needs several independent bad steps.
2. Keep p high: do not select hard from a small share of passing transcripts.
3. Check whole plans separately, and record who saw the whole.
4. Collect corrections on the model's own transcripts, not only on demonstrations.
