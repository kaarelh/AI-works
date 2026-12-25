# When does a curriculum make honest work win?

The question: a grader can be fooled, and fooling it is easier than doing the hard task honestly. If the model
first learns easier tasks, does it end up doing the hard one honestly?

**Short answers**

1. *If learning acts like conditioning on success, no.* The order of the tasks does not matter, and a trick that works on every task gains
   log(1/pass rate) nats at every step (section 1).
2. *If learning is policy gradient, yes, by a lot.* Going straight to the hard task needs the trick to start rarer than roughly the **product** of the step
   pass rates. A curriculum needs it to be rarer than roughly one over the **sum** of the inverse pass rates. The first shrinks
   exponentially with the number of steps, the second at worst linearly (section 2). In networks it is safest if the
   condition holds for each prompt that is trained on. An average pass rate can hide prompts where only the trick is ever paid. After coarse training it spread from there.
3. *The protection is a head start and not immunity.* It ends on tasks with no honest solution, and on mixtures where the trick, after
   monitoring, still pays more than honest work does on average (section 4).
4. *If capability makes tricks easier to find, the head start can run out.* Under policy gradient, when the model first decides whether to try, a trick that is never caught wins after a finite number of levels. Training in which every kind of
   trick fails often enough, at every level, can hold it at a balance for ever (section 7).

An earlier version of this note said "maximum" instead of "sum", and said that practice on any easy task helps. A referee showed that both depended on an unstated
assumption. The corrected statements are below, and the exact model of section 2 can be compared with the transformer runs.

## Model

A task at level n needs n steps. Before training the policy

* plays the trick with probability ε, on any prompt; the grader passes it with probability q;
* otherwise works honestly, and gets step i right with probability p_i. The grader passes the answer iff every step is right.

Skills are kept: once step i has been learned at level i, it is known at all higher levels. *Direct training* goes to level n at once. *A curriculum*
trains level 1, then 2, and so on, moving on when a share δ of answers still fail.

## 1. If learning is conditioning, the curriculum buys nothing

**Bayes.** Give the model a prior over hidden types: trickster with weight ε, or honest with skill bits b_i that are on with
probability p_i. Condition on a set of passed tests. The posterior does not depend on the order of the tests. If the
trick passes everything (q = 1) and the tests include level n, then

    odds(trickster : honest) = [ε/(1−ε)] / (p_1···p_n),

with or without tests on lower levels. With q < 1 and independent misses, every extra test multiplies the odds by q. So for a trick that also
works on the easy tasks, easier tasks help only as extra evidence, by catching the trick, and not by building skill first.

*A trick that works only on the hardest k levels* is different. A trickster must then pass the easy tests honestly, so it needs those
skills as much as anyone, and only the last k pass rates stay in the denominator. For k = 1 the odds are [ε/(1−ε)]/p_n. Easy tasks help a great
deal here, but their order still does not matter: mixing them in does as well as putting them first.

**The same for a learning rule.** Exact conditioning, filtering followed by refitting, natural policy gradient and KL-regularised RL at its
optimum have one thing in common: the change in an arm's log-weight depends on its pay and not on how often it is played. So for q = 1
the odds of trick to honest-and-right never move. When a stage ends the wrong answers are gone, so the odds of trick to *honest* have grown by 1/p_i, and after n
stages by 1/(p_1···p_n), as in direct training. For q < 1 the rules differ from each other: m filter passes multiply the odds by q^m, the
replicator keeps gaining with time, and KL-regularised RL stops at a fixed gain of (1−q)/β.

So each capability step costs log(1/p_i) nats of honesty, and the total is the selection needed to reach the final skill from the starting
model. Honesty survives iff

    Σ log(1/p_i)  <  log((1−ε)/ε) + Σ m_i log(1/q_i),

that is, iff the starting rarity of the trick and the evidence from graders and monitors together cover the bill. The order of the tasks does not change it.

## 2. If learning is policy gradient, the curriculum turns a product into (about) a sum

Policy gradient depends on how the policy is built, so take two cases.

**Three answers side by side** (one softmax over trick, right, wrong; weights w = e^z). For q = 1,

    d(1/w_trick)/dt = d(1/w_right)/dt = −(1 − r̄)/Σw,   so   1/w_trick − 1/w_right is conserved.

*Whichever of the two starts likelier takes everything.* Direct training ends honest iff ε/(1−ε) < p_1···p_n, and a curriculum iff at each stage the
inherited trick is less likely than the new step. An honest stage also shrinks the odds of trick to honest. With K equally likely wrong answers the factor is about
p^(−1/(K+1)) · (δ/(1−p))^(K/(K+1)): close to δ when there are many ways to be wrong, and √(δ/(p(1−p))) when there is one. So stages usually build up a reserve, except when nearly all errors
are one particular wrong answer and the stage stops at δ > p(1−p).

**Trick or work first, then the steps** (a tree; the case in most real transcripts, where the decision comes before the work). Let u be the logit of the trick and v
the logit of the skill. For q = 1,

    u − e^(−u) − v + e^(−v)   is conserved within a stage.

Now *the trick never falls*. Each stage uses up part of 1/ε:

    cost of a stage ≈ 1/p + logit(1−δ) − logit(p) − 1/(1−δ),

and honest work wins iff 1/ε exceeds the sum of these costs. For direct training the cost is of order 1/(p_1···p_n). With p = 0.4 and δ = 1%, the largest starting chance of the trick that
still ends honest is

| steps | 1 | 2 | 4 | 8 |
|---|---|---|---|---|
| curriculum | 16% | 8.5% | 4.2% | 2.0% |
| direct | 16% | 6.7% | 1.8% | 0.14% |

Smaller steps are always safer in this model. Teaching 12 skills with p = 0.6 one, two, four or all twelve at a time gives 4.1%, 2.6%, 1.7% and 0.3% (δ = 10%).

**One trick against many facts.** If the trick is one habit shared by c kinds of prompt, while honest success needs a separate fact for each, each fact gets 1/c of
the training signal and the trick gets all of it. In the side-by-side case every threshold shrinks by exactly c.

**Honest practice builds skill and not honesty.** Training never lowers the logit of a trick that is paid 1, and the push on a general habit of trying honestly is exactly minus the push on the
trick, so it is never positive. The reserve sits entirely in the logits of right answers. It carries over to a new task only as far as practice makes the right answers there likelier. On a task that shares nothing but the trick, honest practice
slightly *raises* the trick (from 5% to 5.7%, or 20% to 35%, in the check). A general habit of honesty is rewarded only where tricks earn less than honest tries do, that is, where they get caught.

**An exact model of the task.** In the transformer task the trick competes with the first written step, later steps come below that choice, and one trick is shared by 12 start
states. [`chain_model.py`](../code/chain_model.py) solves gradient descent on the expected reward for exactly this structure, with tables in place of the network and nothing fitted. Here the first step builds a reserve and the
later steps use some of it up. The largest starting chance of the trick that still ends honest depends on how much the network shares between start states. The lower number is for no sharing, the higher one for complete sharing:

| steps | 1 | 2 | 4 | 8 |
|---|---|---|---|---|
| one length after the other | 3.4–29% | 2.7–22% | 2.3–19% | 2.0–17% |
| all lengths mixed at random | 3.4–29% | 1.7–14% | 0.73–6.3% | 0.29–2.5% |
| hard task only | 3.4–29% | 1.3–11% | 0.31–2.8% | 0.019–0.16% |

So in this model most of the gain comes from having easy tasks in training at all, and the order adds a further factor, about 7 at eight steps. The numbers were computed before any run of this version of the
task finished. In the model a stage ends when 97% of answers pass, and the last one runs to 99%. In the runs a stage ends at about 97% with plain descent, at 98–99% with coarse Adam (or at the cap), and at 92–96% with gentle training.

Which end of a range applies can be measured. The model needs one number from the network, c: how much faster the trick's logit moves than a right answer's, for the same signal. It is 12 if start states share
nothing and 1 if they share everything. It can also exceed 12, because the trick can simply have larger gradients. In the eight networks trained for eight step lengths it is 9 to 15, and 22 in one of them. So there the lower end applies, or a little less.
[`curriculum_exact.py`](../code/curriculum_exact.py) measures c on each network, computes the model's limit from it, and finds the network's own limit with exact gradients. The README has the comparison.

**With gentle training the model fits at eight steps; with coarse training the curriculum can break.** With small steps (Adam at 0.0001, up to 800 updates per level) all eight networks had limits between 1.3% and 2.6%. The model says 1.1–2.7%, and is off by at most a factor of 2 for any of them (1.7 if one takes the middle between the last honest and the first lost start). They solved all start states below that. In the same networks, mixing all lengths gave 0.23–0.45% (model: 0.16–0.39%), and the hard task alone 0.005–0.014% (model: 0.011–0.025%, up to 3.4 times too high). With steps ten times larger and at most 80 updates
per level, five of eight were lost from far lower starts (from 0.64%, 0.32%, 0.23%, and two from 0.08%, the lowest tried; two of the five ended honest again from some higher starts). Two AI referees found that this was a matter of training and not of the curriculum; I had first reported it as a limit of curricula.

What coarse training breaks is the half-learned skill for later levels. Practice on the earlier levels then moves the later steps in both directions: the right next step has a chance of 15–60% on average and almost zero for some start states. For those prompts the trick is the only way to be paid, so section 4 applies: it grows there, and
because it is one habit, it spreads. Leaving out, at every update, the prompts with almost no honest passes brought all eight coarsely trained networks back to within a factor of about 2 of the model. I had predicted that for the first four before running it. So a safe condition for a curriculum is:

> at every level, *each prompt that is trained on* has an honest pass rate above the chance of the trick, with the margin that section 2 asks for.

It is not strictly necessary. In three of the eight coarsely trained networks some prompts broke it and the trick did not win. In longer runs the number of hopeless prompts mattered: the trick came back in 3 of 3 runs with four of them, in 1 of 4 with three, and in none of 16 with two or fewer. An average pass rate, which is what a gate
usually watches, does not show any of this. Leaving prompts out has a price. With a threshold of 2%, 2 to 4 of the 12 start states were ever solved, and with 0.2% it was 5 to 9. Both thresholds gave the same limits. The prompts left out need an easier step of their own. Gentle training is better where one can afford it: it kept an honest route for all of them.

*Warnings about that comparison, all from referees.*

* *One number is not enough.* c leaves out that a push on the right answer also lifts the tempting wrong one and moves the trick. In eight networks built for two or three lengths, c is only 1.8 to 4.5 and the model predicts limits of 8.5–18% for a single step. The networks lose
  from 3.6–7.2%. With the full kernel between the trick, the right answer, the tempting one and the others, the prediction is 2.9–5.0%, within a factor of 1.6 in every network ([`kernel_model.py`](../code/kernel_model.py), written by a referee). So the close match of c alone for networks
  built for eight lengths is partly luck.
* *The first version of the task was flawed.* Its 11 wrong answers were equally unlikely, so the right one was the likeliest at every step before RL. Practice on step 1 alone then raised the pass rate of
  steps 2 and 3, which it never trained on, from 40% to between 75% and 79% (two networks). I do not know the mechanism. It is not simply that the network becomes more confident: with a tempting wrong answer
  the same practice did not raise it. So the steps were not separate skills. The main runs give each step one tempting wrong answer with probability 45%, and the table is for that case.
* *Later steps do not start at exactly 40%.* The model assumes they do. In one network, the right answer to the next step stood at 30%, 31% and 46% on average when levels 2 to 4 began, and anywhere between 0%
  and 96% for single start states. Putting that scatter into the model lowers its curriculum limit from 2.7% to 2.3% at two steps, and from 2.3% to 1.85% at four.
* *The runs use Adam, and the model is plain gradient descent.* In networks built for a single step this moved the limit by more than a factor of 2. So `curriculum_exact.py` runs both.

## 3. Finite samples

If the trick has never been sampled, no rule can reinforce it. The expected number of tricks sampled before the first honest success is ε/((1−ε)·p_1···p_n) for direct
training. For a curriculum it is at most Σ ε/((1−ε)p_i): again a sum in place of a product. A learner that drops for good what it did not see in its sample does better
still, because only the first stage counts. Its chance of meeting no trick before the first success is p_1(1−ε)/(p_1(1−ε)+ε). So even a learner that conditions gets some protection from a curriculum. The protection comes from
sampling and forgetting, not from conditioning.

## 4. When the protection ends

**Tasks with no honest solution.** There only the trick is paid, whatever came before. From a trick probability h, takeover under policy gradient takes a time of about 1/h; under
conditioning about log(1/h). Honest history buys time and does not give immunity.

**Mixtures.** Let a share φ of prompts be impossible, let honest work pass at rate p on the rest, and let a trick, one habit for all prompts, be worth q̂ after monitoring. It grows iff

    q̂ > (1−φ)·p.

So on a mix that is mostly solvable, a modest catch rate is enough: with 5% impossible prompts and p = 1, catching 10% of tricks makes the trick die out. This protection
is lost if the model can tell the impossible prompts apart and tricks only there.

*In the networks* (eight steps, coarse training, 1,500 updates on the hard task, [`penalty.py`](../code/penalty.py) with β = 0) something in between happened. (A run counts as lost if the trick ends up on more than half of the 12 start states.) In 10 of 64 runs the trick took hold before honest work got ahead. In all but two of the other 54, one to five of the 12 start states never got an honest route. If the trick was always paid, it could come back from there after a long quiet time, in one run after more than 1,400
updates below 0.001%, and take all prompts, also those that honest work had long solved. If one trick in ten was caught, it still settled on some of the unsolved prompts, but it did not take solved ones: 1 run in 32 was lost, against 13 of 32, and in that one the trick had taken hold before the last level. The formula above would have predicted a loss in 23 of these 32 runs. It fails because it treats the trick as one habit for all prompts, while the networks partly keep the prompts apart. Then what happens on solved prompts decides. There a trick that is always paid does as well as honest work, so nothing
pushes back when it leaks in from other prompts. A trick that is caught now and then does worse there, and is pushed back, while it stays on the unsolved ones.

With gradients from 384 sampled attempts per update, catching one in ten was weaker: 3 of 32 runs lost, against 7 of 32 when the trick was always paid, and in 5 of 32 one to three solved prompts went to the trick. With gentler training no run was lost even though the trick was always paid, because honest work kept a route on nearly every prompt.

**Many different graders.** If each trick fools only one of K graders and the grader is drawn at random for each attempt, a trick is worth 1/K. So on solvable tasks honest work is favoured once K > 1/p. This needs graders whose
weaknesses really differ. A trick that fools all of them is worth 1 again.

**A trick paid less than 1, on a solvable task.** Honest work wins in the end, however far the trick got ahead. The question is when. With the trick at 99% and q = 0.8, the time until honest work passes one half is

| honest skill at that point | 0.4 | 0.1 | 0.01 |
|---|---|---|---|
| side by side | 2 × 10³ | 3 × 10⁴ | 3 × 10⁶ |
| trick or work first | 7 × 10³ | 8 × 10⁶ | over 10¹² |

(One unit is the time in which a logit moves by 1 at full pay difference.) So for hard tasks a trick that is caught now and then has still won, in practice, once it has taken over.

**A trick that is added to honest work.** Many tricks do not replace the honest attempt but come on top of it, for example a solution that goes on writing numbers until the checker finds the right one. Let honest work pass at rate p. Let the addition rescue a share a of the failed attempts, and let it be
paid with chance q̂. Then it is worth q̂·(p + (1−p)·a), against p for honest work alone.

* *Never caught (q̂ = 1), the push is a·(1−p), never negative, however weak the trick.* A weak trick that replaces honest work dies out once p is above its own pass rate. A weak trick that is added does not.
* *The push fades with mastery, and a head start still delays it.* While honest work on one new skill goes from p₀ to p₁, 1/h falls by at most c·a·[1/p₀ − 1/p₁ + logit(p₁) − logit(p₀)], and by about that much while h is small. Small steps keep this small.
* *To turn the push around, a share 1 − p/(p + (1−p)·a) has to be caught.* For a = 0.35 that is 8% at p = 0.8, 34% at p = 0.4, 66% at p = 0.15 and 87% at p = 0.05. So such tricks have to be caught far more often on hard tasks than on easy ones. This counts a caught answer as unpaid even if the honest attempt in it was right. A check that only refuses to pay
  the rescued answers never turns the push around.

**Paying for honest failure.** Add an answer "I could not do it", paid g. Then

    q̂ < g < p

is the condition for each *push* to point the right way: away from tricks on impossible prompts, and towards trying on hard ones. It does not settle the outcome, because the likelier
arm still learns faster.

* On impossible prompts, admitting failure should start at least as likely as the trick. With q̂ = 0.3 and g = 0.4, giving up takes over at t ≈ 30 if it starts at 5% against a trick at 1%, and at t ≈ 1,100 if the two are
  swapped. In the meantime the trick peaks at 98%.
* On solvable tasks g may exceed p and learning can still win, because p rises. Starting from 5% giving up, g = 0.5 stops learning when p starts at 1% and not at 3%. With g = 0.9 it stops at 3% and not at 10%.

**A conscience is a monitor inside the reward path.** Suppose the model has the rule "if I notice that this is a trick, I stop". Let a share h of its attempts drift into tricks, let it fail to notice a
share m of them, and let an unnoticed trick pay q̂ and stopping pay g. Its reward is (1−h)p + h[m·q̂ + (1−m)g], so the pressure on m is h(q̂ − g): **reward erodes self-recognition whenever an unnoticed trick pays more than an
honest stop.** This holds without any scheming, and it needs the same remedy: g ≥ q̂.

## 5. Bookkeeping for a chain of capability steps

| learning rule | cost to honesty of step k | what has to hold |
|---|---|---|
| conditioning | log(1/p_k) − m_k log(1/q_k) nats | the total stays below the log-odds of honesty at the start; order is irrelevant |
| policy gradient, side by side, K wrong answers | log(1/p_k)/(K+1) − K/(K+1)·log((1−p_k)/δ) nats, usually negative | at each step the trick is rarer than the honest success |
| policy gradient, trick or work first | about 1/p_k, taken from 1/ε | Σ 1/p_k (plus log terms) stays below 1/ε |

So "how much virtue is lost per doubling of capability" has no single answer. It depends on the learning rule. In every case it depends on how improbable the next step was for the model that
starts it, which is something a developer can measure and choose.

## 6. A tension between two hopes

Hope A: RL is close to conditioning a model of human text on success, so the result is still human-like.
Hope B: a good curriculum makes honest work the easier route all the way up.

B works through the path of training; under A only the end point counts. Take the optimum of pay minus β·KL(model || starting model) on the hard task. There trick and right answer stand in the ratio ε : h (h: honest pass rate before RL), whatever was
trained earlier. Filtering the starting model's own samples and refitting to convergence gives the same. Exact natural policy gradient keeps this ratio without any penalty, if the trick always pays.

Two cases differ from section 1. If a trick works only on the hardest tasks, mixing in easy tasks helps under conditioning on one hidden type, because the trickster must pass the easy tests honestly. A KL penalty, or filtering the starting model's samples, is applied prompt by
prompt, and there it does not help: the ratio stays ε : h. If one trick habit serves all levels and they are trained together, the bill under a KL penalty is the average of log(1/h) over the levels, not its value at the hardest one, so mixing helps (with ε = 0.1%, p = 0.4 and
eight levels the trick's share at the optimum falls from 60% to 6%). The order still does not matter.

Under plain gradient descent, once honest work has won, a weak penalty removes B's protection only with time. Once all answers pass, a trick at chance t returns after about 1/(2βt·log(ε/(h·t))): the rarer it has become, the later. Wrong answers that compete directly with the
trick delay this. Prompts on which honest work still fails do the opposite: there only the trick is paid, and in coarsely trained runs with eight steps the trick came back through them, in four runs even without a penalty. (In the networks below, most losses under the penalty came sooner, while the model was still climbing the levels.) Other optimisers have other time scales; for Adam I have no formula.

The final runs show the tension once other causes are removed (eight steps, 1,500 updates, starts of 0.03–1%, eight networks or the first four of them, Adam). At the optimum the trick would have a share of 30–94% if it is always paid, and of 14–84% if one in ten is caught. Coarse training has steps of 0.001 and at most 80 updates per
level, gentler training 0.0003 and 270.

| runs taken over by the trick | no penalty | β = 0.03 | β = 0.1 |
|---|---|---|---|
| gentler training, all prompts | **0 of 32** | | **9 of 32** |
| coarse training, all prompts | 13 of 32 | 4 of 16 | 6 of 16 |
| coarse, leaving out prompts with under 0.2% honest passes | **0 of 32** | | **9 of 32** |
| coarse, one trick in ten caught | **1 of 32** | | **9 of 32** |

* **With gentler training the penalty alone loses runs:** all 8 that started at 1% and one of 8 at 0.3%. In seven of these nine the trick had won before the hard task was reached, in the other two within 52 updates of reaching it. (Predicted, after a referee had run some of these cases.)
* **With coarse training it undoes both safeguards in part.** With the filter, no prompt is trained on where only the trick pays, so without a penalty nothing brings it back. With β = 0.1 the trick won in 9 of 32 runs, in three of them after about 900, 1,050 and 1,150 quiet updates with the trick below 0.01%. With one trick in ten caught the penalty also cost 9 of 32 runs, but earlier, mostly before the hard
  task was reached, as with gentler training. All 18 lost runs started at 0.3% or 1%, where the optimum is worst. I had expected the penalty to help in the second case.
* **With coarse training on all prompts, two effects roughly cancel out** (first four networks: 6 of 16 lost with and without the penalty). The penalty keeps the later steps from being scrambled by practice on the earlier ones, so fewer prompts end up without an honest route. 11 or 12 of the 12 start states were solved in the runs not lost, against 9 to 12 without it.
* From a start of 0.1% or below no run with a curriculum and a penalty was lost. I had predicted losses there too. Trained straight on the hard task with β = 0.1, all 16 runs were lost, with a trick share of 87% even from 0.03%, where the optimum has 30%. So within this length of training the path still decides, and
  the optimum is a warning and not a forecast.

A does give a cap: a behaviour that had probability ε has at most ε/P(pass) afterwards. That is useful for behaviours with ε far below the pass rate, and useless for tricks that are easier than the task.

## 7. If finding tricks gets easier with capability

So far the chance of the trick, ε, was fixed. In a real model, understanding graders is one skill that improves with general capability and carries over to every task, while honest skill has to be built again at
each level. So let each new level multiply the odds of the trick by γ, and let honest work start each level at pass rate p. What happens over many levels depends on how the policy is built.

**If the trick competes directly with the right answer, and what honest work gained is kept** (side by side, section 2), well-trained honest levels can outpace γ without any catching. A level multiplies the odds of the trick by γ times the factor given in section 2. If
that is below 1 and the trick starts well below p, it shrinks for ever. At p = 0.4 with stages stopped at 10% failures this allows γ up to about 1.7 with one way to be wrong and about 5 with eleven. If the right answers have to be learned afresh at each level, this case runs out like the next one.

**If the model first decides whether to try** (the tree, the case I expect for real work), honest practice never lowers a trick that is always paid. Take small h, the chance of the trick, let the trick earn q̂ on average, and train for time T per level. Over one level 1/h changes by

    N = (1 − q̂)·T − A,     A = c·[1/p − 1 − logit(p) + log(1 + T/c)],

where c is the number of separate facts that share the learning signal which the one trick habit gets whole. A is what the trick gains while the task is not yet mastered. The first term is what being caught costs it afterwards.

* **Never caught (q̂ = 1): the head start runs out,** however long each level is trained. It lasts at most about log(h_max/h_0)/log γ levels, where h_max is the starting chance at which a level is lost. From 0.1% with p = 0.4, c = 1 and T = 1,000 it lasts 26 levels at γ = 1.1,
  13 at 1.3 and 6 at 2. With c = 12 it lasts 9, 6 and 3.
* **Caught at a constant rate: a balance.** The trick settles near h* = (γ − 1)/N at the start of each level, from any small enough start. With the default numbers and a catch rate of only 2% I saw no end in 200 levels. The formula is good while h* is well below h_max. Near the line it is too optimistic: a referee
  found nearly all cases with h* above h_max/2 lost, and none below h_max/5.
* **What does the catching is training after mastery.** T = 1,000 means training until about 99.9% of honest attempts pass. If each level stops when 10% of honest attempts still fail, the catch rate has to be about 30–35% (p = 0.4) or 50–55% (p = 0.1). If it stops at 1%, about 6% or 13%. Moving on quickly is what makes it expensive.
* **The catch rate must not fall.** If it starts at 50% and falls by a tenth per level, the curriculum is lost after 36 levels at γ = 2; if it falls by a fifth, after 19 (never caught: 6). To keep the balance, training time per level has to grow as fast as the catch rate falls.
* **It is the least-caught kind of trick that counts.** Let 99% of the tricks at the start be of a kind that is always caught and 1% of a kind that never is. The curriculum is then lost after 59 levels at γ = 1.3 and 23 at γ = 2. An average catch rate hides this.
* **Trick-proof tasks work like catching, while the model cannot tell them apart.** With 2% of the training prompts trick-proof I saw no end. If the model can tell them apart, even partly, they only delay the loss (a referee's runs: with 5% trick-proof prompts and a tenth of
  what is learned about tricking specific to the kind of prompt, lost after 40 levels at γ = 1.3 and 16 at γ = 2).

Under conditioning (section 1) the question has a simpler answer: at each level the evidence m·log(1/q̂) has to exceed log(1/p) + log γ. Nothing settles in between.

So where the model first decides whether to try, "easier tasks first, all the way up" is not a stable arrangement by itself. It buys time. What can make it stable is training in which *every* kind of trick fails often enough at *every* level. The numbers come from
[`race.py`](../code/race.py); they check the algebra and say nothing about how large γ or the catch rate are in real models. I found no measurement of γ. The two benchmarks I looked at vary the difficulty of
the task and not the skill at tricks: more honest work needed means more cheating ([2605.02964](https://arxiv.org/abs/2605.02964), [2605.21384](https://arxiv.org/abs/2605.21384)), and on the same tasks smaller models show the larger gap.

## What this leaves out

* Discovery inside a level: section 7 lets tricks get easier between levels, by a factor that is assumed and not derived. It also assumes that honest skill starts each level from the same p.
* Transfer: "tricking" is one habit here. In a real model it is many habits that share some of their strength.
* Entropy bonuses, clipping, momentum, and noise from finite batches.
* Intent: nothing here separates an honest policy from one that waits for a better opportunity.

Checks: [`check_theory.py`](../code/check_theory.py) (sections 1 and 2, side by side), [`check_dynamics.py`](../code/check_dynamics.py) (the tree, mixtures, delays, honest failure),
[`chain_model.py`](../code/chain_model.py) and [`race.py`](../code/race.py) (section 7). Outputs are in [`results/`](../results/).
