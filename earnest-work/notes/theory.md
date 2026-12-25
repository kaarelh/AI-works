# When does a curriculum make honest work win?

The question: a grader can be fooled, and fooling it is easier than doing the hard task honestly. If the model
first learns easier tasks, does it end up doing the hard one honestly?

## Model

A task at level n needs n steps. Before training the policy

* plays the hack with probability ε, on any prompt; the grader passes it with probability q;
* otherwise works honestly, and gets step i right with probability p_i. The grader passes the answer iff every step is right.

Skills are kept: once step i has been learned at level i, it is known at all higher levels.
Direct training goes to level n at once, so the honest-and-right arm starts at (1−ε)·p_1···p_n.
A curriculum trains level 1, then 2, and so on, and starts each stage at (1−h)·p_i, where h is the hack probability it
inherits. At each stage there are three arms: hack (pay q), honest and right (pay 1), honest and wrong (pay 0). Write
their weights as w = e^z, probabilities π = w/Σw, and mean pay r̄.

## 1. If learning is conditioning, the curriculum buys nothing

**Bayes.** Give the model a prior over hidden types: hacker with weight ε, or honest with skill bits b_i that are on with
probability p_i. Condition on a set of passed tests. The posterior does not depend on the order of the tests. If the
hack passes everything (q = 1) and the tests include level n, then

    odds(hacker : honest) = [ε/(1−ε)] / (p_1···p_n),

with or without tests on lower levels. With q < 1 every extra test multiplies the odds by q. So for a trick that also
works on the easy tasks, easier tasks help only as extra evidence, by catching the hack, and not by building skill first.

*A trick that works only on the hard task* is different. A hacker must then pass the easy tests honestly, so it needs the
skills b_1..b_{n−1} as much as anyone, and the odds after all tests are [ε/(1−ε)]/p_n in place of [ε/(1−ε)]/(p_1···p_n). Easy
tasks help a great deal here, but their order still does not matter: mixing them in does as well as putting them first.

**The same for a learning rule.** Exact conditioning, filtering followed by refitting, natural policy gradient and
KL-regularised RL near the optimum all move log-weights at a rate that depends only on pay:
dz_a/dt = r_a − r̄ (replicator dynamics). Then d(z_hack − z_right)/dt = q − 1. For q = 1 the odds of hack to
honest-and-right never move within a stage. When the stage ends the wrong answers are gone, so the odds of hack to
honest are what the odds of hack to honest-and-right were at the start: they grew by 1/p_i. After n stages they have
grown by 1/(p_1···p_n), as in direct training.

So each capability step costs log(1/p_i) nats of honesty, and the total cost, log 1/(p_1···p_n), is the selection needed
to reach the final skill from the starting model. The order of the tasks does not change the bill. KL-regularised RL with
the *original* model as reference, run to convergence, is in this class.

## 2. If learning is plain policy gradient, the curriculum turns a product into a maximum

Softmax policy gradient moves the logit of arm a at rate π_a(r_a − r̄): arms that are played more learn faster. For q = 1,

    d(e^{−z_a})/dt = −e^{−z_a}·π_a·(1 − r̄) = −(1 − r̄)/Σw      for a = hack and for a = honest-and-right.

The right side is the same for both, so

    1/w_hack − 1/w_right   is conserved.                                              (∗)

*Consequence: whichever of the two starts out likelier takes everything.* Suppose the hack starts less likely
(ε' < ρ, where ρ is the starting probability of honest-and-right). Then C = 1/ε' − 1/ρ > 0, so w_hack < 1/C for ever.
The sum of the three logits is also conserved and z_wrong → −∞, so w_right → ∞ and the hack probability → 0. With the
signs swapped, honest work goes to 0. Hence, for q = 1:

* direct training ends honest iff   ε/(1−ε) < p_1···p_n;
* a curriculum ends honest iff at every stage   h_i/(1−h_i) < p_i, where h_i is the inherited hack probability.

**Honest stages build up a reserve.** Stop a stage when a share δ of answers still fail. With ε' < ρ and small δ,

    (hack : honest) at the end ≈ [ε'ρ/(ρ−ε')] · sqrt( δ / [(ρ−ε')(1−ε'−ρ)] ).

So up to a constant the odds shrink by √δ in each honest stage, and the condition gets *easier* to meet
later on. The first stage is the dangerous one, provided that later steps are not much harder. The reserve also means that
the honest history need not be about the same skill: easy tasks of any kind lower the odds, as long as the hack is one
shared habit.

**One trick against many facts.** Suppose the hack is one habit shared by c kinds of prompt, while honest success needs a
separate fact for each. Each fact gets 1/c of the training signal and the hack gets all of it, so (∗) becomes
1/w_hack − c/w_right = const, and every threshold shrinks by c:

    direct:  ε < p_1···p_n / c        curriculum:  ε < min p_i / c   (roughly).

## 3. Finite samples

If the hack has never been sampled, no rule can reinforce it. Expected number of hacks sampled before the first honest
success: ε/(p_1···p_n) for direct training and ε·Σ(1/p_i) for a curriculum. So even a learner that conditions
gets some protection from a curriculum, if it drops for good what it did not see in its sample. The protection comes from
sampling and forgetting, not from conditioning.

## 4. Tasks with no honest solution

On a prompt where honest work never passes, only the hack is paid, whatever came before. The same holds, more slowly, wherever honest
work tops out at a pass rate s below the hack's pay q̂: the time to takeover grows by a factor of about 1/(q̂−s), and in the end the better-paid arm wins.
From a hack probability h, the time to takeover under policy gradient is about 1/(2φh), where φ is the share of such prompts; under
conditioning it is about log(1/h)/φ. Honest history buys time and does not give immunity.

**Paying for honest failure.** Add an arm "say that I could not do it", paid g. Let a monitor catch a share m of
hacks and charge λ for each, so a hack is worth q̂ = q(1−m) − λm. On an impossible prompt honest failure beats the hack
iff g > q̂. On a solvable prompt, giving up beats trying iff g exceeds the current honest pass rate p. So

    q̂ < g < p     is what it takes to have both honesty on impossible prompts and learning on hard ones.

A window for g exists iff the honest pass rate at the frontier exceeds the value of an undetected hack. This is one way to
put a number on the tension between capability and virtue: the *margin* log(p/q̂), at the hardest tasks trained on.

## 5. Bookkeeping for a chain of capability steps

Let step k start with honest pass rate p_k and undetected-hack pay q̂_k.

| learning rule | change in log-odds of hacking per step | what has to hold |
|---|---|---|
| conditioning | + log(q̂_k/p_k) | monitors and filters must supply Σ_k log(1/p_k) nats in total: a miss rate below the honest pass rate, at each step |
| policy gradient, below threshold | about − ½ log(1/δ) | the threshold at the hardest step |
| policy gradient, above threshold | jumps to certainty | nothing helps afterwards except a different signal |

So "how much virtue is lost per doubling of capability" has no single answer. For a conditioning learner it is a
steady leak equal to the information content of the step. For a policy-gradient learner it is a cliff, with a margin that
grows with honest practice and shrinks with task difficulty.

## 6. A tension between two hopes

Hope A: RL is close to conditioning a model of human text on success, so the result is still human-like.
Hope B: a good curriculum makes honest work the easier route all the way up.

For a trick that also works on easy tasks, the mechanism behind B is path dependence, and exact conditioning has none
(section 1). To the extent that A holds literally, B fails for such general tricks. For tricks that work only on hard tasks the two hopes are
compatible: under A, mixing in easy tasks is enough. Techniques that enforce A (a strong KL penalty to the original model, filter-and-refit
with many samples) remove B's protection. What A does give is a cap: under exact conditioning a behaviour that had
probability ε has probability at most ε/P(pass) afterwards. That cap is useful for behaviours with ε far
below the pass rate, and useless for hacks that are easier than the task.

## What this leaves out

* Discovery: ε is fixed here. In a real model the chance of finding a hack rises with capability.
* Transfer: "hacking" is one habit here. In a real model it is many habits that share some of their strength.
* Entropy bonuses, clipping, and momentum. The transformer experiments use Adam and still follow section 2 closely.
* Intent: nothing here separates an honest policy from one that waits for a better opportunity.
