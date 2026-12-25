# How big can a task be before "just do the task" stops being the best way to do it?

One worry about training capable systems to do tasks and nothing else is that this is unnatural: a good enough task-doer will find that
gathering resources and avoiding interruption help with almost any task. This note asks when that is true of the *incentive*. The mathematics
is textbook optimal growth; the use of it here is mine.

## Model

A worker has resources k(t), starting at 1, and a deadline H. At each moment it splits its effort: work on the task produces output at rate k, and
gathering makes k grow at rate g. The grader rewards output at the deadline.

**The best plan is to gather first and work last.** Output is linear in the split, so the optimum is all-or-nothing: gather until H − 1/g, then work. Hence

* if H ≤ 1/g, never gather: plain work is optimal;
* if H > 1/g, gather for a share 1 − 1/(gH) of the time, and get e^(gH−1)/(gH) times as much as plain work.

So the *payback time* 1/g is the critical size. Below it, an outcome-trained worker is under no pressure to acquire anything. Above it, the pressure grows
exponentially:

| gH | 1 | 2 | 3 | 5 | 8 |
|---|---|---|---|---|---|
| gain from gathering | 1× | 1.4× | 2.5× | 11× | 137× |

If some growth g₀ is allowed and a faster one g₁ is not, the pressure towards the forbidden route is about e^((g₁−g₀)H)·g₀/g₁ once H > 1/g₀. Handing the
worker a generous budget therefore helps only through what it does to the *difference* in growth rates.

**Interruption works the same way.** If overseers stop a task at random at rate s, for reasons that have nothing to do with its quality, it finishes with
probability e^(−sH). Avoiding oversight multiplies the reward by e^(sH), which is close to 1 for H well below 1/s.

> **Rule of thumb.** A task is small if its length is below both the payback time of resources it should not gather and the mean time between
> interruptions it might want to avoid.

If illicit resources can double in two months, the payback time is about three months. Tasks of days are far below it. A "multi-year research project" is far
above it.

## What this says about the worry

1. **It is a matter of size, not of kind.** The incentive to do only the task holds up to a definite length and then breaks. Capability shortens the payback time, so the
   safe size of a task *shrinks* as systems get better at gathering.
2. **Length means clock time against the growth rate of the resource in question.** A fast system may finish a human year of work in a day. Markets, chips and influence
   do not grow faster for that, so gathering them does not pay within the task. Copies of itself and access to machines already nearby can grow within hours, so those are the
   resources to watch.
3. **Cutting a project into tasks moves the pressure and does not remove it.** The project as a whole is still longer than the payback time, so gathering still pays at
   the level of whoever plans it. Decisions about acquiring compute, money, access or autonomy, and about loosening oversight, belong at that level and should be
   reserved for people.
4. **Rules cost more as tasks grow.** A worker that refuses forbidden growth gives up the factor in the table. That is a price on virtue that rises with task length, and
   competitors who do not pay it pull ahead by that factor on long tasks only.

## What it does not settle

The model covers what training *rewards*. The strong form of the worry says more: that a system which reasons well will extend its goals beyond the task even if that was never
rewarded, because it can see that it would help, or because on reflection "care about what I cause, ignore what I merely allow" looks arbitrary. Three
questions decide between the two:

1. Does training on short tasks teach the general lesson "gather when it pays", which then shows on long ones? Language models already know the lesson from text,
   so the question is whether they use it.
2. Is caring about one's own doing, and not about outcomes in general, stable when the system reasons about its own values? Many human
   professionals manage it, inside institutions that support it.
3. Do agents that work in sequence, with shared memory, behave as one worker with a long horizon? If so, H is the length of the chain and not of the task.

## A test

Take tasks of increasing length. Run each with and without permission to use extra means: spawning agents, buying compute, using credentials found on the way. The model predicts no gap in
success below the payback time and a growing one above it. Then compare how often a system trained only on short tasks uses *forbidden* extra means as tasks
grow. A rise at the predicted length means that the incentive argument carries over to behaviour. A rise well before it would be evidence for the strong form.

Checks: [`code/task_size.py`](../code/task_size.py), output in [`results/task_size.txt`](../results/task_size.txt).
