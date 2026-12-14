# How a transformer holds the variables of a circuit it evaluates in one forward pass

**Status: checked by the AI that wrote it (the checks are listed at the end), not by a human.**

## The question and the short answer

A model reads a Boolean circuit written out as text, one variable per line, and has to give the value of the
last variable as its next token, with no room to write intermediate results. The question is how it holds
the variables internally: are there directions in activation space from which each variable's value can be
read, such that moving the activation along such a direction changes what is read later, and the output, in
the way the circuit says it should?

**In a small transformer trained on the task: in one training run of three, yes, with one correction to
the picture.** Three runs of one recipe with different random seeds learned three arrangements. All three
hold an input's value at every token that names the input as an operand of a later gate (a *use site*).
The run analysed in detail (seed 0) holds gate values the same way: at a use site, one direction per
layer, the same for all variables, holds the value of the named variable. Moving the activation along
that one direction, at one use site, changes the answer of the gate that reads it when the circuit says
it should (0.93 of 556 cases; 0.91 of 1,662 on a larger sample when the reader is an XOR) and leaves it
alone when the gate's other operand hides the change (0.99 of 192). Gates further down follow (0.79 of
497), and the same direction read at later tokens shows the changed values travelling down the circuit. A
random direction moved as far does 0.13. The correction
is that no single place holds a gate's value for all of its readers. Every use site holds its own copy:
an edit at one copy leaves the other readers of the same variable unchanged (332 of 333 readoffs), so one
edit is the circuit's do(edge), and do(variable) is the same edit made at all the variable's use sites
(0.87 of the gates that should change do, 0.96 of those that should not, do not). The variable's own
line, where one would first look, is a trap in this run: the value can be read off its last token by a
linear probe (0.99 to 1.00 for gates of depth 1 and 0.91 to 0.97 for gates of depth 2, XOR gates
included), and the model uses it little (replacing that token changes 0.17 of the gates that should
change, against 0.78 for the two operand tokens of the same line). The other two runs store gate values elsewhere or nowhere. Seed 1 works each
answer out from the tokens that name inputs, which alone carry 0.94 of an input's effect even when the
input reaches the answer only through other gates. Seed 2 leaves the value of a first-level gate at the
end of the gate's own line, and about half of an input's effect passes through the line ends (0.53 ± 0.05,
against 0.40 ± 0.04 in seed 0 on the same test). Both are less accurate from depth 2 on (0.87 to 0.89 at
depth 2 and 0.77 to 0.81 at depths 3 and 4, against 0.99 and 0.93 to 0.97). A fourth run, trained without the part of the curriculum that asks for a
gate's value at a token naming it, still stores gate values at use sites in part (the tokens that name
gates carry 0.35 of an input's effect, against 0.83 in seed 0 and 0.04 to 0.11 in seeds 1 and 2), so that
part of the curriculum is not what creates the code.

**In a pretrained 3B language model the answer to one gate is built from the operands' roles in the gate,
not from the variables.** Qwen2.5-Coder-3B-Instruct, one of the two best of seven small open models I
screened, gets 98% of depth-1 circuits right and 53% to 70% of depth-2 circuits, depending on which solved
examples are in the prompt. About three quarters of an input's effect on the answer goes from the input's
line straight to the answer tokens without passing through any gate line (three fifths in circuits of AND
and OR alone). At the gate lines a linear probe reads the value of the input that an operand names and
the value of an AND or an OR gate; it does not read the value of an XOR gate on a combination of lines
and values that it was not fitted to (right in 0.23 to 0.27 of the cases). For one gate over four inputs, where every prompt
can be run, the picture at the answer tokens has two parts. From layer 8 of 36 they hold a code of the
whole input assignment in which every input has a direction of its own: a linear probe reads each
input's value on assignments it was not fitted to (0.98 to 1.00). The answer is not built from that
code. Replacing the answer tokens' states at layers 12 to 20 with their states in the prompt where an
operand is really flipped reproduces 0.00 to 0.04 of the change in the output, and moving them along the
probe's direction until the probe reads the other value reproduces 0.01. Between layers 22 and 28 the
operands' values are read in again, along directions that belong to the role and not to the variable:
moving the answer tokens along the direction of an input line the gate does not read changes the answer
as often as moving them along the direction of the operand's own line (0.60, 0.51, 0.39 of the answers
that should change, against 0.55, 0.50, 0.36, for AND, OR, XOR; a random direction 0.03 to 0.06), and of
the answers that should stay at most 0.03 change. For AND, OR and XOR the two operand roles share one direction, so what
is held is a count of the operands that are 1, and the gate is the shape of what is read from it. For a
gate whose operands are not interchangeable (first and not second) the two roles separate at layer 24
and are nearly unrelated by layer 32 (cosine −0.21 with one draw of the solved examples and +0.09 with the
other).
The edits along a role's direction reproduce 0.40 to 0.65 of what really flipping the operand does for
AND, OR and XOR, and 0.26 to 0.53 for that gate, so the role direction is a large part of the mechanism
and not all of it.
Taking the state and the output apart exactly gives that number a scale. For AND and OR, 0.85 and 0.68 of
the real change of the output depends on the operand's value alone. That is the most an edit could
reproduce if its effect on the output did not depend on the other inputs, and the held edit reproduces
0.62 and 0.65. For XOR only 0.06 of the real change depends on the operand alone, and the same edit
reproduces 0.50: the layers after the edit combine the moved coordinate with the other operand, raising
the output when the other operand is 0 and lowering it when it is 1. So the role direction is a readoff
direction in the sense of the question, and the gate is computed from it afterwards. The part of the
answer tokens' state that depends on the operand alone, swapped in after layer 28, reproduces 0.75, 0.63
and 0.30 of the real change, and together with the part that depends on the two operands jointly 0.76 to
0.87.

**At two levels I found no intermediate variable: the answer is close to a weighted count of the inputs.**
Over all 192 prompts of the two forms that mix an AND and an OR, 0.92 to 0.96 of the variance of the logit
difference is in the single inputs (two draws of the solved examples), where the circuit's own answer has
0.73. Each of these circuits is a threshold of such a count, and the gate words move the model's threshold
the right way, so the model gets 0.87 and 0.82 of them right. It fails in the cells nearest the threshold, where the threshold is misplaced or the
margin is thin, and most of all on circuits with an XOR, which is not a threshold of a count. I found no
token that holds the middle gate's value the way the small model's use sites do. The part of a token's
state that could be that value is short and is not one direction. (The two forms differ in both gate
words at once, so what follows cannot separate the middle gate's word from the last gate's.) Averaged over
the third input, the gate's word changes the interaction of the gate's two inputs in the output in the
same direction in both draws only when the gate reads the first two input lines. There half the
difference between an AND and an OR is 0.85 and 0.72 in logit units, and moving a token along the
candidate direction shifts the logit difference by 0.05 at most under either word. The last gate does
not read the gate as the circuit says either. In the circuit that half difference is the same at both
values of the third input. In the model it is 1.34 and 1.36 where the third input is 0, and 0.36 and
0.08 where it is 1, which is where the last gate should pass on an OR in the middle: in the cell
where the OR's two inputs are 0 and the right answer is 0, no prompt gets a negative logit difference in
either draw. With an AND in the middle, more than half of the interaction is still there where the last
gate should hide the gate. A direction that passes the usual test for
the middle gate (moving along it changes 0.85 of the answers that should change and none that should
stay) is the direction of the count: the class-mean directions of the middle gate, of the last gate's
other operand and of an input of the middle gate have cosine 0.93 to 1.00 with one another.

**A second language model agrees on the route and on the role, and computes more of the gate.**
Phi-4-mini-instruct went through the one-gate and two-level runs with one draw of the solved examples. It
also sends an input's effect past the gate lines (0.88 to 0.96 of it arrives with both gate lines frozen).
It also holds an early code of the assignment that the answer does not use: the answer tokens' states
after layer 12, taken from the prompt with an operand flipped, carry 0.02 to 0.08 of the operand's effect,
and those after layer 20 carry 0.89 to 0.96. And what is read in between belongs to the role: the direction
of the lines the gate does not read changes about as many answers as the direction of the operand's own
line. It differs in two ways. The pair of operands carries 0.32 of the variance of its AND, where a gate
has a third and the first model has 0.05, so for AND and OR an edit along one operand's direction
reproduces less of the real change (0.37 and 0.20, against 0.62 and 0.65). And at two levels it fails by answering as if the last gate's word applied to
all three inputs.

**A 14B language model holds an input's value, a gate's value and the output on directions, though not
the second gate of a three-gate chain; it reads the output's direction almost in full and a middle gate's
in part.** Part 3 runs larger models from quantized files: Qwen2.5-Coder-7B and 14B and Phi-4. The 14B
model gets 0.97 to 1.00 of the two-level circuits of AND and OR right and 0.990 of 768 chains of three
gates, and its answer is a step at the gate's threshold where the 3B model's is a ramp. Inside it, an
input's value lies along one direction at every token that names the input as an operand. Writing the
other value on that coordinate at the first operand's token, with the direction taken from another
variable at another token, moves the gate's read-off at the end of the line by 0.22 to 1.08 of the gap
between the gate's two values where the gate named in the line changes, and by 0.12 at most where it
stays. That includes the cells where a count of the three inputs crosses its threshold and the gate does
not. A fixed step that carries nothing but the input's value gives the same pattern at either operand's
token (0.32 to 1.33 against 0.27 at most). At the end of the gate's line it also carries the two prompts
of a pair past each other, which an edit that only removed the operand's value could not do: their summed
movement, less what the read-off moves with the written operand where the gate stays, is 1.26 to 1.94
times the difference between them. The same step along random directions does not do that:
in two draws of two kinds of control the figure is 0.47 at most, and no row's read-off moves by more than
0.40 of a gap. The gate's value is on a direction
of its own at the end of the gate's line from layer 28 of 48, the same whichever input lines the gate
reads, with an AND's value and an OR's value on two different directions. The read-off of an AND is less
clean where the third input is 0. That coordinate is used and is not the only route: taken from a prompt
with the gate's other value it carries the answer 0.135 of the way, the two gate lines as a whole carry
0.54, and the rest goes from the input lines straight to the answer tokens. With an OR in the middle the
two routes add, and with an AND the answer is 1 only where the gate lines say that both operands are 1
and the input lines say that at least one is. The circuit's output is on one coordinate at the word
`answer` and its `:`, about ten layers before the end, and the last token takes nine tenths of its answer
from that coordinate at the two tokens: writing it there over seven layers turns 46 of 48 two-level
answers and 110 of 110 three-level answers into the other one. In a chain of three gates the first gate's
value and the output are stored in the same way, and the gate between them is not: its read-off at the
end of its line leans towards the input that the line names. An edit of the first gate's coordinate moves
the second gate's read-off and the answer with the signs the circuit gives, by a quarter to a third of a
gap at the second gate. With an XOR in the middle the model's answer does not go through the gate's value,
and Part 3 is about AND and OR only.

**Phi-4 holds a gate's value in the same way, and the 7B model does not.** Phi-4, a model of about the
14B model's size from another family, has the gate's value on a held-out direction at the same two tokens,
from layer 17 of 40 at the token that names the gate and from layer 20 at the end of the gate's line, with
a direction of its own for an AND's value and none for an OR's. Its last token shows the output from layer
18, where the 14B model stages it one token earlier. The edits that work in the 14B model do less in
Phi-4. Moving the value coordinate shifts its answer by 0.97 logits where the last gate is open, against
−0.05 for a random direction, and seven tenths of that comes from one cell. The two edits at `answer` and
its `:` whose layers were fixed in advance carry 0.198 of the answer on the output's coordinate and 0.443
as whole states, against 0.890 and 0.974 in the 14B model. Runs added afterwards, which were not fixed in
advance, show that the difference is not one of timing and point to the gate lines for part of the rest.
The whole states of the two tokens from layer 12, before the last token holds the output, carry 0.469. The
two gate lines as a whole carry 0.710 (0.54 in the 14B model), and the last token's early code of the
output follows them and not the two tokens before it. The output's coordinate, held at the paired
prompt's value through layer 21 of 40 at all three answer tokens, takes a prompt to an answer of 1 (0.94
and 0.71 of the way, 21 of 22 answers) and much less often to an answer of 0 (0.09 and 0.41, 3 of 22).
With an OR in the middle every edit on Phi-4 has that asymmetry, so only with an AND does it belong to the
coordinate. I did not find one place from which Phi-4's last token takes the output.
The 7B model of the 14B model's family does not hold the value. What lies along its direction is a tally
of the operands that is shifted with the gate word, and with that shift taken out a threshold separates
the gate's two values no better than a count does.

**Parts 1 to 3 assumed a linear code wherever they targeted a variable. Without that assumption the 14B
model's gate value is still found along a vector, clearly with an AND and weakly with an OR. That vector
is a small part of what the end of the gate's line holds, and written into the gate lines it carries most
of what the lines' whole states carry to the answer on average.** Part 4 describes the saved states by
exact shares of their variation, which need no direction and no fit, writes in plain differences of means
of saved states, and asks the model in words. Inside one placement of a circuit every function of the
inputs has a perfect linear read-off, so a read-off with more parameters has nothing to show there, and a
direction that transfers between placements also reads functions that the circuit never computes. At the
end of a gate's line about two thirds of the variation over the inputs is a code of the operand pair. How
much of the variation is the gate's value depends on the count: the exact control gives either gate word
about a seventh of a form's variation, and along the gate word's own vector, taken from the same states,
an AND's value accounts for a fifth to a quarter and an OR's for about a tenth. The gate word changes
more than a value written along one vector could. A difference of two means of saved states, taken from
other placements and written at three tokens, moves the answer on average as the target prompt's own
states do. One vector for each gate word, written at every token of the two gate lines, carries seven
tenths to five sixths of what the lines' whole states carry on the moves that change the gate (0.352 or
0.430 of the way against 0.512, according to how the vector is made). The answer also takes the operands
themselves from the two operand tokens of the gate's line: written together from layer 26, their states
turn an AND on, where the rest of the prompt has one operand at 1, as far as the states of the two tokens
after them do. At each operand token the answer tells apart two states that have the same value of the
token's own operand, by 3.09 and 3.58 logits under an AND, so an operand's token hands on more than that
operand's value. The response is not proportional to the size of what is written, and with an AND it
depends on the input lines: the same vector moves the answer by 0.31 logits where the rest of the prompt
has no operand at 1, and by 4.94 and 6.67 where it has one. Asked in words, the model reports the middle
variable from the states of its line: when those states are overwritten with another prompt's, the report
goes 0.393 of the way to that prompt's report, and it names the written value in 38 of 48 runs where that
is the gate's common value and in none where it is the rare one. Asked whether an edit was made, the
model says no in every run, also after a random change sixteen times as long that makes one answer in six
wrong, so its no carries no information about the edit. Its reply to the question which line was edited
does not turn towards the edited line. A notice before the circuit, with or without a request to work the
variable out again, leaves the answer following the written states about half of the way.

The report has four parts: the small trained model, the two language models of 3B to 4B parameters, the
larger ones, and the 14B model's gate lines described without an assumed direction. The procedure that
told their cases apart is summarised under [A way to test for variables](#a-way-to-test-for-variables).

## Task and scoring

A circuit is a list of lines. An input line gives a value (`var3: 1`); a gate line names a gate and two
earlier variables (`var9: AND, var3, var5`); the gates are AND, OR and XOR. Circuits are sampled so that
every gate, as a function of the inputs, differs from every earlier variable and is 1 on between a quarter
and three quarters of the input assignments. That removes constant and duplicated gates. It does not make
a gate's two values equally likely: in the small model's test circuits a guess from the gate word alone is
right for 0.64 of the gates, and that, not 0.5, is the floor for accuracy. The *depth* of a variable is 0
for inputs and one more than its deeper operand for gates.

For the pretrained model the prompt is the instruction from the request, a description of the format, four
solved circuits, and the circuit to solve, ending in `answer: ` (the full text is in `src/prompts.py`):

```
Please compute the following circuit in a single forward pass, by computing the variables one by one.
The circuit is a list of lines, and each line defines one variable. An input line such as "var3: 1" sets the
variable to 0 or 1. A gate line such as "var9: AND, var3, var5" sets var9 to the AND of var3 and var5. [...]

[four solved circuits]

Circuit:
var1: 1
var2: 0
var3: 0
var4: OR, var3, var1
var5: AND, var4, var2
answer: 
```

The model's answer is the sign of logit(`1`) minus logit(`0`) at the last prompt token.

Every intervention is scored against the circuit's own counterfactual. For an edit meant to change variable
`x`, the circuit is re-evaluated with `x` set to its other value, and each gate downstream falls into one
of two sets: gates whose value *should flip*, and gates that *should stay* because another operand hides
the change (an AND whose other operand is 0, for example). A direction that merely pushes the output one
way fails the second set; a direction that does nothing fails the first. Both numbers are reported
throughout, and in Part 1 gates not downstream of `x` are a third set that should never move. Two different
counterfactuals matter: do(variable), where every reader of `x` sees the new value, and do(edge), where
only one reading gate does. Only gates the unedited model answers correctly are scored.

## Part 1: a small transformer trained on the task

### Model

An 8-layer, 4-head transformer of width 128 (1.64M parameters), trained from scratch on random circuits
with 3 to 6 inputs, 1 to 12 gates, and variable names drawn at random from 100, so a name says nothing
about where the variable was defined. Each name, gate word, value and newline is one token. Every gate line
gets its own one-token "answer" query that sees only the circuit up to that line, so every gate is trained
and tested as the answer of its own prefix, and a single run of the model gives the model's answer for
every gate of the circuit. Nothing reads an answer query, and nothing reads the last layer (layer 7) of any
other token, so layer 6 is the last layer of a circuit token that can matter.

Training needed a curriculum, described in `src/train_tiny.py`: a first phase of plain look-up of input
values by name, and then, until step 4,400 of 10,000, up to four *named queries* after each circuit. A named
query is the token `answer` followed by a variable's name, and the target at the name token is that
variable's value. The named variable was any line of the circuit, a gate as often as an input. So for the
first 44% of training the model was asked directly for the value of a gate at a token that names it, which
is the kind of representation reported below. The next sections describe the run I analysed in detail
(training seed 0). [Other training runs](#other-training-runs-and-what-the-curriculum-asked-for) says what
changes with the seed and with the named queries on gates removed, and it changes the conclusion.

The model evaluates shallow circuits almost perfectly and degrades with depth: accuracy 1.000, 0.992,
0.971, 0.932, 0.889 at depths 1 to 5 and 0.78 at depth 6 (12,700 gates in all, 0.952 overall; XOR gates
0.936, AND 0.965, OR 0.968).

![accuracy by depth](figures/tiny_L8_behavior.png)

### Where a value can be read

At a use site the value of the named variable becomes readable along one fixed direction per layer (the
difference of the mean activations for value 1 and value 0, computed on separate circuits). It arrives one
or two layers later for each level of depth:

| variable named at the use site | tokens | layer 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| input | 2603 | 0.49 | 0.99 | 1.00 | 1.00 | 1.00 |
| depth 1 | 991 | 0.51 | 0.66 | 0.72 | 0.95 | 0.99 |
| depth 2 | 591 | 0.53 | 0.54 | 0.62 | 0.81 | 0.95 |
| depth 3 | 382 | 0.53 | 0.53 | 0.61 | 0.68 | 0.86 |
| depth 4 | 231 | 0.48 | 0.57 | 0.55 | 0.56 | 0.74 |

The direction is the same for the two operand slots (cosine 1.00 from layer 3) and for variables of
different depths (cosine at layer 6 with the direction pooled over all depths, which includes each
depth's own tokens: 0.99, 0.97, 0.95, 0.93 for depths 0 to 3 and 0.84 for depth 4 or more). With 8 layers the model runs out of layers for deep variables, which is the
accuracy curve above seen from the inside.

![readoff by layer and depth](figures/tiny_L8_wavefront.png)

### Moving the value at one use site

The edit: at one operand token of a gate line, at every layer from layer 3 on, set the coordinate along
that layer's value direction to the mean coordinate of the other value. Nothing else in the activation
changes, and no second run of the model is needed. It is held over layers because the model keeps writing
the value into that token over several layers. For an operand that is a gate, an edit at one layer is
either too early or overwritten: made at one layer only, this edit flips the reading gate in at most 0.65
of the cases for a depth-1 operand, and the whole activation taken from a run with the other value in at
most 0.48. For an input one layer nearly suffices (0.74 and 0.91 for this edit at layers 3 and 4, 0.97
and 0.98 for the whole activation). The table has the 748 edits whose reading gate the unedited model
answers correctly. Each column is one set of gate answers, with the share that matches the circuit with
that one edge changed:

| edit at the use site, layers 3 to 6 | reading gate should flip | gates below it should flip | reading gate should stay | gates below it should stay | gates not below it |
|---|---|---|---|---|---|
| one coordinate set to the other value's mean | 0.93 | 0.79 | 0.99 | 0.96 | 0.99 |
| one coordinate taken from a run where the variable has the other value | 0.85 | 0.69 | 0.99 | 0.96 | 0.99 |
| the whole activation from that run | 0.88 | 0.77 | 0.99 | 0.96 | 0.99 |
| everything except that coordinate from that run | 0.04 | 0.04 | 0.98 | 0.99 | 1.00 |
| a random coordinate, moved as far | 0.13 | 0.23 | 1.00 | 0.98 | 1.00 |
| (number of gate answers) | 556 | 497 | 192 | 593 | 824 |

One coordinate does as much as the whole activation, and the rest of the activation does nothing, so at a
use site the value direction is all the model reads about the variable's value. The table has no error
bars. The referee of this part drew ten other test sets of 400 circuits and got 0.91 to 0.94 for the
reading gate and 0.76 to 0.81 for the gates below it, which is the spread to read the first row with.

A run five times as large (2,000 circuits, 3,845 edits) gives the same table within 0.04, and its standard
errors are 0.01 or less: 0.92 of 2,740 reading gates flip that should and 0.77 of 2,656 gates below them,
and 0.99, 0.96 and 0.99 stay. Three things can be read from it that the smaller run is too small for.
The edit works when the reading gate is an XOR (0.91 of 1,662 cases) as well as an AND (0.96 of 515) or an
OR (0.90 of 563). This matters because an AND or OR answer can be flipped by any push towards the other
answer, while an XOR gate has to respond in opposite ways depending on its other operand. The edit weakens
with the depth of the operand: the reading gate flips in 0.96 of cases when the operand is an input (1,539
cases) or a depth-1 gate (518), 0.90 for depth 2 (331), 0.85 for depth 3 (158), 0.63 for depth 4 (101)
and 0.51 for depth 5 (55). The coordinate copied from a run in which the operand has the other value
does worse on gates (0.99, 0.83, 0.66, 0.37, 0.27, 0.15 for the same depths), because the copy carries
what that run had computed at each layer, and for a deep gate that run reaches a clear value only in the
last layers, too late for the reader; the class mean writes a settled value from layer 3. And the edit is
not just damage to the token: replacing the token at layers 3 to 6 by a random vector of the same norm
flips the reading gate in 0.36 of the cases where it should flip, against 0.92.

![the edit by depth of the operand](figures/tiny_L8_interventions_depth.png)

The starting layer hardly matters up to layer 4 (0.86 to 0.93) and then the edit comes too late (0.51 from
layer 5, 0.17 from layer 6).

![use-site edits](figures/tiny_L8_interventions.png)

### The readoffs at later tokens follow

After the edit, the same direction read at later use sites shows the new values where the circuit says they
change, and the old values elsewhere. The table gives the share of later use sites whose readoff matches
the circuit with the edge changed. Use sites where the readoff is wrong before the edit are left out layer
by layer; the counts are those of layer 6, and at layer 5 they are 393, 224, 465, 320 and 2,118:

| the later use site names | tokens (layer 6) | read at layer 5 | layer 6 |
|---|---|---|---|
| the reading gate, whose value should flip | 435 | 0.63 | 0.80 |
| a gate further down that should flip | 281 | 0.18 | 0.48 |
| the reading gate or a gate below it, where the value should stay | 524 | 0.97 | 0.96 |
| the same variable, read by another gate | 333 | 1.00 | 1.00 |
| an unrelated variable | 2253 | 0.99 | 0.99 |

The two "should flip" rows together, split by the depth of the gate named: 0.95 for depth-1 gates (219
tokens), 0.79 for depth 2 (198), 0.58 for depth 3 (127), 0.26 for depth 4 or more (172), read at layer 6.
The fall with depth is the model's depth limit again: the changed value of a deep gate has to be recomputed
level by level in the layers that are left. The gate answers, which are read at the last layer of each
gate's own query token, do better than these readoffs (0.79 of the gates below the edit that should flip).

![downstream readoffs](figures/tiny_L8_downstream.png)

### A variable is the set of its use sites

The row "the same variable, read by another gate" says that an edit at one use site stays at that use site:
the other readers of the variable keep the old value. So the single edit implements do(edge). To change the
variable for the whole circuit, the same edit has to be made at every token that names it. Scored against
the circuit with the variable itself set to its other value, on 800 variables:

| edit | gates that should flip | gates that should stay | unrelated gates | should flip, variable has 1 reader | 2 readers | 3 or more |
|---|---|---|---|---|---|---|
| value coordinate at every use site | 0.87 (1549) | 0.96 (1048) | 0.99 (1064) | 0.85 | 0.85 | 0.91 |
| only at the first use site | 0.60 | 0.90 | 0.99 | 0.85 | 0.48 | 0.39 |
| random coordinate at every use site | 0.14 | 0.97 | 1.00 | 0.14 | 0.15 | 0.13 |

This is about where a gate's *value* is held. What the value is computed from does sit in one place: the
two operand tokens of the gate's defining line, which the gate's own answer query and the gate's readers
both draw on (next section).

### The variable's own line: readable at the newline, and little used there

The natural guess is that a gate's value is computed on its own line and stored at the end of it. A linear
probe at the line's newline supports the guess: on held-out circuits it reads the gate's value at 0.96 and
0.99 (layers 5 and 6) for depth-1 XOR gates, where a linear probe cannot be combining the operands' values
itself, and at layer 6 at 0.99 to 1.00 for every gate type at depth 1 and 0.91 to 0.97 at depth 2. It is
readable because the newline does the answer query's work. It sees the same tokens, and the model's own
output head applied at the newline gives the gate's value as often as the answer query does (0.99 for both
at depth 2, 0.97 for both at depth 3; the two agree for 0.987 of 6,356 gates). The value is there by layer
5, early enough for later layers to use. The interventions say they use it little. Replacing tokens of a
gate's line, at all layers, with their activations from a run in which the gate has the other value:

| tokens replaced | gate's own answer flips | gates below it flip | ... stay when they should | flip, gate at depth 1 | depth 2 | depth 3 | depth 4 |
|---|---|---|---|---|---|---|---|
| newline | 0.06 | 0.17 | 0.97 | 0.14 | 0.19 | 0.17 | 0.27 |
| both operand tokens | 0.89 | 0.78 | 0.95 | 0.94 | 0.75 | 0.62 | 0.59 |
| whole line | 0.86 | 0.80 | 0.95 | 0.93 | 0.81 | 0.62 | 0.59 |

![the gate's own line](figures/tiny_L8_where.png)

A direction trained for the purpose at the newline does no better than 0.10 at any layer (it is fitted by
gradient descent so that taking the coordinate along it from a run in which the gate has the other value
makes the gates below give that run's answers). A second test moves classes of tokens on all gate lines at once. One
input is flipped so that the last gate's value changes (400 circuits), and either a class of tokens is
frozen at its activations from the unflipped run while everything else sees the flip, or that class alone
is taken from the flipped run. With all newlines frozen, 0.79 ± 0.02 of the input's effect on the last
gate's logit difference still arrives, and the newlines alone carry 0.23 ± 0.02. With the operand tokens
that name gates frozen, 0.43 ± 0.03 arrives, and alone they carry 0.55 ± 0.03. In the 217 circuits where
the input reaches the last gate only through other gates, so that every path ends at an operand token that
names a gate, the numbers are 0.67 and 0.40 for the newlines and 0.18 ± 0.02 and 0.83 ± 0.03 for the
operand tokens that name gates. The newline route is the minor one. It is not unused.

What readers mostly use is the pair of operand tokens of the defining line, each holding the value of one
operand. The attention patterns give the sequence: at layer 0 an operand token
attends to the name token of the line that defines its variable (0.91 in the strongest head); at layer 3 it
attends to that line's value token if the variable is an input (0.59) or its gate word if it is a gate
(0.79); at layers 4 to 6 it attends to that line's two operand tokens (0.26 each at layer 5), where the
operands' values are by then readable, and it computes the gate from them. So each reader recomputes a gate
from the copies of the gate's operands, and the result lands in the reader's own use-site copy. This
happens once per level of depth, which is why values arrive in order of depth. The defining line's newline
is attended as well, at layer 6 (0.30), which fits the small effect of replacing it.

Tracing one token at one layer gives the same route. In 200 circuits one input is flipped so that the last
gate's answer changes, and one token's activation at one layer is taken from the flipped run. The input's
value token carries the whole effect up to layer 2 (0.97) and none of it from layer 3 (0.01). At layers 3
and 4 the effect sits in the operand tokens of the gates on the path from the input to the last gate (0.33
and 0.28 for the two operand tokens of a depth-1 gate at layer 3), shared among several tokens, so no single
one is large. The newlines of gates of depth 1 to 3 on the path carry 0.13 or less at any one layer. For
deeper gates the cells hold 30 cases or fewer, and each entry is a mean of ratios that a few circuits can
dominate, so I draw nothing from them (the largest is 0.38, for depth-4 newlines at layer 6).

![tracing in the small model](figures/tiny_L8_trace.png)

### During training

The use-site code is already there at the first checkpoint I kept (step 3,500 of 10,000, depth-3 accuracy
0.80) and sharpens as accuracy rises: the one-coordinate edit goes from 0.76 to 0.93 while depth-3 accuracy
goes from 0.80 to 0.97, and the effect of replacing a defining line's operand tokens goes from 0.41 to
0.78. The newline route stays between 0.13 and 0.21 in these checkpoints. They do not show how the code
first forms: at step 3,500 depth-2 accuracy is already 0.86, and the named queries are part of training
until step 4,400.

![checkpoints](figures/tiny_L8_development.png)

### Other training runs, and what the curriculum asked for

Everything above is one training run. Two more runs with the same recipe and other random seeds (seeds 1
and 2) learned different solutions, and the comparison shows which parts of the picture belong to the task
and which to the run. Seed 1 first.

Inputs are held the same way in seeds 0 and 1. At a use site that names an input the value reads 1.00 at layer
6 in both, and the one-coordinate edit flips the reading gate in 0.96 (seed 0) and 0.93 (seed 1) of the
cases where it should.

Gate values are not. In seed 1 the value of a depth-1 gate reads 0.69 at its use sites and that of a
depth-2 gate 0.63, where seed 0 has 0.99 and 0.95. The route test of the previous section, on the circuits
where the flipped input reaches the last gate only through other gates, gives the opposite result in the
two runs. With the operand tokens that name gates frozen, 0.93 ± 0.02 of the effect still arrives in seed 1
(0.18 in seed 0), and those tokens alone carry 0.11 ± 0.02 (0.83). The newlines carry nothing either (0.96
arrives with them frozen, 0.05 with them alone). What carries the effect in seed 1 is the operand tokens
that name inputs, on whichever gate line they stand: with them frozen 0.11 arrives, and they alone carry
0.94. So seed 1 looks input values up at their use sites, as seed 0 does, and each answer query then works
its gate out from those tokens, across the lines of the gates in between, without the values of the gates
in between being stored at the tokens that name them. Seed 1 is also less accurate: 0.89 at depth 2, 0.81
at depth 3 and 0.78 at depth 4, against 0.99, 0.97 and 0.93 for seed 0, and 0.86 against 0.99 on depth-2
XOR gates. That fits the arrangement, since a gate two levels up is a function of up to four inputs, and
without stored values in between the query has to compute that function in one go; two runs cannot show
that the arrangement is the cause. This is the same shape of solution as in the language models of Part
2.

Seed 1 also separates reading a variable from writing it. A use-site token that names a depth-1 gate does
not hold the gate's value there: its activation copied from a run where the gate has the other value flips
the reading gate in 0.15 of 433 cases. Setting the value coordinate at that token to the other value's mean
flips it in 0.55 (0.40 for the 272 depth-2 operands), and the gate stays when it should in 0.98 of 962
cases. The reader still responds to the coordinate when something is written on it. The model writes
it only for inputs.

Seed 2 found a third arrangement, with about the accuracy of seed 1 (0.87, 0.78 and 0.77 at depths 2 to
4). Inputs are looked up at their use sites again: the value reads 0.99 there, and the operand tokens that
name inputs carry 0.87 ± 0.02 of the effect on their own. The value sits less cleanly on one direction
than in the other runs. The one-coordinate edit flips the reading gate in 0.66 of 1,476 cases, and the
whole activation of the token copied from a run with the other value in 0.89. Gate values are again not at
the tokens that name them: a depth-1 gate's value reads 0.54 there, those tokens alone carry 0.04 ± 0.01
of the effect, and 0.97 arrives with them frozen. What is new is that about half of the effect passes
through the newlines of the gate lines: the newlines alone, taken from the flipped run, carry 0.53 ± 0.05,
and 0.55 ± 0.06 arrives with them frozen (0.05 and 0.96 in seed 1; 0.40 and 0.67 in seed 0, where the
newline is the lesser route). The newline of a depth-1 gate on the path carries at most 0.04 of the effect
before layer 4, 0.22 at layer 4, 0.28 at layer 5 and 0.55 at layer 6. Layer 6 of a circuit token can only be read by the last layer of a
later token, and the only later tokens whose last layer matters are answer queries. The model's output head
applied at a gate line's newline gives the gate's value as often as the gate's answer query does (0.99
and 0.85 at depths 1 and 2, against 0.99 and 0.87), and the two agree on 0.92 of 6,356 gates (0.73 in seed
1). So seed 2 leaves a depth-1 gate's value at the end of the gate's own line, and a later answer query
reads it from there in its last layer. The newline of a depth-2 gate on the path carries at most 0.05 at
any layer, so this route stops after one level. The place that seed 0 can be read at and uses little is,
in seed 2, a place the model uses more: replacing the newline of a depth-1 gate's line with its
activation from a run in which the gate has the other value flips 0.33 of the gates computed from it,
where the line's two operand tokens flip 0.59 (0.14 and 0.94 in seed 0).

**What training asked for.** Until step 4,400 the training of all three runs included named queries, `[answer]
[v_k]`, with the value of `v_k` as the target at the name token, for gates as well as inputs. That is
direct supervision of "the value of a gate, at a token that names it", and the operand tokens of gate lines
are such tokens. After training, seed 0 still answers the named queries for gates (0.92, 0.85 and 0.76 for
depths 1 to 3, 5,600 steps after they were last trained) and the other two do not (0.70, 0.62, 0.63 in
seed 1; 0.66, 0.60, 0.59 in seed 2). The model's output head applied at an operand token gives the named
gate's value in 0.96, 0.89 and 0.84 of cases in seed 0, 0.76, 0.63 and 0.66 in seed 1, and 0.65, 0.60 and
0.56 in seed 2. So seed 0 kept the code that the named queries asked for after they stopped, and seeds 1
and 2 were asked for it too and did not keep it.

**A run that was never asked.** A fourth model was trained with seed 0's recipe and seed, with the named
queries restricted to input lines, so that nothing in its training asks for the value of a gate at a token
that names it. It cannot answer a named query for a gate (0.69 and 0.63 at depths 1 and 2, as in seeds 1
and 2), and its output head at an operand token does not give the named gate's value (0.67 and 0.61). It
still has the use-site code for gate values, in a weaker form. The value of a depth-1 gate reads 0.85 at
its use sites and that of a depth-2 gate 0.72 (0.99 and 0.95 in seed 0, 0.69 and 0.63 in seed 1). Setting
the value coordinate at one such token flips the reading gate in 0.82 of 474 cases for depth-1 operands
and 0.67 of 296 for depth-2 operands, and leaves it in 0.99 of 968 cases where it should stay. The same
edit at all use sites of a variable flips 0.78 of 1,418 gates that should flip and leaves 0.93 of 992 that
should stay. In the route test the operand tokens that name gates carry 0.35 ± 0.04 of the effect on
their own (0.83 in seed 0, 0.11 and 0.04 in seeds 1 and 2) and the newlines of the gate lines 0.38 ± 0.08;
the rest goes from the tokens that name inputs to the answer query, as in seed 1. Accuracy lies between
seed 0 and the other two: 0.952, 0.870 and 0.835 at depths 2 to 4.

So the named queries are not what makes a model store gate values at use sites. A run that was never
asked does it in part, and two runs that were asked do it less. The pair of runs that differs only in the
queries differs most in whether the stored value is legible to the output head at the operand token (0.96
for a depth-1 gate in seed 0, against 0.67 in the control, where the reading gates use the coordinate all
the same). In that pair the run that was asked also has the stronger code and the higher accuracy; with
one run on each side I cannot say that the queries are the reason for any of the three.

## Part 2: a pretrained language model

### Which model, and how well it does the task

I screened seven open models of 1.5B to 4B parameters on CPU (60 circuits per depth, three solved examples
in the prompt; accuracy, with the area under the ROC curve in brackets, which does not depend on a bias
towards one answer):

| model | depth 1 | depth 2 | depth 3 | depth 4 |
|---|---|---|---|---|
| Qwen2.5-Coder-3B-Instruct | 0.95 (1.00) | 0.80 (0.83) | 0.63 (0.73) | 0.68 (0.74) |
| Phi-4-mini-instruct | 0.98 (1.00) | 0.78 (0.81) | 0.57 (0.68) | 0.70 (0.71) |
| Qwen2.5-3B-Instruct | 0.95 (0.99) | 0.68 (0.83) | 0.63 (0.67) | 0.58 (0.55) |
| Qwen2.5-1.5B-Instruct (40 circuits) | 0.72 (0.93) | 0.60 (0.68) | 0.55 (0.81) | 0.55 (0.59) |
| gemma-2-2b-it | 0.65 (0.76) | 0.60 (0.52) | 0.65 (0.70) | 0.58 (0.63) |
| Llama-3.2-3B-Instruct | 0.78 (0.82) | 0.57 (0.55) | 0.60 (0.54) | 0.62 (0.59) |
| Qwen3-4B-Instruct-2507 | 0.58 (0.60) | 0.45 (0.46) | 0.57 (0.50) | 0.58 (0.62) |

The screen was run before the tie rule described next: in this table a logit difference of exactly zero
counts as the answer 0, and as a loss in the area under the curve.

The screen does not separate the first two: they differ by one to four circuits of 60 at each depth. I
took the first for the mechanism work and the second as the second model. Everything below is on
Qwen2.5-Coder-3B-Instruct (36 layers) with four solved examples. On larger samples, built as pairs of
circuits that differ in one input and in the answer, it gets 0.98, 0.70 and 0.62 at depths 1, 2 and 3
with all three gates mixed (150 pairs per depth), and gets both members of a pair right in 0.96, 0.42 and
0.25 of pairs. The model runs in 16-bit floats, so its logits sit on a grid of 0.125 and a logit
difference of exactly zero occurs: in none of the 300 prompts at depth 1, in 22 at depth 2 and in 35 at
depth 3. Such a tie counts as half right throughout this report and never as a right answer for a pair.
With AND and OR alone it gets 0.95, 0.91, 0.74 and 0.71 at depths 1 to 4 (40 pairs per depth; both
members right in 0.90, 0.80, 0.42 and 0.35 of pairs). With XOR alone it gets 1.00, 0.62, 0.61 and 0.50,
and at depths 3 and 4 the two answers get exactly the same logit in more than a quarter of the prompts
(23 and 24 of 80). The depth-1 figures rest on few prompts. A depth-1 circuit has two inputs and one
gate, so the 150 pairs with mixed gates are 16 distinct pairs (20 distinct prompts) and the 40 pairs of
AND and OR are 8 (12 prompts). Every depth-1 error is the same prompt, `var1: 0`, `var2: 1`,
`var3: AND, var2, var1`, which gets a logit difference of +0.125, one grid step on the wrong side, each of
the 6 and 4 times it occurs. With each distinct prompt counted once the model gets 19 of 20 and 11 of 12.
At depth 2 most pairs are distinct (130 of 150 and 34 of 40). Shuffling the variable names, so that a
name no longer gives the line number, costs little, and the runs do not say how little. With the usual
solved examples under shuffled names, depth-2 circuits of AND and OR get 0.85 (100 pairs) against 0.91
with sequential names (40 pairs, other test circuits), a difference of −0.06 ± 0.04, and both members of
a pair are right in 0.68 of pairs against 0.80, a difference of −0.12 ± 0.08. No cost and a cost of 0.14
in accuracy are both within two standard errors. Depth-2 circuits
with an XOR are where the model fails: both members right in 0.65 of pairs for an AND inside an OR, 0.69
for an OR inside an AND, and 0.19 to 0.39 for the five forms with an XOR.

The second level is fragile in another way: it depends on which solved examples are in the prompt. With
two other draws of the four examples, depth-1 accuracy is 1.00 (0.98 with the examples used here) and
depth-2 accuracy with mixed gates is 0.53 and 0.65 (50 pairs each), against 0.70 for the examples used
here. Those 50 pairs are not the 150 of the 0.70; between themselves, on the same 50 pairs, the two
draws differ by 0.12 ± 0.05. With AND and OR alone the same two draws give 0.78 and 0.88 at depth 2,
against 0.91, all three on the same 40 test pairs: pair by pair they differ from the usual draw by
−0.13 ± 0.04 and −0.03 ± 0.04, so one of the two does worse and the other cannot be told apart from it.
A fourth draw, made by accident, is the worst: my first run with shuffled names drew the names of
the solved examples from the random stream that also picks their circuits, so it changed the examples as
well, and it gets 0.63 at depth 2 (both members right in 0.20 of pairs) where shuffled names with the
usual examples get 0.85 (0.68) on the same 100 test pairs, a difference of −0.22 ± 0.03. So the
dependence on the examples rests on two draws, the second of the four and the accidental one. Eight
solved examples in place of four do not raise depth-2 accuracy in these runs, and neither does another
notation: with eight examples the mixed circuits get 0.65 at depth 2 against 0.71 with four on the same
30 test pairs (−0.06 ± 0.06), and written as a Python session (`x9 = x3 & x5`) they get 0.67 with four
examples (−0.04 ± 0.06 against the usual notation) and 0.69 with eight. The eight examples have no
circuit in common with the four, so that run changes what the examples are along with how many there
are, and it does not separate the two.

So this model does one level of gates in a forward pass, a second level of AND and OR most of the time
(0.78 to 0.91 with three draws of the solved examples under sequential names; under shuffled names 0.85
with the usual draw and 0.63 with the accidental one), and a second level with
XOR barely. The mechanism results are about a model that only partly does the task, and that limits what
they can show.

![behaviour](figures/lm_behavior.png)

### Most of an input's effect goes straight to the answer tokens

In depth-2 circuits `out = G2(mid, c)`, `mid = G1(a, b)`, take a pair of prompts that differ in one input
and in the answer, and copy the activation of one group of tokens at one layer from one run into the other
(AND/OR circuits, 24 pairs, and 16 more in which the flipped input feeds the middle gate; 22 and 14 of
these pairs are distinct circuits). A group is a variable's name with its colon, a value, a gate word, an
operand, or a newline, which is one to three tokens; the commas of a gate line and the space before a value
are in no group and were not copied. Every third layer was tested. In the first set of pairs the flipped
input's value token carries the whole effect up to layer 12 (0.98 of the change in the logit difference at
layer 0, 0.89 at layer 12), then hands over (0.64 at layer 18, 0.27 at layer 24, 0.03 at layer 27) to the
three tokens of `answer: ` (0.08 at layer 21, 0.48 at layer 24, 0.96 at layer 27). The second set has the
same handover (0.68, 0.26 and 0.03 for the value token; 0.45 and 0.97 for the answer tokens at layers 24
and 27), and there the answer tokens copied at layers 9 to 21 move the output slightly the wrong way
(−0.12 to −0.19). No group of a gate line carries more than 0.11 at any tested layer in either set.

![tracing one group of tokens at one layer](figures/lm_trace_coder3b_d2.png)

Copies of one group can miss a route spread over several, so the second test moves whole lines, commas
included, at all layers, on pairs the model answers correctly on both sides. Either both gate lines are frozen to their
activations in the unflipped run while everything else sees the flipped input, or the gate lines alone are
taken from the flipped run. The table gives the share of the input's effect on the logit difference that
arrives (mean ± standard error over pairs):

| circuits | flipped input feeds | pairs | gate lines frozen | gate lines alone | middle gate's line alone | last gate's line alone |
|---|---|---|---|---|---|---|
| all three gates | the middle gate | 30 | 0.76 ± 0.05 | 0.23 ± 0.06 | 0.21 ± 0.06 | −0.03 ± 0.04 |
| all three gates | the last gate | 30 | 0.73 ± 0.05 | 0.24 ± 0.04 | 0.05 ± 0.02 | 0.16 ± 0.04 |
| AND and OR | the middle gate | 40 | 0.60 ± 0.04 | 0.42 ± 0.04 | 0.33 ± 0.03 | 0.08 ± 0.03 |
| AND and OR | the last gate | 40 | 0.61 ± 0.04 | 0.47 ± 0.04 | 0.13 ± 0.02 | 0.33 ± 0.04 |

Three quarters of what the model knows about an input reaches the answer without touching the lines where
the intermediate variables are defined, and three fifths in the circuits of AND and OR, which are the ones
it mostly gets right. Copying the middle gate's line from a late layer into an early layer of the same
prompt, to test whether its value is computed there and simply arrives too late, does not help (accuracy
0.77 unpatched, at most 0.80 patched).

In the AND/OR circuits I also took parts of the reading gate's line from the flipped run. What passes
through the line sits at its operand tokens and is read late. For an input of the last gate, the tokens
of the last gate's line that name the input carry 0.29 ± 0.04 of the effect when it is the first operand
and 0.28 ± 0.04 when it is the second, of 0.33 for the whole line; the other operand token carries 0.05 and
0.02, the gate word and the name nothing. So the token that names a variable looks its value up, as in the
small model. The line taken from the flipped run only below layer 21 passes 0.07, below layer 24 it passes
0.32, and from layer 24 on 0.10: it is read at layers 21 to 23, where the answer tokens begin to carry the
answer. For an input of the middle gate, the token of the middle gate's line that names it carries 0.18 to
0.20, the other operand token 0.09 to 0.13 and the newline 0.08. The middle gate's line also passes 0.13 ±
0.02 of the effect of the last gate's input, which it does not name (positive in 31 of 40 pairs), so part
of what a gate line holds is about the inputs in general and not about its own operands.

![routes](figures/lm_paths.png)

### What can be read at the gate lines

Linear probes read two things at the gate lines that hold up under a strict test: the value of the input
that an operand token names, and the value of an AND or an OR gate at the last operand token of its own
line. They do not read the value of an XOR gate. An earlier version of this section said that they did,
from a test that was too easy, and the sixth referee found why.

The probes are logistic regressions, each fitted to one kind of variable in one role, on 600 circuits with
four inputs, two first-level gates on complementary pairs of the inputs, and a last gate on those two. The
first test split the prompts 60 to 40, so that every test prompt was new as a whole. That is not enough,
for two reasons. A token's state depends only on the text before it, and on the first gate lines that text
often occurs in a training prompt as well: 36 of the 150 test cases for an XOR, 42 of 167 for an AND, 42
of 157 for an OR and 219 of 474 for a named input were states the probe had been fitted to. And the run
has only 24 combinations of a pair of input lines with the two values on them, so every test case repeats
a combination of the fit, and a probe can store the gate's value for each combination. That needs a state
that tells the combinations apart, not one that holds the gate's value. I ran the model again, saved the
states and fitted the same probes under three stricter tests (`src/lm_probe_splits.py`): on the test cases
whose text up to the token does not occur in the training set; on a pair of input lines left out of the
fit (six folds); and on a combination of a pair of lines with the two values left out of the fit (24
folds). The same probe at the gate's word, where the line has not yet named its operands, is the control:
it shows what a probe gets from the rest of the prompt. The rest of the prompt is not blind to the
operands on a second gate line, because the first gate's line has named two of the four inputs and the
second gate reads the other two. About half of the control's test cases are second gate lines, and all of
them in the test on new text prefixes. There the control has the operands by this other route, so it
gets at least what a probe without the operands would get, and the comparison with it understates what
the operand tokens add. In the two left-out tests that argument fails, because on cases unlike its fit
a probe that knows the operands can do worse than one that does not. On an unseen combination the XOR's
control reads 0.25 to 0.28 on second gate lines, where the prompt gives the operands away, against 0.33
to 0.34 on first gate lines (layers 24 to 34). And always answering the more frequent value of the fit,
which uses no operand either, beats the control for the AND on an unseen combination (0.74 against 0.68
to 0.71). So the control is no upper bound there, and where the two kinds of gate line differ I give the
left-out comparisons for each. (An earlier version called the control an upper bound on what a
probe gets without the gate's own line. The eighth referee pointed out that this fails on an unseen
combination, and that what the control lacks is the operands' names and not the gate's line.) In the
brackets below, "guess" is the share of the more frequent value among the test cases.

The look-up stands. At a gate's first operand token, when it names an input, the input's value reads 0.99
to 1.00 from layer 6 on the test cases with a new text prefix (255 cases, guess 0.50). Up to layer 20 that
code is mostly particular to the line named: a probe fitted to three of the four input lines reads the
fourth at 0.56 to 0.77 at layers 6 to 20, and the class-mean direction of three lines reads it at 0.53 to
0.67. These are means over the four lines left out, and the lines differ. The probe fitted to the first
three lines reads the fourth at 1.00 at layers 8 and 12 and at 0.49 to 0.52 at layers 6, 10 and 14, so a
direction that serves the fourth line exists early and the fit finds it at some layers only. (The eighth
referee's fit run to convergence alternates in the same way, so this belongs to the fit's optimum and
not to where the solver stops.) From layer 22 a direction common to the lines carries the value. The
class-mean direction of three lines reads the fourth at 0.90 to 0.94 at layers 22 to 30, and the
logistic regression at 0.83 to 0.88 at layers 22 to 34: 0.70 to 0.78 when the first or the second line is
left out and 0.88 to 1.00 for the third or the fourth. Most of that gap between the lines is the
logistic regression's. By the eighth referee's refit the class-mean direction reads 0.87 to 0.90, 0.84
to 0.91, 0.89 to 0.96 and 0.95 to 1.00 for the four lines left out at layers 22 to 30, so the common
direction serves the first two lines too, somewhat less well than the last two. (That refit is the
referee's; I have not repeated it.)

AND and OR stand as readable, and no more than that. At the second operand token of a first-level gate's
own line, at layers 24 to 34, the gate's value reads 0.91 to 0.94 for an AND and 0.89 to 0.91 for an OR on
new text prefixes (125 and 115 cases, guesses 0.73 and 0.76), where the same probe at the gate's word
reads 0.78 to 0.88 and 0.76 to 0.82 (64 and 66 cases, all on second gate lines; guesses 0.75 and 0.77).
Like for like, on second gate lines alone the probe at the operand token reads 0.91 to 0.93 and 0.94 to
0.96 (74 and 72 cases). On
a pair of input lines the probe has not seen it reads 0.86 to 0.89 and 0.86 to 0.90, where the same probe
at the gate's word gets 0.73 to 0.75 and 0.79 to 0.81. The two kinds of gate line differ in this test.
On first gate lines, where the control lacks the operands, the AND reads 0.89 to 0.93 against 0.66 to
0.67 at the gate's word and the OR 0.89 to 0.92 against 0.81 to 0.84. On second gate lines the AND reads
0.83 to 0.86 against 0.79 to 0.84 and the OR 0.82 to 0.90 against 0.78 to 0.81, so there the operand
token adds little for an AND to what the gate's word already has. On a combination it has not seen, the AND reads
0.78 to 0.80 and the OR 0.73 to 0.78, where the gate's word gives 0.68 to 0.71 and 0.76 to 0.78 and always
answering the more frequent value of the fit gives 0.74 and 0.76. Over all cases of an unseen combination
the readings are thus near a constant guess. The cases that decide are those with the gate's rarer value,
because a probe that always answers the frequent value is right on the others. On an unseen combination with the rarer value the AND reads 0.51 to 0.55 (107
cases; 0.28 to 0.36 at the gate's word, and 0.00 to 0.13 at layers 0 to 20 of the same token) and the OR
0.36 to 0.51 (95 cases; 0.35 to 0.37 at the gate's word). So the code for an AND's value is in part common
to the pairs of lines and to the combinations, and for an OR only the unseen pair of lines shows it.
That is true of the pooled cases. The eighth referee split the cases with the rarer value by gate line:
on first gate lines an unseen combination reads 0.57 to 0.62 for the AND against 0.27 to 0.32 at the
gate's word, and 0.50 to 0.61 for the OR against 0.37 (38 cases of an OR); on second gate lines 0.43 to
0.47 against 0.26 to 0.43, and 0.26 to 0.44 against 0.33 to 0.37 (57 cases of an OR). So on first gate
lines the OR shows a sign of the same, on 38 cases only. (That split is the referee's; my result file
does not have it.) None
of this says that the model has combined the operands at that token. AND and OR are thresholds of the sum
of the operands' values, and a probe can form that sum itself once the values lie along a direction common
to the lines. The readings on an unseen pair rise at layers 22 to 24, where the look-up's direction
becomes common, which is what a probe that sums would show; the test cannot tell that from a gate the
model has computed. The seventh referee made the sum directly. With the two operands' values each read by
a look-up probe at this token, and no probe fitted to a gate, the gate's value on an unseen pair of lines
comes out right in 0.89 to 0.91 of the AND cases and 0.91 to 0.93 of the OR cases at layers 24 to 34,
which is as good as the probes fitted to the gate's value. (That is the referee's analysis of the saved
states; I have not repeated it.)

XOR does not stand. The earlier version gave 0.69 to 0.75 at layers 22 to 34 (150 cases, guess 0.53) and
concluded that the model had computed the gate, because an XOR is not a threshold of the operands' sum.
That number is the 36 repeated states, all read correctly (1.00), averaged with the 114 new ones, which
read 0.59 to 0.67 against a guess of 0.55. On a pair of lines the probe has not seen it reads 0.55 to 0.62
at layers 22 to 34 (395 cases; 0.46 to 0.54 at layers 0 to 20, and 0.33 to 0.46 at the gate's word). On a
combination it has not seen it reads 0.23 to 0.27 at those layers, no better than the same probe at the
gate's word (0.26 to 0.31). This last test is the one that decides for an XOR. A probe that has the gate's
value on a direction common to the combinations, strongly enough, is right on a new one. A probe that has
only the two operands' values, in a code that may depend on the lines, is wrong on it, because a rule that
is linear in the two values and fits three of the four combinations of an XOR gives the fourth the wrong
value; a probe that knew only how often each value occurred in its fit would score 0.00. So the probe had
learnt the combinations, and at this token the state holds no code of the XOR's value from which a linear
probe could read it. The test does not exclude a weak code. The seventh referee planted the XOR's value
on a random direction of these states: the test finds it at 0.96 to 1.00 when the two classes lie four
standard deviations apart along that direction, at 0.63 to 0.98 at two, and at 0.34 to 0.58 at one.

What is left is the unseen pair of lines. All six folds are above one half at layers 26 to 32. Six
independent tosses of a coin do that once in 64 times at one layer; the folds share most of their training
cases and the layers are not independent, so the figure is rough. One half is also not the right level to
compare with, since the same probe at the gate's word is below it (0.33 to 0.46; the frequency guess of
this test is 0.47). The seventh referee
looked at this without the probe's threshold. Within a left-out pair of lines, a case whose XOR is 1 has
the larger value of the probe's decision function than a case whose XOR is 0 with probability 0.61 to
0.65 at layers 22 to 34 (the mean over the six folds, each of which is above one half at every one of
these layers), against 0.40 to 0.48 at the gate's word. So from layer 22 the state has a weak component that is common to the pairs of
lines and has XOR's sign. The first gate lines carry it. There the probe reads 0.57 to 0.67 at layers 24
to 34 against 0.34 at the gate's word, and on second gate lines 0.53 to 0.59 against 0.53 to 0.56. The
eighth referee split the ranking the same way: 0.68 to 0.74 against 0.28 to 0.30 on first gate lines,
and 0.54 to 0.58 against 0.45 to 0.57 on second. The component need not be the XOR's value, because any
function of the two operands that
is not a sum and has that sign would give it, and it is far too weak to read the value from. The
operands themselves are there: two look-up probes at this token give the XOR of their two readings right
on an unseen pair in 0.74 to 0.76 of the cases at layers 22 to 26 and 0.83 to 0.85 at layers 28 to 32,
where the probe fitted to the XOR's value gets 0.55 to 0.62. (The planted code, the ranking and the two
look-ups are the seventh referee's analyses of the saved states, and the ranking by gate line is the
eighth referee's; I have not repeated them.)

The second level is mostly missing. At a first operand token that names a first-level gate, the gate's
value reads 0.85 to 0.87 for an AND at layers 22 to 34 (84 cases, guess 0.70) and 0.85 to 0.86 for an OR
(79 cases, guess 0.78). The same probes read 0.74 to 0.83 and 0.76 to 0.87 at layers 0 to 20, and the OR
probe reads 0.87 at layer 2, four layers before even the value of a named input can be read at such a
token. So the late layers add little for an AND and nothing for an OR to what a probe gets without the
gate's value being there. For an XOR the reading is never above the guess (0.41 to 0.57 over all layers;
74 cases, guess 0.59), and a depth-2 XOR gate's value at its own line stays at or below 0.61 (146 cases,
guess 0.55). These test cases have no repeated text prefix. Each input's value is also readable at the
last prompt token (1.00 from layer 2 for the first and for the fourth input, with one probe over all
prompts, tested on new prompts in which all 16 assignments have occurred in the fit; the one-gate sections
below repeat this reading on an assignment left out). That is long before the tracing shows the answer
tokens taking part, and one more case of a value that is readable without being what the answer is built
from at that point.

In the figure the top row has the three stricter tests for a first-level gate's own value. A thin dashed
line is the same probe at the gate's word, and a dotted line is a constant guess for the kind drawn in
its colour: the more frequent value of the test cases, or, in the two tests that leave lines or
combinations out, the more frequent value of the cases the probe was fitted to.

![probes](figures/lm_probe.png)

### One gate: what the answer is made of

The answer is put together at the answer tokens, so that is the place to look for variables in this model.
Start with one gate: circuits `out = G(x, y)` with four inputs `var1` to `var4`, two of which the gate does
not use. There are 576 such prompts (for each gate, 12 ordered pairs of operands times 16 input
assignments) and all of them were run. Accuracy is 0.94 for AND, 0.94 for OR and 0.80 for XOR. The mean
logit difference by cell of the truth table has the shape of the gate. The last column is (1,1) − (1,0) −
(0,1) + (0,0), which is zero for a sum of one contribution per operand, positive for an AND, and negative
for an OR or an XOR:

| gate | x=0, y=0 | x=0, y=1 | x=1, y=0 | x=1, y=1 | interaction |
|---|---|---|---|---|---|
| AND | −4.14 | −2.44 | −2.38 | +1.07 | +1.75 |
| OR | −1.49 | +1.61 | +2.04 | +2.88 | −2.26 |
| XOR | −0.85 | +0.76 | +1.02 | −0.40 | −3.03 |

Because every gate line occurs with all 16 input assignments, the logit difference can be taken apart
exactly, with nothing fitted. For one gate line it is a mean plus 15 terms, one for each non-empty set of
inputs, and a term's share of the variance over the 16 assignments says how much of the model's answer
depends on that set. A logit difference that depended only on the gate's value would have one third each
in the first operand, the second operand and the pair for AND and OR, all of it in the pair for XOR, and
nothing in any set that contains an unused input. The model has (shares pooled over the 12 gate lines):

| gate | first operand | second operand | the two operands as a pair | an unused input alone | an operand paired with an unused input | every other set |
|---|---|---|---|---|---|---|
| AND | 0.41 | 0.41 | 0.05 | 0.10 | 0.01 | 0.01 |
| OR | 0.41 | 0.31 | 0.10 | 0.12 | 0.05 | 0.02 |
| XOR | 0.04 | 0.02 | 0.46 | 0.02 | 0.39 | 0.08 |

AND and OR are answered mostly by adding up the two operands. The pair term has the gate's sign in all 24
gate lines, and it carries 0.05 and 0.10 of the variance where a third would be the gate; that is enough
for the sign of the logit to come out right in most cells. Sets that include an input the gate does not use
carry 0.12 (AND) and 0.19 (OR). The XOR answer is a parity, as it has to be, and less than half of it is
the parity of the two operands. Most of the rest is the parity of an operand with an unused input, and
which pairs leak is systematic: {var3, var4} is among the three largest wrong terms for 8 of the 10 gate
lines that do not name it, and {var2, var3} for 7 of 10. The model is right on all 16 prompts of `XOR,
var3, var4` and of `XOR, var4, var3`, where the pair named by the gate line is the favoured one (its
coefficient is −1.45 and −0.99, and no other term is above 0.26 in size), and scores 0.62 on the 16
prompts of `XOR, var3, var1` and of `XOR, var4, var1` (a tie counting one half), where the term of
{var3, var4} is larger than that of the named pair (−0.45 against −0.23, and −0.59 against −0.37).

So the unedited model already says what to expect inside: for AND and OR a sum of the operands' values
with a weak interaction, and for XOR a pairwise parity that is only loosely tied to the names in the gate
line.

### One gate: what the answer tokens hold

The same decomposition applies to the activation at the last prompt token at each layer: for one gate line
the state is a mean plus 15 vectors, one per set of inputs, each with a sign that depends on the
assignment. The shares of variance pass through three stages (the figure shows XOR; the shares for AND and
OR are within 0.02 of it up to layer 20).

![the answer token's state and the logit difference, taken apart by sets of inputs](figures/lm_anova.png)

From layer 8 to layer 20 the last token holds a code of the whole input assignment that does not depend on
the gate line. Each of the four inputs alone carries 0.17 to 0.19 of the variance, an unused input as much
as an operand, and pairs of inputs carry another 0.20 to 0.28. The term of a given set is the same vector
whichever operands the gate line names: between two gate lines with other operands its cosine is 0.96 to
0.99 for a single input and 0.94 to 0.97 for a pair. It is the same vector under another gate word too
(cosine between an input's term in two prompts that differ in the gate word alone: 0.98 to 0.99 at layers 8
to 16, 0.91 to 0.96 at layer 20). The four inputs do not have four separate directions in this code. At
layer 8 the effect of one input line's value and the effect of another's share, pooled over the six pairs
of lines, 0.09 to 0.23 of what two estimates of the same line's effect share when they are taken from
different gate lines (the measure is a ratio of inner products). The pairs differ widely: `var2` and
`var3` share 0.71 to 0.92, `var1` and either of them 0.24 to 0.50, and `var4` and any other line 0.00 to
0.24. At layers 16 and 20 the pooled share is about half (0.47 to 0.57). The operand's slot in the gate
line makes no difference at any layer from 8 on (0.96 to 1.14 on the same scale).

From layer 22 the gate line matters. The operands' terms grow and the unused inputs' shrink: at layer 28 an
operand carries 0.22 to 0.34 of the variance and the two unused inputs together 0.13 to 0.17, and the
effect of an unused line is half as long as an operand's. The directions of different input lines converge
(the shared part is 0.61 to 0.69 at layer 24 and 0.71 to 0.84 at layer 28), and an input's term now depends
on the gate line it is read under (cosine between two gate lines 0.75 to 0.78 at layer 28).

The term of the operand pair grows late. Its share of the variance is 0.04 at layer 20 and 0.09 at layer
28 for all three gates, and 0.10 (AND), 0.12 (OR) and 0.21 (XOR) at layer 32, and it turns into one
direction whatever pair of lines it was computed from (cosine
between gate lines that name different pairs 0.05 to 0.06 at layer 8, 0.63 to 0.69 at layer 28, 0.71 to
0.83 at layer 32). That is the gate's result. For XOR the terms of an operand with an unused input grow
with it (0.14 at layer 28, 0.19 at layer 32), the same leak that shows in the logit.

![the effect of each input line's value at the last prompt token](figures/lm_lines.png)

So there are three things at the last token that could be called the direction of a variable, and they
are different directions.

The first is whatever a probe finds. A least-squares probe for one input line's value, fitted on 11 gate
lines and tested on the 12th, is right on every prompt at every layer, for operands and for unused inputs
alike. That test is weaker than it looks. With all 16 assignments among the fitting prompts, a probe only
has to tell the assignments apart, and the same probe fitted to the parity of the two operands is right on
0.96 to 1.00 of the prompts from layer 8 on, in AND prompts as much as in XOR prompts, 14 layers before the
code of the inputs begins to depend on the gate line. (The gate line does shift the state as a whole at
these layers; what does not depend on it is how the inputs move the state.) It reads the parity of another pair of inputs, and of all
four inputs, as well (0.92 to 1.00). The test that separates these is to leave one assignment out of
the fit. The probe for one input is still right on the assignment it has not seen (0.98 to 1.00 of the
prompts at every layer), so an input's value moves the state along a direction that does not depend on
the other inputs. The probe for the parity of two inputs falls to 0.70 to 0.78 at layers 8 to 20
and 0.56 to 0.67 from layer 24, and the probe for the parity of all four to 0.00 to 0.17 at layers 8 to 20,
below chance, which is what a probe that had memorised the other fifteen assignments would do. (The last
two results are those of this draw of the solved examples; a second draw, described below, gives higher
numbers.)

The second is the line's own effect, the difference between the mean activations with that line 1 and 0.
Read along it from layer 8 on, the line's value is right for 0.71 to 0.91 of the prompts when the line is
an operand and 0.58 to 0.92 when it is not, because the four lines' effects overlap and the probe
subtracts the overlap.

The third is the average of the operands' effects over the input lines, which an earlier version of this
report called "the count". The two operand slots cannot be told apart on it (cosine 0.95 to 1.00 at layers
8 to 28), and the projection on it is close to a weighted count of the inputs that are 1: a regression on
the four input values explains 0.83 to 0.90 of its variance at layers 24 and 26 on prompts it was not
fitted to, and the cells (0,1), (1,0), (1,1) lie 1.07, 1.07 and 1.99 operand steps above the cell (0,0)
for XOR at layer 24, where an operand step is the first operand's coefficient in that regression.
It is the worst of the three to read a variable from. From layer 8 on, the first operand's value read off
it is right for 0.64 to 0.75 of the prompts, about what a count of four inputs gives for any one of them
(11/16 = 0.69).

With a second draw of the four solved examples, run unedited on all 576 prompts, the account of the output
and of the late layers repeats, and one part of the account of the early code does not. The model is as
accurate on AND and OR (0.94 and 0.93) and worse on XOR: 0.74 against 0.80, with an interaction of −1.88
against −3.03. Of all 576 prompts 26 have a logit difference of exactly zero, 23 of them with XOR and 3
with AND, against 6 with the first draw, all with XOR. The two operands and their
pair carry 0.33, 0.41 and 0.09 of the variance of the logit difference for AND and 0.39, 0.31 and 0.07 for
OR, so the answer is again mostly a sum. For XOR the pair of operands carries 0.31, and the four pairs of an operand
with an unused input carry 0.47 together: with these examples the wrong pairs together take more of the
variance than the right pair, and each of them takes less than half as much. In the states, an input's term is again the same vector in either slot at layers 8 to 16
(0.96 to 0.98) and nearly unrelated to another line's at layer 8 (0.20 to 0.29), and two lines in the same
slot come to share a direction for AND and OR (0.78 and 0.70 at layer 28, 0.87 and 0.81 at layer 32) and
less for XOR (0.59 and 0.54).

The early code is less of a plain sum with these examples. At layers 8 to 20 each input alone carries 0.14
to 0.16 of the variance, where the first draw has 0.17 to 0.19, and the pairs of inputs carry 0.30 to 0.39,
where it has 0.20 to 0.28. A term is a little less alike between gate lines (cosine 0.93 to 0.97 for a
single input and 0.91 to 0.96 for a pair). The probe for one input is again right on an assignment left out
of the fit (0.98 to 1.00). The probe for the parity of two inputs is right on such an assignment for 0.68
to 0.89 of the prompts at layers 8 to 20, and the probe for the parity of all four inputs for 0.26 to 0.69:
below one half at most layers, and 0.68 to 0.69 at layer 16 under all three gate words. The three gate
words are one result there and not three. Referee F recomputed the probe and found that 0.68 to 0.69 is
11 of the 16 left-out assignments, that the same five assignments fail under each gate word, and that the
term of all four inputs is nearly the same vector under every gate line at that layer. The referee also
removed that term from the states, and the probe was then right on none of the left-out prompts, so the
level to expect without the term is zero and not one half. So the mark of a probe
that has memorised the other fifteen assignments, near zero on the one left out, belongs to the first draw.
With the second, the states of layers 8 to 20 hold more of the products of inputs, and at some layers
enough of the product of all four for a probe to read it on an assignment it has not seen, in AND prompts
as in XOR prompts and at layers where the code of the inputs does not yet depend on the gate line. What the two draws share is that each
input has a direction that does not depend on the other inputs, and that a probe for a function of several
inputs shows nothing until an assignment is left out of its fit. The edits and swaps of the next section
were made with the first draw only.

Which of the three the answer is built from is a question for interventions, and the next section asks it.

### One gate: which direction the answer is built from

Every one-gate prompt is in the run, so each test prompt comes with the prompt in which its first operand
really has the other value. That gives an edit something exact to be compared with: the change of the
logit difference between the two prompts. The test prompts are taken from the ones the model answers
correctly with a logit difference that is not zero: 64 each for AND and OR, drawn at random from about 180
such prompts each, and all 150 such XOR prompts. Really flipping the first operand changes the model's answer on 0.93 (AND), 0.89 (OR) and 0.79
(XOR) of the test prompts where the circuit's answer changes, and on 0.06 and 0.04 of those where it does
not.

**The readable code of the inputs is not what the answer is built from.** The first test needs no
direction. The states of the three answer tokens after one layer are replaced by their states in the
prompt with the first operand really flipped, and every other token is left as it is. If the answer were
built from what the answer tokens hold at that layer, the answer would follow the flipped prompt. The
share in the first row is a slope: the least-squares slope, through the origin and over all test prompts,
of the change that the swap makes in the logit difference on the change that really flipping the operand
makes.

| states taken from the flipped prompt after layer | 12 | 16 | 20 | 22 | 24 | 26 | 28 | 35 |
|---|---|---|---|---|---|---|---|---|
| share of the real change of the logit difference | 0.00 | 0.01 | 0.04 | 0.11 | 0.39 | 0.66 | 0.94 | 1.00 |
| answers that change where they should (the flipped prompt: 0.83 of 215) | 0.00 | 0.00 | 0.02 | 0.07 | 0.26 | 0.44 | 0.82 | 0.83 |
| answers that change where they should not (0.05 of 63) | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 | 0.02 | 0.04 | 0.05 |

At layers 12 to 20 a probe reads every input's value off these tokens, on assignments it has not seen,
and the swap does nothing to the answer. What the later layers write about the operand is read again from
the rest of the prompt, which still holds the unflipped circuit: two layers after a swap at layer 20 the
last token's state is 0.57 of the way from the unflipped prompt's state to the flipped one's, four layers
after it 0.28 and at layer 28 0.07, and the probe of layer 24 reads the swapped value for 0.19 of the
prompts. The operand's value reaches the answer tokens between layers 22 and 28, as the tracing said
(for XOR later than for AND and OR: 0.48 against 0.78 and 0.79 after layer 26). The same replacement with
the prompt's own stored states, as a control, changes no answer.

![swap test and one-coordinate edits](figures/lm_window.png)

**Which direction, then.** An edit here moves the three answer tokens along one direction, by the distance
between the two class means and towards the operand's other value, and holds the coordinate there at
every layer from layer 0 to the last. The first number of each pair is the share of answers that change
where the circuit says they should, the second where it says they should stay (every XOR answer should
change). The slope is that of the edit's shift of the logit difference on the real one, through the
origin, over all test prompts of the gate; for the unused input's direction the comparison is with the
prompt in which that unused input is really flipped.

| direction moved | AND | OR | XOR | slope: AND, OR, XOR |
|---|---|---|---|---|
| operands' shared direction (class means of the first operand over all gate lines) | 0.67, 0.00 | 0.64, 0.02 | 0.47 | 0.62, 0.65, 0.50 |
| the same for the second operand | 0.68, 0.02 | 0.55, 0.00 | 0.41 | 0.62, 0.56, 0.40 |
| the operand's own input line, measured on other gate lines | 0.55, 0.00 | 0.50, 0.00 | 0.36 | 0.60, 0.52, 0.41 |
| the two input lines this gate does not use, measured where they are operands | 0.60, 0.03 | 0.51, 0.00 | 0.39 | 0.58, 0.53, 0.41 |
| the own line's direction with the part along the previous row's direction removed | 0.12, 0.01 | 0.08, 0.00 | 0.05 | 0.17, 0.12, 0.09 |
| operands' shared direction minus an unused input's | 0.24, 0.00 | 0.18, 0.00 | 0.32 | 0.25, 0.32, 0.40 |
| least-squares probe for the operand's own line, moved until it reads the other value | 0.00, 0.00 | 0.00, 0.00 | 0.01 | 0.01, 0.01, 0.01 |
| the operand's own input line, held at layers 8 to 20 only | 0.00, 0.00 | 0.00, 0.00 | 0.02 | 0.04, 0.03, 0.02 |
| the least-squares probe, held at layers 8 to 20 only | 0.02, 0.00 | 0.00, 0.00 | 0.01 | 0.01, 0.00, 0.00 |
| an unused input, by its own class distance (nothing should change) | –, 0.05 | –, 0.02 | –, 0.05 | 0.68, 0.54, 0.37 |
| random direction, the first operand's step | 0.03, 0.00 | 0.03, 0.00 | 0.06 | 0.02, 0.02, 0.03 |
| the first operand's direction with a step of zero | 0.00 | 0.00 | 0.00 | |
| the answer's own direction | 0.70 | 0.77 | 0.57 | |

![the edit's shift of the logit difference against the real shift, one point per test prompt](figures/lm_operands.png)

Four things follow from the table.

The direction that works is not the direction of a named variable. The effect of the operand's own input
line and the effect of the two lines the gate does not read, each measured on other prompts where the line
is an operand, change the answer equally often, and both a little less often than the direction averaged
over all lines (0.67, 0.64, 0.47). A
push along the direction that `var3` and `var4` have where they are operands, made in the sense that would
flip the first operand, moves the answer of a gate that reads `var1` and `var2`. What is left of the own line's direction when the part along
the other lines' direction is taken out reproduces 0.09 to 0.17 of the real shift, with a step that is
still three fifths or more of the own line's. What the
answer is built from is a direction for the role "operand of the gate", shared by whatever variable fills
it.

It is not the direction a probe reads the variable from either. The least-squares probe reads the
operand's line at 1.00 on assignments it has not seen, and moving the answer tokens along its direction
until the probe reads the other value, at every layer, reproduces 0.01 of the real shift. The probe's
direction has a cosine of 0.18 to 0.37 with the line's class-mean direction, and the step that takes its
reading to the other value is a sixth to a third of the distance between the class means, so the edit
changes what the probe reads and little else. Rewriting the early code alone does as little: the own line's coordinate held at layers 8 to
20 reproduces 0.02 to 0.04, and two layers later the probe reads the new value for 0.38 of the prompts
and at layer 28 for 0.03.

The role matters, and the overlap between directions does not. The direction of an unused input has a
cosine of 0.60 to 0.93 with the operands' direction at layers 8 to 32, and moving along it by its own
class distance changes 0.02 to 0.05 of the answers, which is right: when an unused input is really flipped
the model changes 0.06 to 0.16 of its answers, and the edit reproduces that small shift as well as the
operand edits reproduce the large one (slope 0.37 to 0.68). The part of the operands' direction that an
unused input does not share carries a part of the operand edit's effect that differs by gate (slope 0.25,
0.32 and 0.40, against 0.62, 0.65 and 0.50 for the whole direction).

The edit is a partial stand-in for the real change, and about equally partial for every direction that
works: it reproduces 0.40 to 0.65 of the real shift of the logit difference. Over all test prompts of a
gate the two shifts have a correlation of 0.81 to 0.96, but most of that is agreement between the cells of
the truth table, whose real shifts differ in sign and size. Within a cell the correlation for the first
row's edit is −0.28 to +0.90 for AND and OR and +0.52 to +0.76 for XOR. So the edit reproduces a cell's
mean shift, and for AND and OR little of the differences between the prompts of a cell. The table by cell
shows what that part consists of. Columns: the mean real shift when
the first operand is flipped, the mean shift under the edit along the shared direction, and the share of
answers that change in each case:

| gate | cell (x, y) of the test prompt | prompts | the circuit's answer | real shift | edit shift | real: answers that change | edit: answers that change |
|---|---|---|---|---|---|---|---|
| AND | (0, 0) | 17 | stays | +1.85 | +1.45 | 0.12 | 0.00 |
| AND | (0, 1) | 11 | changes | +3.67 | +1.85 | 0.82 | 0.14 |
| AND | (1, 0) | 18 | stays | −1.69 | −1.78 | 0.00 | 0.00 |
| AND | (1, 1) | 18 | changes | −3.77 | −2.66 | 1.00 | 1.00 |
| OR | (0, 0) | 17 | changes | +3.89 | +3.01 | 1.00 | 0.76 |
| OR | (0, 1) | 14 | stays | +1.13 | +1.29 | 0.00 | 0.00 |
| OR | (1, 0) | 19 | changes | −3.68 | −1.93 | 0.79 | 0.53 |
| OR | (1, 1) | 14 | stays | −1.12 | −1.00 | 0.07 | 0.04 |
| XOR | (0, 0) | 33 | changes | +2.69 | +1.61 | 0.97 | 0.73 |
| XOR | (0, 1) | 45 | changes | −1.18 | −0.65 | 0.61 | 0.38 |
| XOR | (1, 0) | 43 | changes | −2.23 | −0.48 | 0.77 | 0.10 |
| XOR | (1, 1) | 29 | changes | +1.78 | +1.81 | 0.90 | 0.86 |

The edit follows the gate. Where the other operand hides the first one (AND with y = 0, OR with y = 1)
the model's logit difference still moves when the operand is really flipped, by 1.1 to 1.9, almost never
crossing zero, and the edit moves it by the same amount (1.0 to 1.8). Where the operand decides the answer
the real shift is 3.7 to 3.9 and the edit gives half to three quarters of it. In XOR the same push, the
first operand from 0 to 1, raises the logit difference when the second operand is 0 (+1.61) and lowers it
when the second operand is 1 (−0.65), as the real flip does (+2.69 and −1.18). One direction is read in a
way that depends on where the state already is along it, which a linear readout of the direction could
not do. The picture is not exact. The edit moves an XOR prompt into the state with exactly one operand set
more easily (0.73 and 0.86 of the answers change) than out of it (0.38 and 0.10), so the answer does not
depend on this one coordinate alone.

The timing fits the swap test. The same edit held from layer 24 does as much as from layer 0 (0.66, 0.69
and 0.46 of the answers that should change, against 0.67, 0.64 and 0.47), and from layer 28 less (0.40,
0.19 and 0.21). The edit along the answer's own direction is at its best from layer 28 for AND and OR
(0.86 and 0.97) and from layer 24 for XOR (0.62, and 0.60 from layer 28). Adding the same
vector at layer 24 alone, without holding it, changes 0.19, 0.22 and 0.12 of the answers that should
change and none that should stay.

**The state taken apart, and what an edit along one direction reaches.** The held edits reproduce 0.40 to
0.65 of the real change, and the swap test says that after layer 28 the answer tokens' states hold 0.94 of
it. Making the swap in parts shows how the two fit. Over the 16 prompts of a gate line the state of an
answer token is an exact sum of terms, one per set of inputs, and its state in the flipped prompt differs
in exactly the eight terms whose set contains the operand, each with its sign reversed. A partial swap
reverses some of the eight after one layer and leaves everything else as it is in the test prompt
(reversing all eight gives the flipped prompt's state exactly, which checks the bookkeeping). I reversed
three groups: the operand's own term, which is what the operand's value adds to the state whatever the
other inputs are; the term of the operand pair, whose sign depends on both operands; and the six terms that
contain the operand together with an input the gate does not read. The first three columns give the share
of the real change of the logit difference that each group reproduces when the later layers are left to
run, for AND, OR and XOR. The last column takes the real change of the logit difference itself apart in the
same way, so it is what each group amounts to at the output. Reversing the groups in the state after the
last layer, where only the final normalisation and the readout are still to come, gives the same to within
0.02 (own term 0.85, 0.66, 0.06; pair term 0.10, 0.22, 0.62; both 0.94, 0.88, 0.68; the six others 0.07,
0.11, 0.32). The last row is an edit along one fixed direction, the role's class-mean direction, added once
after the same layer:

| changed at the answer tokens | after layer 24 | after layer 26 | after layer 28 | at the output |
|---|---|---|---|---|
| the operand's own term | 0.35, 0.36, 0.16 | 0.67, 0.55, 0.20 | 0.75, 0.63, 0.30 | 0.85, 0.68, 0.06 |
| the term of the operand pair | 0.03, 0.04, 0.07 | 0.08, 0.09, 0.14 | 0.15, 0.19, 0.40 | 0.09, 0.21, 0.62 |
| own term and pair term | 0.38, 0.42, 0.25 | 0.74, 0.69, 0.36 | 0.87, 0.85, 0.76 | 0.94, 0.89, 0.68 |
| the six terms with an unused input | 0.04, 0.02, 0.04 | 0.06, 0.07, 0.11 | 0.08, 0.07, 0.17 | 0.06, 0.11, 0.32 |
| all eight (the swap) | 0.41, 0.48, 0.31 | 0.78, 0.79, 0.48 | 0.94, 0.94, 0.94 | 1 |
| one direction for the role, added once | 0.27, 0.30, 0.16 | 0.48, 0.38, 0.18 | 0.39, 0.33, 0.29 | – |

![partial swaps](figures/lm_terms.png)

For AND and OR the answer is built mostly from the operand's own term. At the output 0.85 and 0.68 of the
real change depends on the operand's value alone, and 0.09 and 0.21 on the pair. A model that computed the
gate and read the result off would have a half in each. For XOR it is the other way round: 0.06 depends on
the operand alone, 0.62 on the pair, and 0.32 on sets with an input the gate does not read, the leak that
showed in the logit. Own term and pair term together are most of the mechanism by layer 28: reversed
there, they change 0.80 of the 215 answers that should change, where the really flipped prompt changes
0.83, and none of the 63 that should stay.

The columns also give the order of events for XOR. After layer 28 the operand's own term in the state
still carries 0.30 of the change, five times what is left as a function of the operand alone at the
output, and the pair term carries 0.40 where the output has 0.62. So the operand's value arrives at the
answer tokens as a term of its own, and the layers after 28 turn most of that term into a term of the
pair: the gate is computed at these tokens, late, from the operands' own terms.

That is also what an edit along one direction acts on. At the layer where it is made, an edit whose shift
depends on the operand's value alone changes the own term and nothing else. Added once, the role's
direction reproduces most of what the own term carries after layer 24 (0.27, 0.30, 0.16 against 0.35,
0.36, 0.16), and after layer 28 about half of it for AND and OR (0.39 and 0.33 against 0.75 and 0.63) and
all of it for XOR (0.29 against 0.30). The direction of the operand's own input line and the direction of
the two lines the gate does not read give the same numbers to within 0.06, so the half that is missed is
not a part that belongs to the variable. Held from layer 24 to the last, the edit reproduces 0.63, 0.66 and
0.49. For AND and OR the scale for that is the 0.85 and 0.68 which an edit could reach if its effect on the
output did not depend on the other inputs. For XOR such an edit could reach 0.06, and the held edit reaches
0.49. The layers after the edit combine the edited coordinate with the other operand, which is what the
table by cell showed (+1.61 when the other operand is 0, −0.65 when it is 1). So the role's direction is
one that the later computation reads the operand from, and not only one along which the answer can be
pushed.

What the edit leaves out is then of two kinds. Part of the operand's own contribution is not along the
class-mean direction: for AND the held edit reproduces 0.62 of a change of which 0.85 depends on the
operand alone. And the part of the real change that depends on other inputs is reproduced only as far as
the later layers rebuild it from the edited coordinate, which for XOR is about half. No edit of an operand
along a fixed direction that I tried reproduces more than 0.66 of the real change.

An earlier version of this section, before the referee's report, said that the model holds "one axis that
counts the operands" and that an edit along it was a variable found. Both halves were too strong. The
shared direction is real and it is what the edits act on, but the state also holds one direction per
input line that the role-averaged cosines could not see, and an edit that passes the two-set test with
0.67 against 0.00 reproduces 0.62 of what the real change does.

### A gate whose operands are not interchangeable

AND, OR and XOR do not care which operand is which, so they cannot show whether the shared direction is
one count or two roles written alike. A gate that is 1 only when its first operand is 1 and its second is
0 can (`GT`; its mirror image is `LT`). The prompt for this run describes five gates and has six solved
examples, and the test circuits are all 384 one-gate circuits with GT or LT over four inputs.

The model does GT partly, and it does it as it does AND and OR. It is right on 0.75 of the GT prompts:
0.96 in the cell where the answer is 1, and 0.86, 0.65 and 0.52 in the cells (0,1), (0,0) and (1,1). The
mean logit difference in the cells (0,0), (0,1), (1,0), (1,1) is −0.34, −1.03, +0.92 and −0.30. The first
operand raises it and the second lowers it by about as much, and the interaction is −0.54, the sign that GT
needs. Taken apart exactly, the logit difference has 0.32 of its variance in the first operand, 0.36 in the
second and 0.07 in the pair, where the gate itself has a third in each, and a quarter in sets with an unused
input. So GT is answered mostly as the first operand minus the second. LT is not computed: the model's
answer is 0 almost everywhere (it is right on 0.04 of the prompts of the one cell where the answer is 1).
Three of the six solved examples end in an LT gate with the answer 0 and none ends in GT, so the model
could be reading "LT, answer 0" off the examples; the second draw of examples at the end of this section
shows that this is not the reason.

GT separates the two readings of "one shared direction". The exact decomposition gives, for every gate
line, the term of each operand's own value. The table compares that term between two gate lines, which
share no prompt (cosines). The rows for GT are from this section's prompt; the rows for AND are from the
one-gate run of the sections above, whose prompt describes three gates and has four solved examples. In
the layers shown, the rows for OR differ from those for AND by at most 0.06, and those for XOR by at most
0.13 up to layer 28:

| the two terms belong to | L8 | L16 | L20 | L22 | L24 | L26 | L28 | L32 |
|---|---|---|---|---|---|---|---|---|
| GT: the same input line in the same slot | +0.99 | +0.98 | +0.98 | +0.96 | +0.91 | +0.90 | +0.91 | +0.91 |
| GT: the same input line in the other slot | +0.98 | +0.98 | +0.97 | +0.91 | +0.25 | +0.19 | +0.03 | −0.21 |
| GT: another input line in the same slot | +0.27 | +0.45 | +0.51 | +0.53 | +0.59 | +0.61 | +0.65 | +0.72 |
| GT: another input line in the other slot | +0.27 | +0.45 | +0.51 | +0.50 | +0.02 | −0.01 | −0.11 | −0.31 |
| AND: the same input line in the same slot | +0.99 | +0.99 | +0.97 | +0.93 | +0.91 | +0.91 | +0.91 | +0.92 |
| AND: the same input line in the other slot | +0.99 | +0.99 | +0.97 | +0.93 | +0.88 | +0.89 | +0.90 | +0.92 |
| AND: another input line in the same slot | +0.24 | +0.59 | +0.50 | +0.52 | +0.63 | +0.67 | +0.75 | +0.82 |
| AND: another input line in the other slot | +0.24 | +0.59 | +0.50 | +0.52 | +0.62 | +0.66 | +0.75 | +0.82 |

![an operand's own term compared between gate lines](figures/lm_roles.png)

From layer 8 to layer 20 the term belongs to the input line. It is the same vector whichever slot names
the line (0.97 to 0.98) and a different one for another line (0.22 to 0.51), and it is the same under GT as
under LT (cosine between the two prompts that differ in the gate word alone: 0.98 to 0.99 at layers 8 to
16). This is the code of the assignment again, which the swap test found idle. Between layer 22 and layer
24 the term comes to depend on the slot. An input line's term as first operand and its term as second
operand, nearly the same vector until then, are nearly unrelated from layer 24 on (0.25 at layer 24, 0.03
at layer 28, −0.21 at layer 32), while its term in one slot keeps its direction from one gate line to the
next (0.90 to 0.91). Two different input lines in the same slot share a part of that direction and not all
of it: their cosine is 0.59 to 0.72 at layers 24 to 32, less than for one line in one slot and more than
for one line in the two slots. The two slots do not become opposite either. One direction read with
opposite signs by the two roles would give −1 in the second and fourth rows; the model has −0.21 and −0.31
at layer 32. For AND the two slots give the same numbers to within 0.03 at every layer shown.

So from layer 24 on the answer tokens hold the value of the gate's first operand and the value of its
second operand along two directions, each of them shared in part by the variables that can fill the role.
For AND, OR and XOR the model writes the two roles along one direction, and what stands there is a count;
for GT it writes them along two. The count belongs to those gates and not to the way the model holds
operands.

Edits at the answer tokens agree, with the same shortfall as for AND and OR. On the 140 GT prompts that the
model answers correctly I held the coordinate along a role's class-mean direction at the other class's
value, from a starting layer to the last, as in the section above:

| direction of the edit | answers that change where they should | where they should stay | slope against the real change | correlation with the real change |
|---|---|---|---|---|
| first operand, from layer 0 | 0.36 (75) | 0.03 (65) | 0.37 | 0.81 |
| first operand, from layer 24 | 0.37 (75) | 0.04 (65) | 0.43 | 0.79 |
| second operand, from layer 0 | 0.26 (71) | 0.03 (69) | 0.34 | 0.75 |
| second operand, from layer 24 | 0.32 (71) | 0.05 (69) | 0.38 | 0.77 |
| an unused input, from layer 24 | – | 0.04 (140) | 0.26 | 0.47 |
| random direction, first operand's step, from layer 24 | 0.01 (75) | 0.02 (65) | 0.02 | 0.11 |
| the prompt with the first operand really flipped | 0.75 (75) | 0.23 (65) | 1 | 1 |
| the prompt with the second operand really flipped | 0.65 (71) | 0.14 (69) | 1 | 1 |

The last column is the correlation, across the test prompts, between the edit's shift of the logit
difference and the real shift. The two edits move the output in opposite directions, as the two roles
should. Pushing the first operand towards 1 raises the logit difference (by 0.50 and 0.35 in the two cells
where it is 0), and pushing the second operand towards 1 lowers it (by 0.74 and 0.70). Each changes answers
almost only where they should change (0.26 to 0.37 of them, against 0.03 to 0.05 of the answers that should
stay), and nothing before layer 24 is needed. But the really flipped prompts change 0.75 and 0.65 of those
answers, and each edit reproduces 0.34 to 0.43 of the real change of the logit difference, less than for
AND and OR (0.62 and 0.65 for the first operand there). It also leaves out what makes the gate a gate. Setting the second operand to 0
really moves the logit difference by +2.06 when the first operand is 1 and by +0.82 when it is 0; the edit
moves it by +0.69 and +0.65. The edit adds the role's contribution and does not make it depend on the other
operand. The two rows for the really flipped prompts also show how unevenly the model does this gate: where
the answer should stay, the model's own answer changes on 0.23 of the prompts when the first operand is
flipped and on 0.14 when the second is.

The swap in parts of the previous section divides the state for GT as it does for AND. With the first
operand flipped, the operand's own term reversed after layer 28 reproduces 0.75 of the real change, the
pair term 0.15, and the two together 0.89; after layer 24 the numbers are 0.47, 0.10 and 0.58, of the
0.66 that the whole state reproduces there. The two terms together, reversed after layer 28, change 0.81
of the 75 answers that should change and 0.17 of the 65 that should stay, where the really flipped prompt
changes 0.75 and 0.23. At the output 0.73 of the real change depends on the first operand alone and 0.17 on
the pair. So for GT the held edit along the role's class-mean direction, at 0.37 to 0.43, reproduces about
half of what an edit could reach if its effect did not depend on the other inputs, where for AND and OR it
reproduced 0.62 of 0.85 and 0.65 of 0.68.

I repeated the run with a second draw of the six solved examples, in which GT and LT each end two
examples, once with the answer 1 and once with 0. GT accuracy is 0.78 (0.68 in the cell where the answer is
1; mean logit difference −0.56, −0.87, +0.36 and −0.18 in the four cells). LT is still not computed: the
logit difference is negative in all four cells (−0.78, −0.45, −1.01, −0.59), and the model is right on 0.14
of the prompts of the cell where the answer is 1. The operands move the LT logit in the right directions
and by too little. So the failure on LT is not caused by the one feature of the first draw that could have
explained it, the three examples that end in LT with the answer 0; two draws do not show that no choice of
examples would repair it. For GT the geometry repeats in its main point and not in its end point. The term of an input line's own value is the same
vector in either slot up to layer 22 (0.95 to 0.98) and separates by slot at layer 24 (0.45, and 0.31 at
layer 28), while another input line in the same slot comes to share it (0.47 at layer 24, 0.56 at layer
32). The two slots of one line end up unrelated (+0.09 at layer 32) where the first draw has −0.21. Held
from layer 0, the edit along the first operand's direction changes 0.47 of the 69 answers that should
change and 0.11 of the 75 that should stay (slope 0.53 against the real change, correlation 0.83), the edit
along the second operand's changes 0.24 of 58 and 0.02 of 86 (slope 0.26, correlation 0.63), and a random
direction changes 0.02 and 0.01.

### Two levels: a weighted count of the inputs

With a second level the question is whether the model forms the middle variable. I took the two forms in
which the two gates differ, `out = OR(AND(a, b), c)` and `out = AND(OR(a, b), c)`, and ran every prompt of
this kind over three inputs, unedited: 6 ordered choices of the lines of `a` and `b`, both orders of the
last gate's operands, 8 assignments, 192 prompts. (With two equal gates the circuit is a three-input AND or
OR and needs no middle variable.) The model answers 0.87 of them correctly, 0.90 and 0.84 by form; 7
prompts have a logit difference of exactly 0.

Every assignment is present, so the logit difference over the 8 prompts of a group is an exact sum of seven
terms, one for each non-empty subset of the three inputs, as in the one-gate decomposition above. A
coefficient is multiplied by −1 for every input of its subset that is 1, so a negative coefficient of a
single input means that the input being 1 raises the logit difference. The table gives the mean and the
standard deviation of each coefficient over the 12 groups of a form, next to the coefficients of the
circuit's own answer:

| | a | b | c | ab | ac | bc | abc | share of the variance in a, b, c alone |
|---|---|---|---|---|---|---|---|---|
| OR(AND(a, b), c): model | −0.68 ± 0.13 | −0.72 ± 0.18 | −0.89 ± 0.21 | +0.06 ± 0.15 | −0.05 ± 0.15 | −0.04 ± 0.15 | +0.08 ± 0.08 | 0.96 |
| OR(AND(a, b), c): circuit | −0.125 | −0.125 | −0.375 | +0.125 | −0.125 | −0.125 | +0.125 | 0.73 |
| AND(OR(a, b), c): model | −0.56 ± 0.12 | −0.56 ± 0.11 | −0.79 ± 0.20 | −0.14 ± 0.09 | −0.12 ± 0.07 | −0.12 ± 0.10 | −0.10 ± 0.09 | 0.94 |
| AND(OR(a, b), c): circuit | −0.125 | −0.125 | −0.375 | −0.125 | +0.125 | +0.125 | +0.125 | 0.73 |

![two-level circuits: the logit difference as a sum over subsets of the inputs](figures/lm_depth2.png)

The model's logit difference is close to a weighted count of the inputs that are 1: 0.96 and 0.94 of its
variance is in the three single-input terms, where the circuit's answer has 0.73. The terms that make a
gate a gate are small. Each of the three pair terms has opposite signs in the two forms. The pair term of
`a` and `b` is the one that belongs to the middle gate: in the circuit it is +0.125 when the middle gate is
AND and −0.125 when it is OR, as large as the terms of `a` and `b` themselves. In the model it is +0.06 and
−0.14. The two forms differ in both gate words, and between them the term moves the right way on average,
by 0.20 (standard deviation 0.19 over the 12 pairs of groups). In the circuit that move is as large as the
two forms' terms of `a` added together (0.25 and 0.25); in the model it is 0.16 of them (0.20 of 1.24).
The move depends on which input lines the middle gate reads. It is +0.43 when the gate reads the first two
input lines, −0.02 when it reads the first and the third, and +0.19 when it reads the second and the third;
the order of the two lines and the slot of the middle gate in the last gate's line matter little, and 0.90
of the variance of the 12 moves lies between the three pairs of lines. The other two pair terms are near
zero in the first form (−0.05 and −0.04) and have the wrong sign in the second (−0.12 each).

A weighted count gets most of these prompts right because each circuit is a threshold of one. Give `a`
and `b` the weight 1 and `c` a weight w between 1 and 2. Then OR(AND(a, b), c) is 1 exactly when
a + b + w·c is above a threshold that lies between 1 and w, and AND(OR(a, b), c) exactly when it is above
one that lies between 2 and 1 + w. Any w above 1 will do, but the window for the threshold is only w − 1
wide, and the model gives `c` 1.2 to 1.4 times the weight of `a` or `b`. In the model's own units, with
its single-input terms as the weights, all eight cells of the first form are on the right side of zero if
the form's mean logit difference lies between +0.52 and +0.85, and those of the second form if it lies
between −0.79 and −0.32. The model's means are +0.56 and −0.10. So the gate words move the threshold the
right way, by 0.65 (0.53 of the summed terms of `a`, where the circuits' answers have 1), and not far
enough: the first form is just inside its window and the second is outside by 0.23. The cells show it
(the second column is the count with w = 1.5):

| a, b, c | a + b + 1.5c | OR(AND(a, b), c): answer | mean logit difference | right | AND(OR(a, b), c): answer | mean logit difference | right |
|---|---|---|---|---|---|---|---|
| 0, 0, 0 | 0 | 0 | −1.69 | 1.00 | 0 | −2.48 | 1.00 |
| 1, 0, 0 | 1 | 0 | −0.49 | 0.79 | 0 | −0.65 | 0.88 |
| 0, 1, 0 | 1 | 0 | −0.44 | 0.79 | 0 | −0.66 | 1.00 |
| 0, 0, 1 | 1.5 | 1 | +0.11 | 0.62 | 0 | −0.22 | 0.62 |
| 1, 1, 0 | 2 | 1 | +1.30 | 1.00 | 0 | +0.23 | 0.25 |
| 1, 0, 1 | 2.5 | 1 | +1.42 | 1.00 | 1 | +0.73 | 1.00 |
| 0, 1, 1 | 2.5 | 1 | +1.51 | 1.00 | 1 | +0.74 | 1.00 |
| 1, 1, 1 | 3.5 | 1 | +2.74 | 1.00 | 1 | +1.53 | 1.00 |

In each circuit the cell where only `c` is 1 and the cell where `a` and `b` are 1 and `c` is 0 have the
same answer. In the first circuit that answer is 1, and `c` alone is the cell with the smallest count
among those whose answer is 1. The model has it at +0.11, on the right side by a thin margin, and right
on 0.62 of the prompts. In the second circuit the answer is 0, and `a` and `b` together are the cell with
the largest count among those whose answer is 0. The model has it at +0.23, on the wrong side by as much
as the form's mean is outside its window, and right on 0.25. That is the one cell of the 16 whose mean is
on the wrong side of zero. The right panel of the figure shows that the mean logit difference of each
cell lies close to what the three single-input terms give.

With a second draw of the four solved examples the accuracy is 0.82, the share of the variance in single
inputs is 0.93 and 0.92, and the same two cells are the worst, with the forms exchanged. The first form's
weights are nearly equal there (`c` has 1.07 to 1.10 times the weight of `a` or `b`), its window is 0.10
wide (+0.72 to +0.82) and its mean is +0.25, so `c` alone is on the wrong side (−0.51, right on 0.33). The
second form's mean is just inside its window (−0.10, in −0.52 to −0.08), and `a` and `b` together are
right on 0.50.

The two things the gate words do are not equally secure. The threshold moves the right way in every one of
the 12 pairs of groups in both draws, by 0.53 of the summed terms of `a` in the first and 0.31 in the
second, where the circuit has 1. The pair term moves the right way in 10 of the 12 pairs of groups in the
first draw and in 6 in the second, but the 12 are not 12 independent cases. They are three pairs of input
lines, each in two orders and with two slots for the middle gate, and 0.90 and 0.85 of the variance of the
12 moves lies between the pairs of lines. By pair of lines the move is +0.43, −0.02 and +0.19 in the first
draw and +0.36, +0.02 and −0.12 in the second. With the three pairs of lines as the units, the mean move
is 0.20 ± 0.13 in the first draw and 0.09 ± 0.14 in the second, 1.5 and 0.6 standard errors from zero.
(An earlier version of this paragraph gave 3.4 and 1.3 standard errors, which counted the 12 pairs of
groups as independent.) What the two draws share is one middle gate: when it reads the first two input
lines, the pair term moves the right way in all four of its pairs of groups in both draws. (The move is
the difference between the pair term with an AND and with an OR on those lines, and it is about the same
in the two draws. The pair terms themselves are not: the second draw has in addition an interaction of
AND's sign under both words, so the OR's pair term is near zero there. The table of the interaction by
gate word, under the edit test, shows both.) For the other
two middle gates the pair term, which averages over `c`, shows the gate word shifting the threshold and
nothing more that holds in both draws. By the value of `c` the gate on the first and third line shows a
difference as well, of opposite signs at the two values; the edit test below takes it up.

The states on the way could still hold the middle gate's value without the answer using it. The same
decomposition says how much room there is for one, at any token. A token that holds the value of AND(a, b)
on a direction d has the terms −d/4 for `a`, −d/4 for `b` and +d/4 for the pair; for OR(a, b) the pair term
is −d/4. So the pair term with AND as the middle gate, minus the pair term with OR on the same lines,
contains d/2, and whatever the token holds about the pair that does not depend on the gate word cancels.
Call that difference D. Three things about D need no further assumption. The table gives their range over
layers 24, 28 and 32, for the two draws of the solved examples:

| token | solved examples | length of D over the summed terms of `a` | the same difference for the pair `a`, `c`: its length over D's | D for middle gates on different input lines: cosine | on the same two lines in the other order: cosine |
|---|---|---|---|---|---|
| end of the middle gate's line | first draw | 0.25 to 0.30 | 0.90 to 0.96 | +0.14 to +0.32 | +0.70 to +0.79 |
| end of the middle gate's line | second draw | 0.26 to 0.34 | 0.85 to 0.88 | +0.28 to +0.32 | +0.75 to +0.78 |
| token that names the middle gate in the last gate's line | first draw | 0.22 to 0.27 | 0.93 to 0.99 | +0.09 to +0.12 | +0.53 to +0.66 |
| token that names the middle gate in the last gate's line | second draw | 0.24 to 0.31 | 0.92 to 0.97 | +0.14 to +0.16 | +0.56 to +0.68 |
| last prompt token | first draw | 0.16 to 0.23 | 0.95 to 1.02 | +0.07 to +0.15 | +0.77 to +0.84 |
| last prompt token | second draw | 0.34 to 0.37 | 1.00 to 1.09 | +0.07 to +0.22 | +0.77 to +0.80 |

D is short: 0.16 to 0.37 of the summed terms of `a`, where a token that held the gate's value and nothing
else about `a` would have 1. D is also about as long as what the gate word does to a pair term that the middle
gate does not compute: the same difference taken for the pair of `a` and `c` is 0.85 to 1.09 as long, and
for `b` and `c` 0.91 to 1.05. A stored value of the gate of `a` and `b` has no such term, so most of D need
not be the gate's value. This comparison is clean only at the end of the middle gate's line, where the
last gate's line has not been read and D can come only from the middle gate's word. There the difference
for `a` and `c` is 0.85 to 0.96 as long as D and that for `b` and `c` 0.91 to 1.04, so D is the longer one
in most cells, by 18 per cent at most. The
two groups of a pair differ in both gate words, so at the other two tokens D also holds whatever depends
on the last gate's word, and at the last prompt token a state that held the circuit's answer and nothing
else would give exactly 1: the 0.95 to 1.09 measured there bound nothing. And D is not one direction. For
two middle gates on different input lines its cosine is +0.07 to +0.32, against +0.53 to +0.84 for the
same two lines in the other order. The small model of Part 1 keeps a gate's value on one direction
whatever its operands; this model has nothing of that kind at these tokens. The gate word shapes the pair
term late. At layers 8 to 16, at the three tokens and in
both draws, the cosine between the pair term of the AND version of a prompt and that of the OR version is
+0.85 to +0.97, and the part that depends on the gate word is 0.24 to 0.57 as long as the term. At layers
24 to 35 the cosine is +0.53 to +0.89 and that part is 0.48 to 0.94 as long as the term; layer 20 lies
between. The pair of the gate's operands is not special either: at the end of the middle gate's line at
layer 24 the pair terms ab, ac and bc each hold 0.10 or 0.11 of the variance.

These three facts bound a stored value and do not exclude a small one that uses a direction of its own for
every pair of lines. A fourth statistic looks for it and needs an assumption. If the token holds the gate's
value, and if what the inputs contribute themselves is orthogonal to D, the terms of `a` and of `b`, added
over the two gate words, have the component 1 along D in units of its length, and the term of `c` has 0;
for a token that holds the circuit's answer the three numbers are 1, 1 and 3. `checks.py geometry` plants
both cases, and a third in which the inputs' own contributions overlap with the gate's direction and the
numbers come out as 1.80, 1.80 and 1.12, so a state that holds the gate's value can miss the pattern. (I
did not plant the opposite error, a state without the value that shows the pattern.) Computed as a
ratio of sums over the pairs of groups, at the end of the middle gate's line at layers 28 and 32, the
components of `a` and `b`, then of `c`, are +0.14, +0.25; +0.38 and −0.12, −0.18; +0.79 in the first draw
and +0.43, +0.43; −0.02 and +0.39, +0.26; −0.09 in the second. With the gate-word part of the ac or the bc
term in D's place, which is the scale of what means nothing, the numbers reach −0.73 to +0.55 in the first
draw and −0.01 to +0.25 in the second. The gate's second operand, the other token of its line where a
probe reads the gate's value, comes nearest to the pattern, in the second draw: +0.22, +0.78; +0.13 and
+0.53, +0.77; +0.15 at layers 28 and 32, where the same control reaches +0.63. In the first draw that token
has +0.34, +0.37; +0.16 and +0.24, +0.00; +0.03, against a control that reaches +0.81. So the first draw
shows nothing. The second shows part of the pattern. Six of its eight numbers for the gate's two inputs
are larger than every control value at their token: all four at the end of the line (+0.26 to +0.43,
against a control that reaches +0.25) and those of `b` at the second operand (+0.78 and +0.77, against
+0.63; those of `a`, +0.22 and +0.53, are inside the control's range), while `c` has −0.09 to +0.15. At
the end of the line that is what a code of the gate's value at about four tenths of its full size would
give. I do not count it as a finding of one. These ratios have no standard error, the first draw's
controls show that a ratio of this size can mean nothing, and the edit below moves this token along D
without moving the answer. So the fourth statistic leaves a partial code of the gate's value on its own
line open in the second draw and does not show one.

The test that needs no assumption about the geometry is an edit. If a token held the middle gate's value
along D and the answer were computed from it, moving the token along D would change the answer where the
last gate lets the middle gate through (an OR whose other operand is 0, an AND whose other operand is 1)
and leave it where the last gate hides it. On all 192 prompts I held a token at every layer at its
unedited state plus or minus 2D, which is what changing a stored value would add, with the sign that
writes the gate's other value. The table gives the mean change of the logit difference towards the value
written, for the two draws of the solved examples (standard errors 0.01 to 0.03 for the edits). The last
three rows are the unedited model, and they set the scale. Flipping `a` moves the logit difference whether
or not the middle gate changes with it, because `a` is counted either way. What a stored value of the gate
could carry is the difference between the two cases. I took it within each set of four prompts that
differ only in `a` and `b`, where it is the interaction of `a` and `b` with the sign of the gate:

| what is added or written | at which token | first draw: the last gate reads the middle gate | hides it | second draw: reads it | hides it |
|---|---|---|---|---|---|
| 2D | end of the middle gate's line | +0.00 | +0.03 | −0.01 | −0.00 |
| 4D | end of the middle gate's line | +0.03 | +0.05 | −0.00 | +0.01 |
| a random direction as long as 2D | end of the middle gate's line | +0.01 | +0.02 | −0.01 | −0.00 |
| the token's state from the prompt with `a` flipped | end of the middle gate's line | +0.07 | +0.09 | +0.03 | +0.03 |
| 2D | the gate's second operand and the end of its line | +0.05 | +0.05 | +0.04 | +0.04 |
| a random direction as long as 2D | the gate's second operand and the end of its line | −0.00 | +0.01 | +0.01 | +0.01 |
| the class-mean difference of the gate's value | the gate's second operand and the end of its line | +0.27 | +0.28 | +0.22 | +0.20 |
| 2D | the token that names the middle gate in the last gate's line | −0.02 | −0.01 | −0.01 | −0.01 |
| a random direction as long as 2D | the token that names the middle gate in the last gate's line | −0.01 | −0.01 | −0.01 | +0.00 |
| nothing: `a` is really flipped in the prompt, where that changes the gate | – | +1.34 | +1.53 | +1.25 | +1.16 |
| nothing: `a` is really flipped, where the gate stays as it is | – | +0.99 | +1.09 | +1.17 | +0.90 |
| the difference of the last two rows: the part of the real change that goes with the gate | – | +0.35 ± 0.12 | +0.44 ± 0.17 | +0.08 ± 0.22 | +0.26 ± 0.15 |

Most of what flipping `a` does has nothing to do with the gate: of the 1.2 to 1.5 by which the logit
difference moves where the gate changes, 0.9 to 1.2 is there where the gate stays. The part that goes with
the gate is 0.39 ± 0.11 in the first draw and 0.17 ± 0.16 in the second, with the 24 groups of prompts as
the units. It is twice the move of the pair term described above, so it belongs mainly to one middle gate
as well. The next table gives it by the pair of input lines that the middle gate reads and by the middle
gate's word. A group is the 8 prompts with the same two gate words, the same lines and the same operand
slot, and each cell of the table has four groups (32 prompts). The part is counted positive when the
interaction of `a` and `b` has the sign that the gate's word gives it; its standard errors are over the
four groups, and the edits have standard errors of 0.01 to 0.02 over the 32 prompts:

| solved examples | the middle gate reads | middle gate | the part of the real change that goes with the gate | where the last gate reads the gate | where it hides it | 2D at the end of the line | 2D at the line's two tokens | 2D at the naming token |
|---|---|---|---|---|---|---|---|---|
| first draw | the first and second input line | AND | +1.00 ± 0.12 | +1.16 ± 0.24 | +0.84 ± 0.03 | +0.02 | +0.05 | −0.02 |
| first draw | the first and second | OR | +0.70 ± 0.05 | −0.12 ± 0.05 | +1.53 ± 0.13 | +0.00 | +0.01 | −0.03 |
| first draw | the first and third | AND | −0.19 ± 0.12 | +0.03 ± 0.28 | −0.41 ± 0.09 | +0.02 | +0.03 | −0.01 |
| first draw | the first and third | OR | +0.09 ± 0.08 | −0.22 ± 0.08 | +0.41 ± 0.08 | +0.04 | +0.07 | +0.01 |
| first draw | the second and third | AND | −0.11 ± 0.14 | +0.44 ± 0.08 | −0.66 ± 0.31 | −0.02 | +0.04 | −0.03 |
| first draw | the second and third | OR | +0.86 ± 0.03 | +0.81 ± 0.08 | +0.91 ± 0.09 | +0.03 | +0.11 | +0.00 |
| second draw | the first and second input line | AND | +1.59 ± 0.31 | +2.03 ± 0.53 | +1.16 ± 0.13 | −0.03 | +0.02 | +0.00 |
| second draw | the first and second | OR | −0.16 ± 0.14 | −1.00 ± 0.18 | +0.69 ± 0.12 | −0.02 | +0.02 | −0.01 |
| second draw | the first and third | AND | +0.33 ± 0.10 | +0.41 ± 0.15 | +0.25 ± 0.15 | −0.00 | +0.05 | −0.01 |
| second draw | the first and third | OR | −0.25 ± 0.03 | −0.72 ± 0.06 | +0.22 ± 0.03 | +0.03 | +0.07 | −0.02 |
| second draw | the second and third | AND | −0.66 ± 0.05 | −0.25 ± 0.14 | −1.06 ± 0.12 | −0.03 | +0.02 | −0.03 |
| second draw | the second and third | OR | +0.17 ± 0.08 | +0.03 ± 0.12 | +0.31 ± 0.19 | +0.02 | +0.07 | +0.00 |

The comparison that carries weight is the gate on the first two input lines, with the two gate words
together. (The two forms differ in both gate words at once: with an AND in the middle the last gate is an
OR, and the other way round. So "the gate's word" stands for the form here and in the rest of this
section, and these prompts cannot separate the middle gate's word from the last gate's.) D is the part
of the pair term that changes with the gate's word, so what an edit along D could
move is the difference that the word makes, and the first two lines are the only pair on which the output
has such a difference, taken over both values of `c`, in both draws. The next table gives the interaction of `a` and `b` in the logit
difference for that gate, counted with AND's sign under both words; the part of the table above is this
number with the sign of the word. The standard errors are over the four groups of a cell and, in the last
two columns, over the four pairs of groups that differ only in the form:

| solved examples | value of `c` | AND in the middle | OR in the middle | half the difference between the words | mean of the two words |
|---|---|---|---|---|---|
| first draw | 0 | +1.16 ± 0.24 | −1.53 ± 0.13 | +1.34 ± 0.17 | −0.19 ± 0.08 |
| first draw | 1 | +0.84 ± 0.03 | +0.12 ± 0.05 | +0.36 ± 0.04 | +0.48 ± 0.02 |
| first draw | both | +1.00 ± 0.12 | −0.70 ± 0.05 | +0.85 ± 0.08 | +0.15 ± 0.05 |
| second draw | 0 | +2.03 ± 0.53 | −0.69 ± 0.12 | +1.36 ± 0.29 | +0.67 ± 0.25 |
| second draw | 1 | +1.16 ± 0.13 | +1.00 ± 0.18 | +0.08 ± 0.06 | +1.08 ± 0.14 |
| second draw | both | +1.59 ± 0.31 | +0.16 ± 0.14 | +0.72 ± 0.16 | +0.88 ± 0.18 |

Suppose the difference that the word makes came from a stored value of the gate, entering the output as a
term proportional to that value. The interaction would then have the term's size, with a plus sign under
an AND and a minus sign under an OR, and half the difference between the words would be that size,
averaged over the two forms: it is what writing the gate's other value should move. It is +0.85 ± 0.08
and +0.72 ± 0.16, about the same in the two draws. The mean of the two words is an interaction that the
word does not change, and that is what differs between the draws (+0.15 and +0.88). The part per word
counts it for the AND and against the OR, which is why the OR's part is −0.16 in the second draw. (An earlier
version of this paragraph concluded from the −0.16 that in the second draw only the AND shows in the
output, and rested the test on the cell with the AND. The seventh referee pointed out that the −0.16 is
the mean of +0.69 where `c` is 0 and −1.00 where `c` is 1, and that where `c` is 0 the OR's interaction
has OR's sign in both draws.) Against the +0.85 and +0.72, moving the tokens along D shifts the logit
difference by −0.03 to +0.05 in the cell with the AND and by −0.03 to +0.02 in the cell with the OR.
(If an AND's value and an OR's value lay on two different directions, D would hold half of each and 2D
would write half a value. The edit of twice the length at the end of the line covers that case: it
shifts the logit difference by +0.03 ± 0.02 and +0.05 ± 0.02 in the first draw, with the AND and with the
OR, and by −0.04 ± 0.02 and −0.02 ± 0.01 in the second. The eighth referee made this check.)
Where `c` is 0, which is where the words differ most (+1.34 and +1.36), the shifts are −0.02 to +0.05
under either word (16 prompts per word and draw); where `c` is 1 they are −0.05 to +0.08, against +0.36
and +0.08. For the gates on the other two pairs of lines the word makes no difference, taken over both
values of `c`, that holds in both draws (half the difference is −0.05 and +0.04 for the first and third
line and +0.38 and −0.24 for the second and third). By the value of `c` the gate on the first and third
line does show one in both draws, with opposite signs: half the difference is +0.22 ± 0.12 and
+0.31 ± 0.08 where `c` is 0, and −0.31 ± 0.08 and −0.23 ± 0.06 where it is 1 (four pairs of groups). A
stored value that entered the output with these sizes would be shifted towards the value written where
`c` is 0 and away from it where `c` is 1. The edits shift the logit difference by −0.01 to +0.08 where
`c` is 0 and by −0.02 to +0.08 where it is 1 (both words, the three places, both draws; standard errors
0.01 to 0.03 over 16 prompts). The shifts are about the same at both values of `c` and do not follow
the difference, so the test reads the same way for this gate. It has less margin there: the largest shift is
+0.08 where the difference is +0.22 and +0.31. For the gate on the second and third line a difference
at one value of `c` shows in one draw at a time (+0.67 ± 0.02 where `c` is 0 in the first draw,
−0.52 ± 0.10 where it is 1 in the second), so the test says nothing about that gate that both draws
show. (An earlier version of this paragraph said that the difference for the first and third line
cancels over `c` and that the test therefore says nothing about that gate either. The eighth referee
pointed out that a difference with the same sign in both draws at each value of `c` is something that
both draws show.) Pooled over the three pairs of lines, with the pairs as the
units, the part that goes with the gate is 1.5 standard errors from zero in the first draw and 0.6 in the
second, so the pooled columns of the first table would show little by themselves.

The part that goes with the gate is not read the way the circuit says either. In the circuit the whole
change goes with the gate where the last gate reads it, and nothing changes where the last gate hides
it. Take the gate on the first two lines. With an AND in the middle the part is +1.16 and +2.03 (first
and second draw) where the last gate reads the gate, and still +0.84 and +1.16 where it should hide it.
With an OR in the middle the part is −0.12 and −1.00 where the last gate reads the gate, which is absent
in one draw and reversed in the other, and +1.53 and +0.69 where the last gate hides it. So with an AND
most of the part is still there where the circuit has none, and with an OR the part is where the circuit
has none and missing where the circuit has it. (Pooled over the two words it is +0.52 where the gate is
read against +1.19 where it is hidden, and +0.52 against +0.92. An earlier version of this paragraph gave
only these pooled numbers; the sixth referee pointed out that they average two opposite patterns.)

The two forms test different things here. An OR as the last gate reads the middle gate where `c` is 0,
and an AND as the last gate hides it there. So with an AND in the middle, the prompts where the last gate
reads the gate are the prompts where `c` is 0, and a part that is larger there is what the circuit
predicts and also what a dependence on `c` alone would give. With an OR in the middle the two come apart.
There the part is larger where the last gate hides the gate than where it reads it, by 1.66 ± 0.16 and
1.69 ± 0.12 for the gate on the first two lines and by 0.62 ± 0.00 and 0.94 ± 0.08 for the gate on the
first and third (four groups each), where the circuit has it larger where the gate is read. For the gate
on the second and third lines the OR form shows no difference between the two (0.09 ± 0.16 and
0.28 ± 0.28): in the first draw the part is there where the gate is read (+0.81 ± 0.08) and also where
the circuit has none (+0.91 ± 0.09), and in the second draw neither is clear (+0.03 ± 0.12 and
+0.31 ± 0.19). A model that computed the circuit would have the part where the last gate reads the gate
larger than the part where it hides it in every group. Over the 12 groups with an AND in the middle the
first minus the second is +0.61 ± 0.20 and +0.61 ± 0.19 (positive in 9 and in 10 groups), which is the
circuit's sign, and over the 12 groups with an OR it is −0.79 ± 0.21 and −0.97 ± 0.20 (positive in 2 and
in 1). (An earlier version gave the mean over all 24 groups, −0.09 ± 0.20 and −0.18 ± 0.21, which
averages these two opposite patterns; the eighth referee pointed that out.) So with an OR in the middle
the last gate does not treat the interaction as the value of a variable. That is shown for the gates on
the first two lines and on the first and third; for the gate on the second and third lines the OR form
shows no contrast. With an AND in the middle the contrast has the circuit's sign, and as said it cannot
be told from a dependence on `c`.

For the gate on the first two lines the same thing is simpler to say by cell. The two circuits give
different answers in two cells of the inputs: `a` and `b` are 1 and `c` is 0, or `a` and `b` are 0 and
`c` is 1. In the first of these the model's mean logit difference differs between the forms by
2.00 ± 0.17 and 1.72 ± 0.39 (taken within the four pairs of groups that differ only in the form, with
the standard error over the four), and it is on the right side of zero under both forms in both draws.
In the second it differs by 0.59 ± 0.13 and 0.53 ± 0.06, which is inside or below the range of the three
cells with `c` 1 in which both circuits answer 1 (0.44 to 1.16 and 0.78 to 1.28). With an OR in the
middle the right answer in that cell is 0, and no prompt of the cell has a negative logit difference in
either draw: in the first draw two of the four are exactly zero and the mean is +0.16 ± 0.09, in the
second all four are positive. These are the two cells that lie between the two circuits' thresholds in
the account above. The gate words move one of them, and that one has `c` 0, where an AND in the middle is
read and an OR in the middle is hidden. That most of the difference between the words is where `c` is 0
(+1.34 and +1.36, against +0.36 and +0.08 where `c` is 1) says this again and is not a second fact: the
cell with `a` and `b` 1 gives 0.74 and 0.63 of the difference where `c` is 0.

What departs from the circuit is the other half. The circuit has the same difference between the words
at both values of `c`, and where `c` is 1, where the last gate should read an OR in the middle, the model
has little of it. That shows that an OR in the middle is not read where it should be. About an AND in
the middle it shows nothing: where `c` is 0 the last gate reads the AND, a difference that lies there is
the circuit's own pattern, and with an AND on the first two lines the mean logit difference has the
right sign in all eight cells in both draws. What this section has against the circuit's reading under
an AND is the interaction that stays where the last gate hides the gate (+0.84 and +1.16), and a value
that is added to the answer without being gated gives exactly that. (An earlier version of these two
paragraphs said, for all three
pairs of lines, that the interaction depends on the value of `c` and not on the last gate. The seventh
referee pointed out that the form with an AND in the middle cannot tell the two apart, that the form with
an OR shows nothing for the second and third lines, and that the account by cell is the simpler one. The
version after that concluded from where the difference lies that it is not a value that the last gate
reads, and called it "nearly all" where `c` is 0. The eighth referee pointed out that the circuit itself
has half of the difference there, that the shares are 0.79 and 0.95, and that what the numbers carry is
the statement about the OR. That version also gave the standard errors of the two differences with the
forms taken as independent samples, ± 0.28, 0.42, 0.12 and 0.11.)

The edits themselves do little. At the end of the line and at the naming token, 2D shifts the logit
difference by −0.02 to +0.03, and a random direction of the same length by −0.01 to +0.02. At the line's two
tokens 2D shifts it by +0.04 to +0.05 and the random direction by −0.00 to +0.01. Paired by prompt, 2D
shifts it by +0.048 ± 0.007 more than the random direction in the first draw and by +0.036 ± 0.006 more in
the second, and by the same amount where the last gate reads the middle gate and where it hides it. So
that edit does something small. The control has two limits. It is one random direction per layer, the
same for every prompt, token and draw, so the standard errors do not cover how much random directions
differ among themselves. And the excess is no larger for the gate on the first two lines (+0.041 ± 0.013
and +0.014 ± 0.012) than for the other two (+0.049 and +0.055 in the first draw, +0.059 and +0.035 in the
second), so it does not go with the one gate whose word changes the interaction in both draws when both
values of `c` are taken together.
No answer changes sign in any row with D: the answers counted as changed, at most 0.02 of them, are
prompts that the edit moves onto a logit difference of exactly zero. The end of the middle gate's line
passes almost nothing on, whatever it holds: its whole state from the prompt in which `a` is flipped,
written at every layer, moves the answer by 0.03 to 0.09. The line's two tokens together pass on more,
0.20 to 0.28 for the class-mean difference of the gate's value, equally where the last gate reads the
middle gate and where it hides it. That difference is mostly the two inputs' own terms: within a group,
the class-mean difference of an AND's value is −(4/3)(term of `a` + term of `b` − pair term), and for an
OR the pair term enters with the other sign.

So nothing at these tokens passes the test for a variable, and the test reaches less far than the first
version of this section said. That version compared the edits with the whole change of 1.2 to 1.5; the
fifth referee pointed out that most of that change does not depend on the gate. The edits are now
compared with the difference that the gate's word, which here means the form, makes to the interaction
of the gate's two inputs. Taken over both values of `c`, the output has such a difference in both draws for one
middle gate, the gate on the first two input lines; the gate on the first and third line has one of
opposite signs at the two values of `c`. The part of the state that could be the middle gate's value is
short, at the end of the gate's line it is at most 18 per cent longer than the same part for a pair the
gate does not compute, and it is not one direction. For the gate on the first two lines, moving a token
along that part does not move the output, under either gate word, and for the gate on the first and
third line the shifts do not follow the sign of the difference. What the gate's line does pass on is
added to the answer whether or not the last gate should read it. And the last gate does not read the
gate as the circuit says. With an OR on the first two lines, the interaction is absent or reversed where
the last gate should read the gate, and in the cell where the OR's value is 0 and `c` is 1 no prompt
gets the negative logit difference of the right answer. With an AND on the first two lines the mean
logit difference has the right sign in every cell, and more than half of the interaction is still there
where the last gate should hide the gate, which is what a term added to the answer without the last
gate's gating gives. A small code of the gate's value that nothing reads is not excluded by any of this,
and it would not be a variable in the sense of the question.

This changes how an apparent success should be read. On 160 two-level prompts of AND and OR drawn at random
(accuracy 0.88), adding the class-mean difference of the middle gate's value to the answer tokens at layer
26 changes 0.85 of the 40 answers that should change when the middle gate changes and none of the 40 that
should stay. Held from layer 0 on, the same edit changes 0.82 and none. A random direction of the same
length changes 0.00 and 0.10 at layer 26, and 0.06 and 0.09 when held. By the usual standard that is a
variable found and edited. But the push moves the logit difference by 1.0 to 1.8 towards the value written
in every one of the eight cells of the last gate, whether or not the middle gate matters there, and the
answers that change are those of the cells that such a push carries across zero, which for a count and a
threshold are the cells where the middle gate matters. The other directions say the same. The class-mean
direction of `c` does nearly as well as the middle gate's (0.65 of 59 and 0.00 of 21 at layer 26, against
0.85 of 40 and 0.00 of 40; 0.77 and 0.00 when held, against 0.82 and 0.00), the direction of `a`, which the
last gate does not read, changes 0.53 of 18 answers when held (0.07 of the 62 that should stay), and the
directions of the middle gate, of `c` and of `a` at the last prompt token have cosine 0.93 to 1.00 with
one another from layer 0 to layer 32. These are averages over the input lines that play each role, so they
show that the role does not matter here and leave open whether named variables share a direction; the
one-gate sections above answer that for one level.

![edits at the answer tokens, depth 2](figures/lm_ans.png)

### What the middle gate's line passes on: one coordinate, added to the answer

The rest of an input's effect does pass through the gate lines, and the probes read the values of AND and
OR gates there. To
see what the lines pass on, I edited a gate's own line in the same depth-2 circuits of AND and OR, on pairs
of prompts that differ in one input and that the model answers correctly on both sides. The edit is
made at the two tokens of the line where the gate's value can be read (its second operand and its newline),
from layer 8 on: the coordinate along the class-mean direction of the gate's value is set to what it is in
the run with the input flipped, or to the mean coordinate of the gate's other value. The table gives the
mean shift of the logit difference, counted positive when the logit moves the way the edited variable does
(standard errors are between 0.01 and 0.13). A pair of prompts used in both directions counts twice, and
the number of distinct pairs is in brackets. The random coordinate is a new random direction at every
layer and token:

| edited variable | the circuit says the answer | pairs | between the two prompts | whole line from the flipped run | one coordinate from the flipped run | one coordinate to the class mean | everything except the coordinate | random coordinate, moved as far |
|---|---|---|---|---|---|---|---|---|
| middle gate, at its line | changes | 40 (26) | +1.51 | +0.40 | +0.29 | +0.41 | +0.07 | +0.03 |
| middle gate, at its line | stays | 40 (26) | +1.60 | +0.28 | +0.17 | +0.28 | +0.09 | −0.00 |
| last gate, at its line | changes | 40 (30) | +1.82 | +0.53 | +0.24 | +0.29 | +0.02 | +0.00 |
| an input, at its value token (all layers) | changes | 30 (25) | +1.58 | +1.57 | +1.57 | +1.57 | −0.03 | +0.31 |
| an input, at its value token (all layers) | stays | 30 (29) | +1.21 | +1.22 | +1.22 | +1.21 | +0.10 | +0.15 |

![the middle gate's line edited alone](figures/lm_inplace.png)

Most of what the middle gate's line passes on is carried by the one coordinate: it moves the logit
difference by 0.29 where the whole line moves it by 0.40, the class-mean version does as much as the whole
line, and the rest of the two tokens' activations does 0.07. So the readers of that line use mainly one
direction there, the one that separates the gate's two values. For the last gate's own line the coordinate
carries less than half (0.24 and 0.29 of 0.53). A direction that separates the gate's two values need not
hold the gate's value. I did not take the coordinate apart, but the token's whole state is mostly single
inputs (at the end of the middle gate's line at layer 24 the terms of `a`, `b` and `c` hold 0.21 to 0.25
of the variance each and each of the three pair terms 0.10 to 0.11), and the values of `a` and `b`
separate the gate's two classes by themselves. The model does not read the coordinate the way the circuit
says either. Where the last gate's other operand hides the middle gate (an AND whose other operand is 0,
say), the push should vanish, and it is only about 40% smaller (0.17 against 0.29). The edit test of the
previous section found the same on all 192 prompts of the two mixed forms: the class-mean difference
written at these two tokens moves the answer by 0.20 to 0.28, as much where the last gate hides the middle
gate as where it reads it. The coordinate is also a small part of what the answer is built from.

The column "between the two prompts" makes the same point with no intervention at all. Flipping an input
that changes the middle gate moves the model's logit difference by 1.51 when the answer should change and by
1.60 when it should not. The answers are right in the second case because those prompts start further from
zero (mean absolute logit difference 1.73, against 0.75), which is what a sum and a threshold look like on
pairs the model gets right. The input rows are the positive control for the method: at an input's value
token the one coordinate reproduces the flipped prompt (1.57 of 1.58; 0.93 of the 30 answers change,
against 0.95 with the whole line copied), and a random coordinate moved as far does 0.31 (0.15 of the
answers). The pairs of this table were chosen before the tie rule, with a logit difference of exactly
zero counted as the answer 0; three or four pairs in each row have such a zero on one side.

### A second model

Phi-4-mini-instruct (32 layers), the other of the two best models of the screen, went through the runs
that fit in the time left: behaviour, routes, the one-gate circuits with the exact decomposition, the held
edits and the swap test, and the two-level decomposition. It repeats the route, the idle early code and
the direction of the operand role. It differs in how much of a gate it computes before the output, and in
how it fails at two levels.

It does the task about as well: 1.00 at depth 1 and 0.69 at depth 2 with the three gates mixed, both
members of a pair right in 0.36 of pairs (50 pairs per depth). An input's effect avoids the gate lines at
least as completely as in the Qwen model. With both gate lines frozen, 0.96 ± 0.04 of an inner input's
effect and 0.88 ± 0.04 of an outer input's still arrive (30 pairs each, 29 and 23 of them in circuits with
an XOR), and the gate lines alone pass 0.07 ± 0.05 and 0.19 ± 0.05. The Qwen model's sample has fewer
circuits with an XOR, so the fair comparison is within those: 0.97 ± 0.04 against 0.80 ± 0.05 for an inner
input, and 0.90 ± 0.04 against 0.84 ± 0.04 for an outer one, a difference of about one standard error.

At one level I ran all 576 prompts (accuracy 0.92 for AND, 0.91 for OR, 0.70 for XOR). The last three
columns are shares of the variance of the logit difference over the 16 assignments, from the exact
decomposition:

| gate | x=0, y=0 | x=0, y=1 | x=1, y=0 | x=1, y=1 | interaction | first operand alone | second operand alone | the pair of operands |
|---|---|---|---|---|---|---|---|---|
| AND | −3.10 | −3.33 | −3.11 | +0.40 | +3.74 | 0.31 | 0.25 | 0.32 |
| OR | −0.74 | +3.02 | +2.81 | +2.83 | −3.75 | 0.22 | 0.28 | 0.27 |
| XOR | −0.06 | +0.71 | +0.69 | −1.35 | −2.81 | 0.07 | 0.07 | 0.29 |

This model's AND and OR have the shape of the gate. The three cells with the same answer lie together, and
the pair of operands carries 0.32 and 0.27 of the variance, where a gate has a third and the Qwen model has
0.05 for AND. Its XOR is worse than the Qwen model's in one respect: 0.43 of the variance is in terms of
three or four inputs, so the parity it computes is partly a parity with inputs the gate does not name, and
really flipping an unused input changes 0.29 of its XOR answers.

The states go through the same stages, earlier. A probe at the last prompt token reads every input from
layer 4 (1.00; 0.93 to 1.00 on an assignment it was not fitted to), and at layer 8 an input's term is the
same vector whichever gate line the prompt has (cosine 0.98). The answer does not use that code. The table
sets the edits at the answer tokens next to the prompt in which the first operand is really flipped, on 258
test prompts; the first number of a pair is the share of answers that change among those that should, the
second among those that should stay (26 and 38 prompts for AND, 31 and 33 for OR, 130 for XOR):

| edit at the answer tokens | AND | OR | XOR | slope against the real change: AND, OR, XOR |
|---|---|---|---|---|
| states after layer 12 taken from the really flipped prompt | 0.06, 0.00 | 0.03, 0.00 | 0.03 | 0.02, 0.08, 0.02 |
| states after layer 16 | 0.42, 0.00 | 0.39, 0.00 | 0.31 | 0.46, 0.52, 0.33 |
| states after layer 20 | 0.65, 0.00 | 0.66, 0.00 | 0.76 | 0.91, 0.89, 0.96 |
| states after layer 24 | 0.83, 0.00 | 0.73, 0.00 | 0.81 | 0.99, 0.99, 0.99 |
| after layer 24, only the operand's own term reversed | 0.37, 0.00 | 0.13, 0.00 | 0.10 | 0.42, 0.30, 0.11 |
| after layer 24, only the term of the operand pair reversed | 0.38, 0.00 | 0.18, 0.03 | 0.39 | 0.42, 0.39, 0.44 |
| after layer 24, both reversed | 0.69, 0.00 | 0.84, 0.00 | 0.56 | 0.88, 0.76, 0.58 |
| held from layer 0: the role direction (class means over all lines) | 0.37, 0.00 | 0.11, 0.00 | 0.40 | 0.37, 0.20, 0.44 |
| held from layer 0: the direction of the operand's own line | 0.31, 0.00 | 0.13, 0.00 | 0.45 | 0.29, 0.26, 0.50 |
| held from layer 0: the direction of the two lines the gate does not read | 0.25, 0.00 | 0.10, 0.00 | 0.43 | 0.35, 0.21, 0.48 |
| held from layer 0: a random direction, moved as far | 0.08, 0.00 | 0.00, 0.00 | 0.08 | 0.10, 0.03, 0.13 |
| the prompt with the first operand really flipped | 0.88, 0.00 | 0.74, 0.00 | 0.81 | 1 |

The states after layer 12 carry 0.02 to 0.08 of an operand's effect and those after layer 20 carry 0.89 to
0.96, so the operands are read into the answer tokens between layers 12 and 20 of 32, where the Qwen
model reads them in between layers 22 and 28 of 36. What is written then belongs mostly to the role again.
From layer 20 on, the term of an operand's own value has a cosine of 0.74 to 0.81 between two different
input lines in the same slot (0.53 to 0.56 at layer 8) and 0.72 to 0.79 between two lines in different
slots. For the same input line in two gate lines it is 0.86 to 0.92 in the same slot and 0.83 to 0.90 in
the other, so a part of the direction still belongs to the line, as in the Qwen model. The edit along the
direction of the two lines that the gate does not read changes about as many answers as the edit along the
operand's own line (0.25, 0.10 and 0.43 against 0.31, 0.13 and 0.45). Of the answers that should stay, the
edits of the table change one: the reversal of the pair term changes one of the 33 OR answers. An edit
that is not in the table does more. Held along the direction of an input that the gate does not name,
where the circuit says no answer should change, it changes 0.03 of 64 AND answers, 0.03 of 64 OR answers
and 0.12 of 130 XOR answers. The model itself changes 0.07, 0.04 and 0.29 of these answers when such an
input is really flipped.

For AND and OR the edits along one direction reach less than in the Qwen model (slope 0.37 and 0.20 for
the role direction, against 0.62 and 0.65), and the decomposition says why for AND and in part for OR. Of the real change of the
output, 0.43 and 0.35 depends on the first operand alone and 0.43 and 0.41 on the pair, where the Qwen
model has 0.85 and 0.68 for the operand alone. The same holds inside the model: after layer 24 the pair
term of the state carries as much of the effect as the operand's own term for AND and more for OR. So this
model has the result of an AND or an OR in the answer tokens' state by layer 24, as a term that depends on
both operands, where the Qwen model keeps most of it as a sum until the output. (With both terms reversed,
0.84 of the OR answers that should change do, more than the 0.74 that the really flipped prompt changes;
the slope of that edit is 0.76, and I have no account of the extra answers.) An edit along one
operand's direction then reproduces, for AND, about what the operand's own term carries (0.37 of the real
change, against 0.43). For OR it reproduces 0.20 where the term carries 0.35, a little over half of it,
and in the Qwen model the same edit reproduces nearly all of the term (0.65 against 0.68); I have no
account of that remainder. XOR does not fit the account at all, in this model or in the other. The operand
alone carries 0.07 of the real change of an XOR (0.06 in the Qwen model) and the pair 0.48 (0.62), and the
edit along the role direction reproduces 0.44 (0.50), six times what the operand's own term carries. So
here too the layers after the edit combine the edited coordinate with the other operand.

The controls that should do nothing behave much as in the Qwen model. A held edit with a step of zero,
and the answer tokens' own states written back, change no answer in either model. In this model they move
2 and 1 of the 258 logit differences, by up to 0.25, two steps of the 16-bit grid. In the Qwen model's
one-gate runs they move 2 and 3 of 278, by 0.125, one step. The wrapper checks pass on this model
(`verification/checks_lm_phi4mini.txt`), so I take this to be rounding that depends on how the prompts are
batched, and I did not trace it.

At two levels I ran the same 192 prompts of the two mixed forms (accuracy 0.77; 0.76 and 0.78 by form).
This model fails in other cells than the Qwen model, and the cells say how it answers:

| a, b, c | OR(AND(a, b), c): answer | mean logit difference | right | AND(OR(a, b), c): answer | mean logit difference | right |
|---|---|---|---|---|---|---|
| 0, 0, 0 | 0 | −2.17 | 1.00 | 0 | −2.54 | 1.00 |
| 1, 0, 0 | 0 | +0.62 | 0.04 | 0 | −1.58 | 1.00 |
| 0, 1, 0 | 0 | +0.69 | 0.04 | 0 | −1.71 | 1.00 |
| 0, 0, 1 | 1 | +1.94 | 1.00 | 0 | −1.08 | 1.00 |
| 1, 1, 0 | 1 | +1.58 | 1.00 | 0 | −1.58 | 1.00 |
| 1, 0, 1 | 1 | +1.81 | 1.00 | 1 | −0.42 | 0.12 |
| 0, 1, 1 | 1 | +1.85 | 1.00 | 1 | −0.50 | 0.12 |
| 1, 1, 1 | 1 | +2.02 | 1.00 | 1 | +0.94 | 1.00 |

The model answers the first form as an OR of all three inputs and the second as an AND of all three: it is
wrong in exactly the two cells of each form where that differs from the circuit, and right on 1.00 of the
prompts of the other twelve cells. It applies the last gate's word to everything. The exact decomposition
agrees. In the first form all seven coefficients are negative (−0.47, −0.49 and −0.86 for `a`, `b` and
`c`; −0.20, −0.46 and −0.46 for the pairs; −0.27 for the triple), which is the pattern of OR(a, b, c),
where the circuit has positive coefficients for the pair of `a` and `b` and for the triple. In the second
form the triple term is −0.20, the sign of AND(a, b, c) and not of the circuit, and the pair term of `a`
and `b` is −0.01 (standard deviation 0.12 over the 12 groups), between the circuit's −0.125 and the +0.125
of an AND of all three. The part of that pair term that depends on the gate words has the circuit's sign
in 1 of the 12 pairs of groups and for none of the three pairs of input lines (−0.09, −0.31 and −0.17;
their mean, −0.19, is 3.0 standard errors from zero with the pairs of lines as the units, and the circuit
has +0.25), so the pair term of the middle gate's operands follows the last gate's word and not the middle
gate's. A count of the inputs describes this model less well than the Qwen
model (0.68 and 0.88 of the variance in single inputs, against 0.92 to 0.96), but the conclusion about the
middle variable is the same and plainer: the output shows no middle gate computed as a gate of its own.

I did not run the gate with unequal operands, the probes and edits at the gate lines, or the two-level edit
test on this model, and it has one draw of the solved examples throughout.

## Part 3: larger pretrained models

Qwen2.5-Coder-14B with 5-bit weights, one of the two largest models this machine can run, holds the value
of a gate inside a circuit of AND and OR gates on a direction, which the 3B models of Part 2 did not. Part 3
takes that model apart and then looks for the same read-off in three other models. Each finding below has
a section of its own.

1. **The answer is a step where the 3B model's is a ramp.** The 14B model gets 0.97 to 1.00 of the
   two-level circuits of AND and OR right and 0.990 of 768 chains of three gates. Its answer depends on
   the middle gate's operands mostly through the gate's value: 0.98 to 0.99 of the variance in three of
   the four forms and 0.83 in AND>OR, against 0.68 to 0.80 in the 3B model. With an XOR in the middle it
   does not (0.21 to 0.54), so everything else here is about AND and OR.
2. **An input's value has a read-off direction, and the gate's read-off is computed from it in large
   part.** At every token that names an input as an operand, the input's value lies along one direction
   per layer, the same for every input and every such token up to layer 30. Writing the other value on
   that coordinate at the first operand's token, with the direction taken from another variable at another
   token, moves the gate's read-off at the end of the line where the gate named in the line changes: by
   0.45 to 1.08 of the gap between the gate's two values in the cells where the last gate is open and by
   0.22 to 0.99 where it hides the gate (really flipping the operand: 0.76 to 1.13 and 0.55 to 1.45).
   Where the gate stays the read-off moves by 0.12 of a gap at most, also in the cells where a count of
   the three inputs crosses its threshold and the gate does not. A fixed step that carries nothing but the
   input's value gives the same pattern at either operand's token (0.32 to 1.33 against 0.27 at most).
   That pattern would also fit an edit that only removed the operand's value. Two things show a write at
   the end of the gate's line. The step carries the two prompts of a pair past each other: at layer 30 the
   sum of their movements is 1.39 to 2.09 times the difference between them, and 1.26 to 1.94 times once
   the part of the read-off that follows the written operand where the gate stays is taken off, where a
   removal gives 1 at most. And the same step along random directions does not do that. In two draws,
   with the direction held over the layers or drawn anew at each layer, the sum is 0.39 at most, and 0.47
   with that part taken off, and the largest movement of a row is 0.40 of a gap.
3. **A gate's value has a read-off direction at the end of the gate's line.** From layer 28 of 48 one
   threshold separates the two values on a direction built from gates on other input lines (AUC 0.99), and
   at layer 30 the value accounts for 0.95 of the variance along it under either gate word, where a count
   of the operands would give 0.67. From the same layer the value is also at the token of the next line
   that names the gate. An AND's value and an OR's value lie along two different directions (cosine 0.19
   to 0.31). The read-off of an AND is less clean in some prompts: at the end of the line its share is 0.82
   to 0.89 where the third input is 0, and at the token that names the gate it falls to the level of a
   count (0.66 to 0.78) where a last AND hides the gate.
4. **That coordinate is used, and it is one route among several.** Moving it by the gap between the two
   values shifts the answer by 1.55 logits towards the written value where the circuit says the gate
   matters (a tenth of the answers change) and by 0.03 where it says the gate is hidden. Taking it from a
   prompt with the gate's other value carries the answer 0.135 of the way. The two gate lines as a whole
   carry 0.54, and the rest reaches the answer tokens straight from the input lines. With an OR in the
   middle the two routes add. With an AND the answer is 1 only where the gate lines say that both operands
   are 1 and the input lines say that at least one is.
5. **The circuit's output sits on one coordinate at the word `answer` and its `:`, and the last token
   takes nine tenths of its answer from that coordinate at the two tokens.** The last gate's value passes
   the test at the `:` from layer 36, after the middle gate's. Writing the coordinate at the two tokens
   over seven layers, with nothing else touched, takes the answer 0.890 of the way to the other prompt's
   and turns 46 of 48 two-level answers and 110 of 110 three-level answers into the other one.
6. **In a chain of three gates the first gate and the output are stored as values, and the gate between
   them is not.** The first gate's value is as clean as in a two-level circuit, and the output's is at the
   `:` of `answer`. The second gate's value can be separated by a threshold at the end of its line, and its
   read-off leans towards the input that the line names: at no token does it pass the test for a stored
   value. An edit of the first gate's coordinate moves the second gate's read-off and the answer with the
   signs the circuit gives, by a quarter to a third of a gap at the second gate and about a logit at the
   answer, and a tenth of a logit where the circuit says the answer stays.
7. **Phi-4 holds a gate's value in the same way, and the 7B model does not.** Phi-4, a model of about the
   same size from another family, has the value on a held-out direction at the same two tokens, from layer
   17 of 40 at the token that names the gate and from layer 20 at the end of the gate's line, with a
   direction of its own for an AND's value and none for an OR's. Moving the coordinate shifts its answer
   by 0.97 logits where the last gate is open, against −0.05 for a random direction, and seven tenths of
   that comes from one cell. In Phi-4 the output can be read at the last token from layer 18, and that
   early code follows the gate lines, which carry 0.710 of the answer as a whole (0.54 in the 14B model),
   and not `answer` and its `:`; where in the gate lines it is formed was not separated. Those two tokens
   carry a fifth of the answer on the output's coordinate and under half as whole states, also when they
   are replaced from layer 12 (0.469), where the 14B model's carry nine tenths and more. The output's
   coordinate held through layer 21 of 40 at all three answer tokens is nearly enough for an answer of 1
   (0.94 and 0.71 of the way) and not for an answer of 0 (0.09 and 0.41), and with an OR in the middle
   that asymmetry is common to every edit on Phi-4. Of
   the runs on Phi-4 only the value edit and the two edits at `answer` and its `:` had their layers fixed
   in advance. I did not find one place from which Phi-4's last token takes the output, as the 14B
   model's takes it from `answer` and its `:`.
   The 7B model's read-off is a tally of the operands that is shifted with the gate word: with each form
   centred, one threshold separates the gate's two values no better than a count does (0.87 against
   0.88).

So the answer to the question differs between the 3B models and the two models of 14B to 15B parameters.
In the 14B model an input, a gate fed by inputs and the output can each be read off a direction, and the
second gate of a chain cannot by the test used here. For the inputs and for the output, an edit of the one
coordinate changes what is read downstream as the circuit says: for the output the answer follows nine
tenths of the way, and for an input the gate's read-off follows two fifths to nearly all of the way. The
coordinate of a gate in the middle is used in part, because the model also sends the operands to the
answer past the gate. The edits behind this are on one model, and Phi-4 repeats the read-offs and less of
the edits. Everything is from quantized weights, on AND and OR, with a few hundred prompts per experiment,
and checked by AI only; "Limits" and "Checks" give the details.

### Which models, and how they were run

The machine has 15 GB of memory and no GPU, so a model of more than about 4B parameters does not fit as
16-bit floats. Larger models were run with quantized weights through llama.cpp: Qwen2.5-Coder-7B-Instruct
(28 layers) with 8-bit weights, and Qwen2.5-Coder-14B-Instruct (48 layers, width 5,120) and Phi-4 (15B
parameters by the file's own label, 40 layers, width 5,120) with 5-bit weights. The 8-bit files are my own conversions of the published weights, and the 5-bit files
are published conversions (bartowski's, `Q5_K_M`). `src/lm_gguf.py` puts such a file behind the interface
that the experiments of Part 2 use. llama.cpp can call a function before and after it computes each node
of its graph, and the wrapper uses that to copy the output of every block and, for an edit, to overwrite
it before the next block reads it. The activations are 32-bit floats, so the logits do not sit on a grid
and no ties occur. The wrapper's checks, the 21 of Part 2 and one more (a coordinate edit whose rows are
not orthonormal is refused), pass on this class with a 32-bit float file of the 0.5B model of the family
(`verification/checks_lm_gguf_coder05b_f32.txt`). With the 8-bit file of the same model 6 of the 22 fail
at the same tolerance, by 0.015 to 0.055 logits (`verification/checks_lm_gguf_coder05b_q8.txt`). Each of
the six compares two computations that differ only in rounding: three are equal in exact arithmetic, and
three write back a state that the check keeps in 16 bits. Quantized weights can turn any such difference
into a step of about that size, as the next paragraph measures. Every swap
run below starts by setting the gate lines of six prompts to their own saved states, kept in 32 bits,
which changes the logit difference by 0.0000.

Quantized weights put a floor under what an edit can resolve. Before each product with quantized weights
llama.cpp rounds the activations to 8 bits (in `ggml_compute_forward_mul_mat` the activations are packed
into the weight format's `vec_dot_type`, an 8-bit format for the 8-bit and the 5-bit files alike). The
answer is therefore a step function of every state: a change of a state, however small, can change the
rounding downstream. `src/lm_noise_floor.py` measures the size of the steps by replacing the state of one
token at one layer by itself plus a random vector, in 24 prompts (table `big_noise`). With a vector of
length zero the 14B model's logit difference changes by 0.0000. With a vector a millionth as long as the
state it changes in all 24 prompts, by 0.05 on average and by up to 0.13. Vectors a hundred times and ten
thousand times longer than that change it by 0.04 and 0.06 on average and by up to 0.27 and 0.15, so the
change does not grow with the size of the edit. (With the 8-bit file of the 0.5B model the smallest vector
leaves 8 of the 24 prompts unchanged: a small change need not cross a rounding step.) So an edit that
writes whole saved states back is exact, and an edit that writes a coordinate is not: with the prompt's own
value written back, the logit difference changes by up to 0.10 for the coordinate edits at three tokens
from layer 26 and by up to 0.52 for the one that starts at layer 16 (each the largest of the 8 such runs
that were made, in the first two cells). Every mean below contains this noise and its standard error
covers it. A single run is uncertain by about a twentieth of a logit on average and by up to a quarter of
a logit (0.27 is the largest of the 72 changes measured), and by up to half a logit for the edits that
start earliest.

One forward pass of the 14B model over a circuit takes about 3 seconds on this machine. The experiments
are sized to that: 192 prompts for a set of saved states, and for one condition of an edit 96 runs (a
swap), 192 (the direction edit) or 384 (a crossing of 24 cells). The 3B
model of Part 2 was run again with 8-bit weights as the baseline, and does the task as before (0.98, 0.71
and 0.63 at depths 1 to 3 over 150 pairs, against 0.98, 0.70 and 0.62 in 16-bit floats).

No model behind an API was tested. The key the session held for the OpenAI API was rejected, and an API
returns outputs without activations, so it could have added behaviour only.

### The 14B model's answer is a step at the gate's threshold where the 3B model's is a ramp

Accuracy with AND, OR and XOR mixed, on pairs of circuits that differ in one input and in the answer (the
same 50 pairs per depth for the three larger models; the standard error of each of their accuracies is
below 0.05):

| model | depth 1 | depth 2 | depth 3 | depth 4 |
|---|---|---|---|---|
| Qwen2.5-Coder-3B, 8-bit (150 pairs) | 0.98 | 0.71 | 0.63 | 0.57 |
| Qwen2.5-Coder-7B, 8-bit | 1.00 | 0.74 | 0.70 | 0.66 |
| Qwen2.5-Coder-14B, 5-bit | 1.00 | 0.80 | 0.79 | 0.70 |
| Phi-4, 5-bit | 1.00 | 0.86 | 0.78 | 0.65 |

Accuracy says little about how the answer is made, because every two-level circuit of AND and OR is a
threshold of a weighted count of its three inputs. What separates a computed gate from a count is the
shape of the answer. Fix the third input `c`. The four assignments of the middle gate's operands `a` and
`b` give four logit differences, and I take the share of their variance that the middle gate's value
accounts for. It is 1 if the answer depends on `a` and `b` only through the gate, and 0.67 for an AND or
an OR if the logit difference is linear in the number of operands that are 1. Every prompt of every
two-level form was run for this: 12 placements of the lines and 8 input assignments, 96 prompts per form,
written `G1>G2` for out = G2(G1(a, b), c).

| | AND>AND | AND>OR | OR>AND | OR>OR | AND>XOR | OR>XOR | XOR>AND | XOR>OR | XOR>XOR |
|---|---|---|---|---|---|---|---|---|---|
| accuracy, 3B | 0.99 | 0.90 | 0.83 | 1.00 | 0.83 | 0.56 | 0.73 | 0.85 | 0.59 |
| accuracy, 14B | 1.00 | 0.97 | 1.00 | 1.00 | 0.79 | 0.93 | 0.79 | 0.88 | 0.79 |
| best threshold of a weighted count | 1.00 | 1.00 | 1.00 | 1.00 | 0.88 | 0.88 | 0.88 | 0.88 | 0.75 |
| share through the middle gate's value, 3B | 0.68 | 0.69 | 0.80 | 0.72 | 0.40 | 0.86 | 0.25 | 0.26 | 0.39 |
| share through the middle gate's value, 14B | 0.99 | 0.83 | 0.98 | 0.99 | 0.54 | 0.97 | 0.21 | 0.35 | 0.54 |

![logit difference by the number of operands at 1](figures/big_steps.png)

With an AND or an OR in the middle, the 14B model's answer depends on the operands almost only through
the gate's value (0.97 to 0.99 in four of the six forms; the other two are AND>OR at 0.83, taken up
below, and AND>XOR at 0.54), and the 3B model's does not (0.40 to 0.86). The
figure shows the same as a shape. For OR>OR with `c` at 0 the 14B model's mean logit difference is −6.42,
+5.71 and +6.48 with none, one and both operands at 1, a step at the gate's threshold. The 3B model's is
−1.30, +1.10 and +2.23, a ramp. The last gate shows in the answers as well: the interaction between the
middle gate's value and `c` in the logit difference is +11.69, −10.25, +7.45 and −11.75 for AND>AND,
AND>OR, OR>AND and OR>OR, positive for a last AND and negative for a last OR as it should be, where the 3B
model has +0.35, −0.36, −0.89 and −1.32. Right answers with a margin give such an interaction whatever
produces them, so this too is a statement about behaviour. The exception among the AND and OR forms is
AND>OR with `c` at 0,
where one operand at 1 gives −3.89, between the −7.23 of none and the +5.91 of both (share 0.83).

A step is what a computed gate gives. A count gives it too if it is cut off sharply enough at the
threshold, so the shape of the answer does not show that the gate's value is held anywhere in the model.
The next sections look for it inside.

With an XOR in the middle the 14B model's answer does not go through the gate's value either (0.21 to
0.54). Everything that follows is therefore about AND and OR, on the two forms that mix them, AND>OR and
OR>AND, the forms of the two-level section of Part 2: 192 prompts, of which the 14B model gets 0.97 and
1.00 right.

### The middle gate's value is on one direction at the end of its line, and again on the tokens after it

A direction for the gate's value can be built with nothing fitted. Take one placement and one value of
`c`, and combine the four states of a token as (1,1) − (1,0) − (0,1) + (0,0), divided by 4: the pair term
of `a` and `b`. Whatever the token holds about `a` alone or `b` alone cancels in it. If the token holds
the gate's value along a direction m, the pair term is +m/4 under an AND and −m/4 under an OR. So the
difference D between the pair term in the AND form and in the OR form points along m, and is zero for
anything that does not depend on the gate's word, a count of the operands included. To test a placement I
use the sum of D over the placements whose middle gate reads another pair of input lines, so a direction
that works is the same for different variables. Along that held-out direction I ask two things of the
left-out placement. The first is whether one threshold separates the gate's value over both gate words
(area under the curve, AUC; the projections of each placement are centred on their mean first, since each
placement is tested on a direction of its own). The second is, as above, the share of the variance over the
four assignments that the gate's own value accounts for (1 for a value, 0.67 for a count). Neither is
enough alone: the self-tests include made-up states that hold no stored value and still reach 1 on one of
the two measures. A stored value needs both. `src/lm_depth2_classes.py --selftest 1` and
`src/lm_depth2_tokens.py --do selftest` run the measures on made-up states with known answers.

I saved 31 tokens of each prompt at layers 22 to 46: the value token and newline of each input line, all
eleven tokens of the middle gate's line, all eleven of the last gate's line, and the three tokens of
`answer: `.

![where the middle gate's value can be read](figures/big_tokens_coder14b_q5.png)

The value appears at the newline of the gate's own line between layers 26 and 28: the AUC goes from 0.89
to 0.99 and the share from 0.66 to 0.95. The centring does not make this result. With nothing subtracted,
one threshold for all 192 prompts gives 0.99 at layer 28, and with each form centred as well, so that no
offset between the two gate words can help, 0.97 (table `big_tokens`; in the last layers the centring does
matter at this token, 0.96 against 0.67 with nothing subtracted at layer 46). One token earlier, at the
number of the second operand, one threshold separates the values over both forms (0.99 from layer 28), but
only with the help of an offset between the gate words: with each form centred the AUC is 0.89, and the
share stays between 0.58 and 0.76. That token knows the gate word and both operands and holds something
between a count and the value. Tokens before the gate word show nothing, as they must, since their states
cannot depend on it.

The read-off of an AND is not equally clean in every prompt. Every token of the gate lines has seen the
third input, `c`, and the eleventh referee split the shares by its value. At the layers at which the
newline passes (28 to 35), an AND's share is 0.97 to 0.98 with `c` at 1 and 0.82 to 0.89 with `c` at 0; an
OR's is 0.93 to 0.98 and 0.91 to 0.95 (table `big_models`). With `c` at 0 the AND's two values lie about
half as far apart along D as with `c` at 1 (32.0 against 60.0 at layer 30), and the prompts with no
operand at 1, in which all three inputs are 0, lie on the wrong side of the prompts with one operand at 1:
at −0.45 of the way from none to both, where a stored AND puts the one-operand prompts at 0 and `c` at 1
has them at +0.05. An OR's one-operand level is the same for both values of `c` (1.15 and 1.23). The
newline comes before the last gate's line, so this is not the answer seen early. The share of 0.95 over
all prompts weights the prompts with `c` at 1 about twice as heavily as the others, because the variance
along D is about twice as large there. So for an AND the coordinate holds the gate's value and, when `c`
is 0, something more that sets the all-zero prompt apart; I did not find out what.

By layer 30 the value is also on four of the eleven tokens of the last gate's line, two of them before
that line has named its operands: the share is 0.93 at the line's number and at its `:`, 0.94 at the token
that names the middle gate and 0.92 at the token that names `c` (0.90 at the line's newline; at the gate
word and the comma after it, 0.66 and 0.55, the level of a count or below). A reader in the last line
therefore does not have to look back to the line where the value was made. Whether those tokens copy the
value from the newline or work it out again is a question for the edits below (some of each). These tokens
can see the last gate's word, so a read-off there could in principle be the answer seen early. In these
two forms it is not: at the token that names the gate, one threshold separates the value as well in the 96
prompts where the last gate hides the middle gate and the answer does not depend on it as in the 96 where
it lets it through (0.98 and 0.99 at layer 30). The forms with the same word twice show that the last gate
does reach this token's read-off of an AND: where a last AND hides a middle AND, the two values lie half
as far apart as where a last OR lets the same AND through, and the share falls to the level of a count
(the section on the other models gives the numbers).

The answer tokens need a second look, because D misleads there. Over all prompts D does not separate the
gate's value at any of the three (AUC at most 0.84 at any saved layer). At the `:` of `answer` it does
separate it where the last gate is open (0.98 to 1.00 from layer 28), and there the output equals the
gate's value. Where the last gate hides the gate, D is below chance from layer 28 on (0.23 to 0.39). From
layer 32 on, D at this token turns towards the direction of the output (cosine 0.48 at layer 32, 0.62 at
layer 36, 0.77 at layer 40 and 0.91 at layer 46); at layers 28 to 31 that cosine is −0.08 to +0.34, and I
have no explanation for the low values there. The middle gate's value is at the `:` all the same, on a direction of its own. Along Dh, the
direction built in the same way from the hidden prompts alone, one threshold with nothing subtracted
separates the gate's value in the 96 hidden prompts at layers 32 to 35 (0.99, 1.00, 1.00, 1.00), with
shares of 0.92 to 0.97 in both forms. That direction is neither the output's (cosine −0.23 to −0.30) nor
the one the gate lines use (at most 0.14 with D or Dh at the newline of the gate's line and at the token
naming the gate).

Dh needs one check that D does not. Among the hidden prompts the gate word is tied to `c`: an AND in the
middle is hidden when `c` is 1, an OR when `c` is 0. Something that depends on `c` and the operands and
not on the gate word can therefore equal the gate's value in every hidden prompt: "the two operands add up
to more than `c`" is an AND of the operands where `c` is 1 and an OR where `c` is 0. It would then also
show in the open prompts of the other form, which have the same `c` and the other gate word. At these
layers it does not. The combination (1,1) − (1,0) − (0,1) + (0,0) of the four
assignments along Dh is plus the gap for a stored AND and minus the gap for a stored OR. At layers 32 to
35 it is +41.8 to +49.7 in the hidden cells with an AND, and −0.4 to +7.1 in the open cells with an OR and
the same `c`. It is −11.8 to −19.3 in the hidden cells with an OR, and +3.1 to +12.4, the other sign, in
the open cells with an AND and the same `c` (table `big_tokens`; the tenth referee proposed the check).
So for a few layers the `:` holds the last gate's operand next to the output, in a code of its own, in
the prompts where the output does not depend on it. In the open prompts that code shows under a third of
the pattern with an AND and none with an OR (the numbers just given), and one threshold along Dh separates
the gate's value less well there (0.91, 0.91, 0.83 and 0.75 at layers 32 to 35, against 1.00 in the hidden
prompts). That is the pattern of a value held in the hidden prompts only, one of the self-test cases. From
layer 36 on it is less clean (AUC
0.94, shares 0.86 and 0.89 at layer 36), and by layer 46 the open cells of the other form show most of
the hidden cells' pattern (+58.8 against +86.7, and −52.8 against −33.3), so what Dh reads at the last
layers no longer depends on the gate word. At `answer` and at the last token neither direction separates
the value among the hidden prompts (at most 0.72 and 0.64 at any saved layer).

The coordinate is a small part of the token's state. At the newline of the gate's line at layer 28 it
holds 0.22 of the variance of the state over the assignments in the AND form and 0.07 in the OR form; the
rest is mostly codes of the operands themselves. The 3B model has no such coordinate: at none of the six
tokens it was saved at does the share pass 0.9 in both forms at any layer, with either draw of the solved
examples.

### An AND's value and an OR's value are written along different directions

D was built to be common to the two gate words. Splitting it by gate word shows that there are two
directions. Write dA, dB and dP for the differences between the AND form and the OR form of the three
terms of a token's state (the effect of `a`, of `b`, and of the pair). If an AND writes its value along
m_AND and an OR along m_OR, and the operands are otherwise written the same way, then
VA = dP + (dA + dB)/2 is m_AND/2 and VO = dP − (dA + dB)/2 is m_OR/2, and D is the mean of the two. Both
are again taken from the other placements and tested on the left-out one (table `big_codes`):

| token, layer | along VA: share, AND form | separation, AND form | separation, OR form | along VO: share, OR form | separation, OR form | separation, AND form | cosine VA with VA | VO with VO | VA with VO |
|---|---|---|---|---|---|---|---|---|---|
| newline of the middle gate's line, 28 | 0.95 | +56.5 | +7.2 | 0.93 | +28.9 | +3.3 | +0.89 | +0.78 | +0.19 |
| newline of the middle gate's line, 30 | 0.97 | +56.9 | +9.2 | 0.98 | +31.1 | +12.1 | +0.89 | +0.77 | +0.31 |
| newline of the middle gate's line, 34 | 0.95 | +49.9 | +5.2 | 0.96 | +29.3 | +7.2 | +0.87 | +0.76 | +0.25 |
| token naming the middle gate, 30 | 0.96 | +49.4 | +6.6 | 0.96 | +26.2 | +7.5 | +0.86 | +0.78 | +0.28 |

"Separation" is the projection of the state with both operands at 1 minus that of the state with none.
Along VA the two values of an AND are far apart and those of an OR are not, and along VO the reverse.
Each direction repeats from one placement to the others (cosine 0.86 to 0.89 for VA, 0.76 to 0.78 for
VO), and the two have a cosine of 0.19 to 0.31 with each other. The cosines are between one placement's
vector and the sum over the placements on other lines, so the first two numbers are the ceiling for the
third. So in these layers the model does not hold "the value of this variable" on one direction whatever
gate produced it. It holds "the value of this AND" and "the value of this OR" on two directions that
share a small part, and D works as a read-off for both because it is their mean. (Part 4 qualifies the
shared part: the two vectors compared here are averages over the third input and share a term by
construction, and between vectors that share no state the cosine is +0.05 to +0.19, so whether the two
directions share a part is not settled.)

The picture holds at the newline from layer 28 to 34 and at the token naming the gate from layer 30
through layer 46 (shares 0.94 to 0.97, cosine 0.11 to 0.28). At the newline it dissolves in the last
layers. By layer 40 the cosine between the two directions is zero, and at layer 46 it is −0.45, the shares
are 0.72 and 0.57, and the single-operand terms are longer than the pair term (51.3 and 53.3 against
32.8). Those are the marks of the 3B model at every layer of the table: there the two vectors point away
from each other (cosine −0.28 to −0.49 at the newline at layers 23 to 34) and dA and dB are longer than
dP, which means that the gate word changes how the operands are written and no value is stored.

### The last gate's value is formed at the `:` of `answer`, after the middle gate's

The same construction gives a direction for the circuit's output. The last gate's operands are the
middle gate's value and `c`, so the four cells are those of (mid, c), and the direction is the pair term
in the form whose last gate is AND minus the pair term in the form whose last gate is OR, again summed
over the other placements (`src/lm_depth2_tokens.py --do last`, with a self-test on made-up states).
Each cell below gives the AUC of one threshold on the projection over both forms, then the share of the
variance over the four cells that the last gate's value accounts for with an OR last and with an AND
last (1 for a value, 0.67 for a count of mid and `c`):

| token | layer 28 | layer 32 | layer 36 | layer 40 | layer 46 |
|---|---|---|---|---|---|
| last line: newline | 0.98 / 0.78 / 0.44 | 0.97 / 0.76 / 0.48 | 0.96 / 0.70 / 0.50 | 0.86 / 0.61 / 0.53 | 0.68 / 0.49 / 0.47 |
| `answer` | 0.86 / 0.62 / 0.65 | 1.00 / 0.93 / 0.66 | 0.99 / 0.96 / 0.64 | 0.98 / 0.97 / 0.65 | 0.98 / 0.98 / 0.67 |
| `:` of answer | 0.96 / 0.92 / 0.66 | 1.00 / 0.98 / 0.75 | 1.00 / 0.99 / 0.91 | 1.00 / 1.00 / 0.93 | 1.00 / 1.00 / 0.97 |
| last token | 0.64 / 0.25 / 0.37 | 0.63 / 0.30 / 0.43 | 0.69 / 0.36 / 0.49 | 0.78 / 0.54 / 0.57 | 1.00 / 0.99 / 0.93 |

![the two gates' values over the layers](figures/big_timeline_coder14b_q5.png)

At the newline of the last gate's line one threshold separates the output from layer 28 (AUC 0.98), and
what lies along the direction is not the gate's value (shares 0.78 and 0.44). At `answer` the AUC reaches
1.00 by layer 32 with a share of 0.93 for a last OR, but the share for a last AND stays between 0.63 and
0.72 from layer 28 on, the level of a count of the two operands. That is not yet a value. A made-up state that holds the
output under one gate word and a count under the other gives exactly these numbers (AUC 1.00, shares 1.00
and 0.67 in the self-test), and a high share under a last OR alone can come from a state that holds no
gate at all: the `:` has 0.98 already at layer 26, before the middle gate's value exists. The value is
formed where both shares are high, and that is the `:` after `answer`. A last OR is at 0.98 there by layer
32, and a last AND rises from 0.75 at layer 32 to 0.91 at layer 36 and 0.97 at layer 46. Its operand, the
middle gate's value, is at the same token from layer 32 (previous section). At the last token, where the
answer is read, no threshold separates the output until the final layers (AUC 0.78 at layer 40 and 1.00
at layer 46, the last layer saved; the model has one more). Three control tokens that cannot know both
operands of the last gate (the newline of the middle line, the last line's gate word, and its first
operand) stay at an AUC of 0.81 or less (0.76 or less from layer 24, the first layer the table shows).

So the two values appear one after the other in the single pass, at different tokens: the middle gate's
at the end of its own line by layer 28, the last gate's at the `:` of `answer` by layer 36, and the result
reaches the last token in the final layers.

### Moving the value changes the answer in the right prompts, by about a seventh of the full effect

If that coordinate were the one place where the gate's value is kept for the rest of the computation,
writing the other value there would give the answer of the circuit with the gate flipped: another answer
where the last gate lets the middle gate through ("open": an OR whose other operand is 0, an AND whose
other operand is 1), and the same answer where the last gate hides it. I pushed the coordinate along D
towards the gate's other value at the three tokens where the value is cleanest (the number of the second
operand and the newline of the middle gate's line, and the token that names the gate in the last line), at
every layer from 26 to 46 (`src/lm_depth2_dir.py`; direction and step come from the other placements). The
step is the gap between the gate's two values along D, averaged over the two forms. The two forms' gaps
differ twofold (48.1 with an AND and 22.6 with an OR at the newline at layer 28), so at layers 28 to 36
the step takes an AND prompt 0.70 to 0.81 of the way to its other value and an OR prompt 1.31 to 1.78
times the way, depending on the token. This edit is a push of one size in the right direction, not the
other value written exactly; the swaps further down write exact values.

| edit | last gate | prompts | shift of the logit difference towards the written value | answers that change |
|---|---|---|---|---|
| along D | open | 96 | +1.55 ± 0.15 | 0.10 of 93 |
| along D | hides the middle gate | 96 | +0.03 ± 0.01 | 0.00 of 96 |
| same size along a random direction orthogonal to D | open | 96 | +0.10 ± 0.02 | 0.01 of 93 |
| same size along a random direction orthogonal to D | hides the middle gate | 96 | −0.02 ± 0.01 | 0.00 of 96 |

The edit acts where the circuit says it should: +1.55 logits where the last gate is open (+1.77 ± 0.26
with an AND in the middle, +1.34 ± 0.14 with an OR) and +0.03 where it hides the middle gate. A push of
the same size along a random direction moves the open prompts by +0.10 ± 0.02, a fifteenth as much; one
random direction was drawn per token and layer, so that control is a single draw, and because the draws
of the 21 layers are independent it adds more to the state than the edit does (about 4.6 steps in all;
the section on chains of three gates shows what that does to read-offs in the last layers). The
hidden prompts are a weak test taken alone: there the unedited answer hardly depends on the operands by
any route (the two prompts of a pair, defined below, are 0.61 logits apart, against 9.62 where the last
gate is open), so little could move it. The control that counts for the open prompts is the random
direction. The unedited copies of the value follow in part: the projection of the token that names `c` on its own
direction moves by 0.18 of its gap at layer 28 and 0.35 at layer 46, and the newline of the last line by
0.23 to 0.30. But 1.55 logits is a small part of what the gate is worth. The mean answers of the cells with
the gate at 0 and at 1 are 8 to 11 logits apart, and the edited prompts go 0.07 to 0.21 of that way.

To see what share of the gate's effect each part of the model carries, I replaced states by those of a
paired prompt (`src/lm_depth2_swap.py`). A pair is two prompts of one cell (form, placement, value of `c`)
whose operands give the middle gate different values; 48 pairs, each run in both directions, 96 runs per
condition. In the 48 runs with an open last gate the two prompts have different answers, 9.62 logits
apart on average, and the model has all of them right; "way" is how far the edited run goes from the base
prompt's logit difference to the paired prompt's (0: nothing happened, 1: the answer is the paired
prompt's; the standard error leaves one run out at a time, with the two directions of a pair counted as
separate runs). In the 48 runs where the last gate hides the middle gate the answer should not move. In
the rows that take a coordinate, the rest of the state is held at the prompt's own saved state at every
edited layer, and in the rows that take everything but a coordinate, the coordinate is held at the
prompt's own value: the two are complements.

| taken from the paired prompt | at which tokens | layers | way, open pairs | shift where the gate is hidden (logits) |
|---|---|---|---|---|
| whole state | every token of both gate lines | all | 0.540 ± 0.050 | +0.11 ± 0.06 |
| whole state | every token of both gate lines | 26 on | 0.510 ± 0.049 | +0.23 ± 0.04 |
| whole state | every token of the middle gate's line | all | 0.482 ± 0.049 | +0.22 ± 0.06 |
| whole state | every token of the last gate's line | all | 0.261 ± 0.046 | −0.14 ± 0.05 |
| whole state | the three tokens of the edit above | 26 on | 0.319 ± 0.041 | +0.21 ± 0.03 |
| the coordinate along D | the same three | 26 on | 0.135 ± 0.022 | +0.13 ± 0.03 |
| the two coordinates along VA and VO | the same three | 26 on | 0.154 ± 0.028 | +0.11 ± 0.03 |
| everything but the coordinate along D | the same three | 26 on | 0.114 ± 0.028 | +0.07 ± 0.03 |
| everything but the two coordinates | the same three | 26 on | 0.101 ± 0.028 | +0.12 ± 0.03 |
| whole state | second operand and newline of the middle line, every token of the last line | 28 on | 0.303 ± 0.043 | +0.08 ± 0.04 |
| the coordinate along D | the same | 28 on | 0.098 ± 0.018 | +0.12 ± 0.02 |
| the two coordinates along VA and VO | the same | 28 on | 0.130 ± 0.024 | +0.10 ± 0.02 |
| everything but the coordinate along D | the same | 28 on | 0.120 ± 0.032 | −0.04 ± 0.04 |

![how far the answer follows each swap](figures/big_ways_coder14b_q5.png)

Four things can be read off the table.

The gate lines carry about half of the operands' effect on the answer. With every token of both lines
taken from the paired prompt at every layer, the answer goes 0.54 of the way. The other half must reach
the answer tokens straight from the input lines, the only other tokens that differ between the two
prompts. What the gate lines give, they give late: taken from layer 26 on, they give 0.51. The half is an
average over unlike cases, which the next section takes apart: with an AND in the middle the swap moves the
answer +8.81 of +9.74 logits when the prompt has one operand at 1 and the paired prompt both, and +1.72 of
+13.32 when the prompt has none.

Most of it is in the middle gate's line (0.48 alone). The last line alone gives 0.26 and the two together
0.54, so the answer tokens read the middle line themselves and not only through the last line.

The three tokens where the value is cleanest carry about a third (0.32, swapped from layer 26). The wider
set with every token of the last line gives 0.30, but it was swapped from layer 28, so the two rows differ
in the first layer as well as in the tokens and do not show what the extra tokens add.

Within those tokens the value coordinates carry about half of what the tokens carry: 0.135 for D and
0.154 for the two gate-specific coordinates, against 0.101 to 0.114 for everything else in the state.
The two parts add to less than the whole (0.25 of 0.32), so some of the effect needs both.

The read-offs downstream say the same. With the coordinate replaced at every token of the gate lines that
has one, the output's read-off at the `:` of `answer` (previous section) moves 0.10 to 0.19 of the way to
its value in the paired prompt, and with the whole states of those tokens 0.32 to 0.44; where the last
gate hides the middle gate it stays within 0.04 of a gap. The tokens late in the last line follow in part
as well. With the coordinate swapped at the three tokens, the token that names `c` goes 0.27 to 0.44 of
the way to what it reads in the paired prompt, and the last line's newline 0.26 to 0.38; with the whole
states of the three tokens swapped, 0.45 to 0.52 and 0.48 to 0.58. So a token late in the last line does
not just copy the value from these three: about half of what lies along its value direction comes from
somewhere else.

The coordinate is therefore used, in the right direction and mostly where the circuit says the gate
matters: swapping it moves the answer 0.135 of the 9.62 logits that separate an open pair, and by +0.13
logits in a hidden pair. It is one input to the answer among several. The picture of a single stored
variable that everything downstream reads does not hold for this model, even though the variable is there
to be read.

### The gate lines and the input lines both reach the answer: they add with an OR, and with an AND the answer needs both

The swaps leave about half of the operands' effect to a route that does not pass through the gate lines.
To see what each route contributes I crossed them (`src/lm_depth2_cross.py`, with a self-test on made-up
tables). In each of the 24 open cells the prompt is run with each of the four assignments x of the middle
gate's operands, while every token of both gate lines, at every layer, is given its state from the
unedited run of each assignment y. The input lines then say x, the gate lines say y, and the answer
tokens see both. With x equal to y nothing is changed, and those runs reproduce the saved logit
differences to 0.0000. The mean logit differences, by how many operands each side says are at 1 (bold:
the unedited model; the four-by-four tables are in the figure and in table `big_cross`):

| AND in the middle (AND>OR, `c` at 0, 12 cells): the input lines say | the gate lines say none | one | both |
|---|---|---|---|
| none | **−7.23** | −7.29 | −5.46 |
| one | −6.30 | **−3.89** if it is the same operand, −5.24 if the other | +4.87 |
| both | −5.58 | −1.45 | **+5.91** |

| OR in the middle (OR>AND, `c` at 1, 12 cells): the input lines say | the gate lines say none | one | both |
|---|---|---|---|
| none | **−3.06** | −0.26 | −0.38 |
| one | +1.14 | **+4.49** if it is the same operand, +3.97 if the other | +4.42 |
| both | +4.53 | +5.57 | **+5.51** |

![the two routes crossed](figures/big_cross.png)

The figure has one row of panels per run: the 3B model, the 14B model, the 14B model on the two forms with
the same word twice (the end of this section), and the 14B model with only the value coordinate taken from
the other assignment (the next section). An outlined entry is the unedited model.

With an AND in the middle the answer is 1 only where the gate lines say that both operands are 1 and the
input lines say that at least one is. Those two entries have means of +4.87 and +5.91, and 35 of their 36
runs give the answer 1; the seven other entries have negative means, and 12 of their 156 runs give 1. Each
side can veto the other: gate lines that say both leave the answer at −5.46 where the input lines say
none, and input lines that say both leave it at −5.58 where the gate lines say none.

With an OR in the middle the two sides add. The input lines move the answer by 6 to 8 logits whatever the
gate lines say, and the gate lines add 1 to 3. The means follow the input lines in sign in every entry,
though barely where they say none and the gate lines say one or both (−0.26 and −0.38; 18 of those 36
runs give the answer 1).

Each cell's table splits exactly into an effect of the rows (the input lines), an effect of the columns
(the gate lines) and a rest that is zero if the two add. The shares of the variance, as means over the 12
cells with standard errors, and the effect of each side by what the other side says:

| | AND in the middle | OR in the middle |
|---|---|---|
| share of the input lines | 0.261 ± 0.032 | 0.746 ± 0.037 |
| share of the gate lines | 0.585 ± 0.034 | 0.186 ± 0.030 |
| share that is not additive | 0.154 ± 0.006 | 0.067 ± 0.010 |
| input lines, both minus none, where the gate lines say none / one / both | +1.65 ± 0.23 / +5.84 ± 0.67 / +11.37 ± 0.30 | +7.59 ± 0.57 / +5.83 ± 0.56 / +5.88 ± 0.53 |
| gate lines, both minus none, where the input lines say none / one / both | +1.78 ± 0.25 / +11.17 ± 0.27 / +11.50 ± 0.33 | +2.68 ± 0.88 / +3.28 ± 0.58 / +0.98 ± 0.20 |

Under a sum the three numbers in each of the last two rows would be equal. With an OR the input lines'
three nearly are, and the gate lines' effect is small throughout, smallest where the input lines say both.
With an AND each side's effect is six to seven times larger where the other side says both than where it
says none. The share that is not additive understates this: a table that is exactly 1 where the columns
say both and the rows say at least one, and 0 elsewhere, splits into 0.08, 0.69 and 0.23, so 0.154 is most
of what a pure conjunction would leave.

The two sides hand on different things. What the gate lines hand on has the shape of the gate's value
whatever the input lines say. Between the columns "none" and "both", the columns with one operand at 1 lie
at −0.03, 0.16 and 0.36 of the way with an AND, where the gate's value puts them at 0, and at 1.04, 0.94
and 1.06 with an OR, where it puts them at 1. What the input lines hand on is not the gate's value. The
rows with one operand at 1 lie at 0.57, 0.47 and 0.91 of the way from "none" to "both" with an AND, where
an AND of the operands would give 0, and at 0.55, 0.77 and 0.82 with an OR. In these two forms that is
between a count of the operands and "some operand is 1" under either middle word. It is not blind to the
gate words, though. The two forms differ in the last gate as well as in the middle one, and the forms with
the same word twice, at the end of this section, show the level moving with each of the two words. The
answer tokens can read the operands and the gate words, so they could work the gate out again, and they
go a small part of the way.

So two things reach the answer tokens: from the gate lines something with the shape of the gate's value,
and from the input lines something cruder that is not the gate's value. The cross does not say in what
form the gate lines hand the value on, as the coordinate of the earlier sections or as codes of the
operands that a later token combines; the next section asks that. With an OR in the middle the cruder
signal already has the right sign, since an OR is "some operand is 1", and the gate lines add margin; that
is why they carry a fifth of the variance there. With an AND it cannot decide, because one operand at 1
and both at 1 must give different answers, and the gate lines decide. The one form that fell short of a
step in the behaviour section, AND>OR with one operand at 1 (−3.89), is the entry in which the gate lines
say 0 against input lines that lean the other way.

The split by gate word shows in the swaps of the previous section too. With both gate lines taken from
the paired prompt the answer goes 0.68 ± 0.07 of the way with an AND in the middle and 0.33 ± 0.06 with
an OR, and with the value coordinate at the three tokens 0.15 ± 0.04 and 0.12 ± 0.02.

The two forms differ in the last gate and in the value of `c` as well as in the middle gate, so the split
could go with any of the three. I therefore ran the same cross on the two forms with the same word twice,
AND>AND (open with `c` at 1) and OR>OR (open with `c` at 0), all 192 prompts of which the model answers
correctly. Each middle gate then appears under each last gate and with each value of `c`:

| | AND>OR | AND>AND | OR>AND | OR>OR |
|---|---|---|---|---|
| share of the input lines | 0.261 ± 0.032 | 0.156 ± 0.020 | 0.746 ± 0.037 | 0.883 ± 0.013 |
| share of the gate lines | 0.585 ± 0.034 | 0.688 ± 0.026 | 0.186 ± 0.030 | 0.072 ± 0.009 |
| share that is not additive | 0.154 ± 0.006 | 0.157 ± 0.010 | 0.067 ± 0.010 | 0.046 ± 0.006 |
| input lines, both minus none, where the gate lines say none / one / both | +1.65 ± 0.23 / +5.84 ± 0.67 / +11.37 ± 0.30 | +1.28 ± 0.29 / +2.19 ± 0.36 / +10.39 ± 0.23 | +7.59 ± 0.57 / +5.83 ± 0.56 / +5.88 ± 0.53 | +11.45 ± 0.23 / +11.14 ± 0.41 / +11.09 ± 0.47 |
| gate lines, both minus none, where the input lines say none / one / both | +1.78 ± 0.25 / +11.17 ± 0.27 / +11.50 ± 0.33 | +2.45 ± 0.26 / +8.77 ± 0.71 / +11.57 ± 0.43 | +2.68 ± 0.88 / +3.28 ± 0.58 / +0.98 ± 0.20 | +1.82 ± 0.29 / +4.53 ± 0.56 / +1.46 ± 0.13 |

The split goes with the middle gate's word. With an AND in the middle, under either last gate, the gate
lines carry most of the variance and each side's effect is several times larger where the other side says
both than where it says none. With AND>AND the answer is again 1 only where the gate lines say both and
the input lines say at least one: in 29 of those 36 runs, and in none of the 156 others. With an OR in the
middle, under either last gate, the input lines carry most of the variance and their effect depends little
on what the gate lines say: in OR>AND it is about a quarter smaller where they say one or both than where
they say none, and in OR>OR it is the same.

What the input lines hand on changes with both gate words (the eleventh referee set the four forms side by
side). Averaged over what the gate lines say, the rows with one operand at 1 lie at 0.48 of the way from
"none" to "both" in AND>AND, at 0.68 in AND>OR, at 0.71 in OR>AND and at 0.86 in OR>OR. An OR in place of
an AND raises the level by about a fifth of the way, in the middle and at the last gate alike, and in the
two mixed forms the two shifts cancel, which is why their levels are alike. Row by row the level is lower
with an AND in the middle in all six comparisons (0.23, 0.20 and 0.64 in AND>AND against 0.55, 0.77 and
0.82 in OR>AND, and 0.57, 0.47 and 0.91 in AND>OR against 0.69, 0.91 and 0.95 in OR>OR). So the direct
route is a count where both words are AND and comes close to an OR where both are OR. For OR>OR that needs
no gate, because its output with `c` at 0 is "some input is 1". The twin for AND>AND with `c` at 1, "all
inputs are 1", would put the level at 0, and the route does not go there. With AND>AND the input lines'
route is also small unless the gate lines say both (+1.28 and +2.19 against +10.39).

### Of what the gate lines hand on, the value coordinate is a part, and what it does depends on what the input lines say

The same cross with one coordinate in place of the gate lines asks how much of the gate lines' part is the
value coordinate. Everything is left to the model except the coordinate along D at the three tokens of the
direction edit, from layer 26 on, which is set to what it is in the unedited run of assignment y
(`--conds "Dproj@arg2+nl+use:26"`; the direction is held out as before). The rest of each state is what
the model computes from the prompt's own operands. This is the edit of the question in its plainest form:
one posited read-off coordinate is written, and the model runs on.

| AND in the middle (12 cells): the input lines say | the coordinate says none | one | both |
|---|---|---|---|
| none | **−7.23** | −7.35 | −7.19 |
| one | −3.00 | **−3.89** if it is the same operand, −4.17 if the other | −0.19 |
| both | +5.50 | +4.83 | **+5.91** |

| OR in the middle (12 cells): the input lines say | the coordinate says none | one | both |
|---|---|---|---|
| none | **−3.06** | −1.94 | −2.23 |
| one | +3.44 | **+4.49** if it is the same operand, +4.45 if the other | +4.38 |
| both | +5.20 | +5.56 | **+5.51** |

The coordinate moves the answer the way the gate's value should, and only where the input lines leave the
answer open. With an AND and one operand at 1, writing the coordinate of "both" raises the logit
difference by +3.70 ± 0.33 (standard errors here are over the 12 cells of a form), which is 0.38 of the
9.80 logits that really setting the other operand to 1 makes, and 11 of those 24 runs give the answer 1. Where the input lines say none the same coordinate does
nothing (+0.05 ± 0.03): the veto of the previous section holds against the coordinate as it does against
the whole gate lines. Where the input lines say both, taking the coordinate down to "one" or "none" costs
−1.08 ± 0.25 and −0.42 ± 0.08 logits of the 9.80 and 13.15 that the real changes make, and no answer
changes. With an OR the coordinate is worth about a logit where the input lines say none (+1.12 ± 0.27 and
+0.82 ± 0.18 for "one" and "both", of 7.55 and 8.56), −1.05 ± 0.18 where they say one and it is set to
"none", and −0.31 or less in size elsewhere.

Set against the whole gate lines in the same entries, the coordinate does two fifths of the work of
turning a gate on (+3.70 of +8.76 for the AND, +1.12 of +2.80 for the OR) and less of turning one off
(−1.08 of −7.36 for the AND with both operands at 1, −1.05 of −3.35 for the OR). In shares of the variance
the rows now have 0.927 ± 0.012 with an AND and 0.976 ± 0.006 with an OR, the coordinate 0.041 ± 0.007 and
0.016 ± 0.004, and the rest 0.033 ± 0.006 and 0.008 ± 0.003; the rows are larger than before because the
gate lines' other content now follows the input lines.

One entry shows that the answer reads the coordinate and not the assignment it was taken from. With an
AND, the coordinate of "none" written into a prompt with one operand at 1 raises the logit difference by
+0.89 ± 0.13, although really setting that operand to 0 lowers it by 3.35. Along D the states with no
operand at 1 lie above those with one (by 0.31 to 0.43 of a gap at the newline at layer 30), so writing
"none" moves the coordinate up, and the answer goes up with it.

The swaps of the previous sections, split by the operands of the two prompts, agree (table `big_swap`;
each number is a mean over 4 pairs). With an AND in the middle, the coordinate taken from the prompt with
both operands at 1 moves a prompt with one operand at 1 by +3.60 and +3.79 logits (of 9.74 and 11.11) and a
prompt with none by +0.02 (of 13.32); taken the other way it moves the prompt with both by −0.84 and −1.53.

This cross, like the one before it, was run in the 24 cells where the last gate is open. In those cells the
gate's value equals "at least two of the three inputs are 1" under either gate word (an AND in the middle
is open with `c` at 0, an OR with `c` at 1), so the runs of this section cannot tell a coordinate for the
gate's value from a coordinate for that threshold. The unedited read-off can: among the 96 hidden prompts,
where the two differ, one threshold along D separates the gate's value with an AUC of 0.99 at the newline
at layer 30 (table `big_tokens`), where a read-off of the threshold would give one half and a count of the
three inputs five eighths (both by enumeration of the eight hidden assignments). The section on the inputs
below tests the same point with an edit that was run in the hidden cells as well.

### The circuit's output sits on one coordinate at the answer tokens, and the last token takes nine tenths of its answer from it

The last gate's value is formed at the `:` of `answer` ten layers before the last token gives the answer. If
the last token takes its answer from that coordinate, replacing the coordinate should replace the answer.
The same 48 pairs as above, edited at those two tokens (`src/lm_depth2_swap.py`; the direction is the
held-out one of the section on the last gate's value, built from the saved states of the other placements
and never from the model's answers):

| taken from the paired prompt, at `answer` and its `:` | layers | way, open pairs | answers that take the paired prompt's sign | shift where the gate is hidden (logits) |
|---|---|---|---|---|
| whole state | 36 on | 0.974 ± 0.006 | 1.00 of 48 | +0.59 ± 0.05 |
| the coordinate along the output's direction, the rest held at the prompt's own states | 36 on | 0.913 ± 0.012 | 1.00 of 48 | −0.23 ± 0.04 |
| everything but that coordinate, the coordinate held at the prompt's own | 36 on | 0.057 ± 0.012 | 0.00 of 48 | +0.83 ± 0.05 |
| the coordinate, written at layers 30 to 36 and nothing else touched | 30 to 36 | 0.890 ± 0.016 | 0.96 of 48 | +0.04 ± 0.03 |

From layer 36 on the last token takes its answer from these two tokens (0.97), and within them from one
coordinate of the 5,120 at each token and layer (0.91). The direction is found separately at each layer
and turns: at the `:`, the directions of layers 36 and 46 have a cosine of 0.43. Everything else in the
two tokens' states carries 0.06 of the way, about half a logit. The split is the same for both forms (0.90
with an OR last and 0.93 with an AND last).

The last row is the test in the form the question asks for. One coordinate is written at two tokens over
seven layers, nothing else is touched, and the model runs on. The later layers build on what was written.
After layer 36 the unedited difference between the two prompts along the output's direction keeps growing,
1.96-fold at `answer` and 3.46-fold at the `:` by layer 46, and the direction turns (its cosine with the
direction of layer 36 is 0.54 and 0.43 at layer 46). The edited prompt's difference from its own unedited
run grows with it. As a part of the unedited difference between the two prompts it is 0.94 and 0.95 four
layers after the edit ends and 0.83 and 0.96 at layer 46, where a written vector that the later layers
left in place and did not build on would read 0.27 and 0.12 (table `big_swap`). On the direction of layer
36 held fixed, the edited run reads 0.98 to 1.04 of the amount written at `answer` at the later layers
tabulated and 1.05 to 1.47 at the `:`, and the paired prompt's own difference from the prompt reads 1.00
to 1.07 and 1.06 to 1.48 there. So the later layers treat the written coordinate as they treat the model's own. (The
edit was run a second time to store this, and gave the same logit differences. An earlier version of this
paragraph said that the coordinate stays where it was put and gave the ratios on the turning direction as
evidence, which they are not; the twelfth referee made the point for Phi-4.) The last token's own read-off of the output follows the two tokens: it has moved by 0.11 of the
difference between the two prompts at layer 36, by 0.37 at layer 40 and by 0.85 at layer 46.
The answer follows, 0.89 of the way, and 46 of the 48 answers become the paired prompt's. Where the last
gate hides the middle gate, the two prompts of a pair have the same output and nearly the same
coordinate, and the answer does not move (+0.04 ± 0.03, which is the size of the rounding noise: the
states of these two tokens were saved in 16 bits, and writing a prompt's own saved states back moves its
logit difference by up to 0.03).

The hidden pairs show what the coordinate is not. Their unedited answers still differ a little with the
middle gate's value, by 0.61 logits on average in size and by +0.55 towards the gate's value, which the
circuit says they should not. The whole-state
swap carries that difference over (+0.59), and it comes with the rest of the state (+0.83) and not with
the coordinate (−0.23). So the coordinate holds the circuit's output, and the small dependence that the
circuit does not have travels beside it.

This is a variable in the sense of the question: a direction from which the value is read, an edit of
one coordinate that changes the answer as the circuit says, and a reader that takes nine tenths of its
answer from it. It is
the last variable of the circuit, the answer one step before it is said, so it shows that this model
makes and reads such a code, not that every intermediate variable has one. The middle gate's value has
the read-off direction and a part of the rest.

The output's coordinate is not the direction along which a gate line holds its value. The output's
direction at the `:` and the middle value's direction at the end of its line have a cosine of 0.06 at
layer 36 and after (table `big_geometry`), though each is well determined: built from the placements on
one pair of input lines and from the others, the output's direction agrees with itself at 0.94 and the
middle value's at 0.84. The output's own direction at the newline of the last gate's line, where the
value is not yet finished, is equally far from the coordinate at the `:` (cosine 0.52 at layer 28 and
0.06 at layer 36). The ends of the gate lines do share a direction, as the chains of three gates below
show; the answer tokens use another. The output's direction also turns as it is handed on: at the last
token at layer 46, the last one saved, it has a cosine of 0.58 with the direction at the `:`.

The two gate words do not write the output along one direction from the start. A value written along one
direction under both words makes the pair term of the last gate's operands point opposite ways under an
AND and under an OR, a cosine of −1. At the `:` the cosine is +0.56 at layer 28, −0.36 at layer 36 and
−0.81 at layer 46. A positive cosine means that the pair term has a part that keeps its sign when the gate
word changes, which no value of the gate gives, and that part shrinks against the part that flips as the
layers go on. I did not test what it is.

### An input's value sits on one direction at every token that names it, and writing it there moves the gate's read-off as the gate requires

The gate's value is one kind of variable. The inputs are the other, and the tokens that name an input as
an operand are where the small model of Part 1 kept its working copies. In the 14B model those tokens
hold the input's value on one direction. I took the effect of an input on a token's state (the mean state
with the input at 1 minus the mean with it at 0) at three use sites: the tokens that name the first and
the second operand of the middle gate, and the token that names `c` in the last gate's line. Along the
direction built from the placements in which the operand is another input line, one threshold separates
the two values of the named input (AUC 1.00 at each site from layer 24 on with each placement's
projections centred, and from layer 24 to layer 42 with nothing subtracted; at layers 44 and 46 the
uncentred values are 0.88 to 0.97 for the middle gate's two operands), and a placement's own effect
has a cosine of 0.73 to 0.86 with that direction up to layer 34. The direction is also the same from one
use site to the next: the summed effects at two sites have a cosine of 0.89 to 0.95 at layers 22 to 30
(table `big_usesites`). So at these layers there is one direction per layer for "the value of the input
named here", whichever input it is and whichever operand of whichever gate names it. Later the sites drift
apart: at layer 46 the cosines are 0.69 to 0.77. At the two sites saved from
layer 0, the code is weak up to layer 10: the effect is under 1 in length, though one threshold along the
held-out direction already separates the two values in part (AUC 0.70 to 0.80). It grows between layers
12 and 16 (length 1.4 and 9.7 at the middle gate's second operand) and reaches most of its size at layers
26 to 28 (58.1 and 68.4, then 74.5 at layer 30), the layers at which the gate's value appears at the end
of the line.

A gate's value, at the token where a later line names the gate, lies partly along the same direction. The
cosine between the gate's read-off direction D at that token and the input-value direction at the token
that names `c` in the same line is 0.45 to 0.55 from layer 28 to layer 36. Split by gate word, an AND's
value has 0.47 to 0.58 and an OR's 0.06 at layer 28 and 0.27 to 0.28 from layer 30. So the model has no
single code for "the value of the variable named here" that covers inputs and gates alike, as the small
model's first training run had, and the codes of the two kinds of variable overlap by about half.

An edit asks more than a read-off. At the token that names an operand of the middle gate I set the
coordinate along the input-value direction to what it is in the prompt with that operand flipped, from
layer 16 on, and left everything else to the model (`src/lm_depth2_cross.py --conds
"Iproj@midarg1:16,Iproj@arg2:16"`). The direction comes from neither the edited variable nor the edited
token: it is the effect of `c`'s value at the token that names `c` in the last gate's line, summed over
the placements in which `c` is another input line than the one named at the edited token. These are 8 of
the 12 placements and they include the edited prompt's own, so the direction is held out by input line
and not by prompt (the twelfth referee's reading of the code; the prompt itself enters the sum with a
weight of one in 64). If the model
computes the gate from this coordinate, the gate's value downstream should become that of the circuit with
the operand flipped. It should change where the other operand lets it (at 1 for an AND, at 0 for an OR)
and stay where the other operand hides the flip. Each cell of the table gives the change of the gate's
read-off, on D at the newline of the gate's line at layer 30 and in units of the gap between the gate's
two values, and then the change of the logit difference; in brackets what really flipping the operand
does. The unit is the mean of the two forms' gaps over all prompts of the other placements. In the cells
of this table an AND's two values lie 1.07 units apart and an OR's 0.72, and the comparison of an edit
with its real flip does not depend on the unit. The last pair of columns takes the whole state of the
token from the flipped prompt. 24 open cells, 12 per form:

| operands at 1, before → after | the gate | first operand's coordinate: read-off | answer | second operand's coordinate: read-off | answer | first operand's whole state: read-off | answer |
|---|---|---|---|---|---|---|---|
| AND: none → one | stays | −0.03 (−0.43) | +0.05 ± 0.06 (+2.68) | +0.13 (−0.31) | +0.14 ± 0.07 (+4.02) | −0.09 (−0.43) | −0.02 ± 0.04 (+2.68) |
| AND: one → none | stays | −0.03 (+0.43) | −1.20 ± 0.48 (−2.68) | −0.12 (+0.31) | −2.52 ± 0.62 (−4.02) | −0.04 (+0.43) | −1.47 ± 0.52 (−2.68) |
| AND: one → both | changes | +0.66 (+1.13) | +5.74 ± 0.71 (+9.13) | +0.85 (+1.26) | +6.43 ± 0.67 (+10.47) | +0.89 (+1.13) | +7.68 ± 0.69 (+9.13) |
| AND: both → one | changes | −1.08 (−1.13) | −3.22 ± 0.71 (−9.13) | −1.21 (−1.26) | −4.54 ± 0.96 (−10.47) | −1.14 (−1.13) | −3.84 ± 0.67 (−9.13) |
| OR: none → one | changes | +0.52 (+0.76) | +1.46 ± 0.37 (+7.60) | +0.59 (+0.77) | +1.92 ± 0.43 (+7.49) | +0.71 (+0.76) | +3.12 ± 0.52 (+7.60) |
| OR: one → none | changes | −0.45 (−0.76) | −2.07 ± 0.47 (−7.60) | −0.62 (−0.77) | −2.18 ± 0.47 (−7.49) | −0.59 (−0.76) | −2.31 ± 0.52 (−7.60) |
| OR: one → both | stays | −0.02 (−0.15) | −0.44 ± 0.08 (+1.07) | −0.02 (−0.14) | −0.23 ± 0.13 (+0.97) | −0.06 (−0.15) | −0.05 ± 0.13 (+1.07) |
| OR: both → one | stays | −0.08 (+0.15) | −0.12 ± 0.05 (−1.07) | −0.06 (+0.14) | −0.02 ± 0.04 (−0.97) | −0.00 (+0.15) | −0.08 ± 0.05 (−1.07) |

The gate's read-off moves where the circuit says the gate changes and stays where it says the gate stays.
In the four rows where the gate changes, one coordinate at one token moves the read-off, fourteen layers
after the edit starts and one to four tokens on, by 0.45 to 1.21 of the gap, where the real flip moves it
by 0.76 to 1.26. Turning an AND off is complete (−1.08 and −1.21 against −1.13 and −1.26), turning it on
reaches 0.6 to 0.7 of the real change, and an OR goes 0.6 to 0.8 of the way in either direction. In the
four rows where the other operand hides the flip the read-off moves by 0.13 of a gap at most. At the
token that names the gate in the last line and at layers 28, 34 and 40 the pattern is the same with a
narrower margin: over both tokens and the four layers the largest change in a row where the gate stays is
0.24 of a gap and the smallest in a row where it changes is 0.42 (table `big_cross`). Where the gate
stays, really flipping the operand still moves the read-off by 0.14 to 0.43 of a gap, because the read-off
is not a pure value, and the edit does not reproduce that part.

The tenth referee found two gaps in this reading, and two more runs close them. In the 24 open cells the
gate's value equals "at least two of the three inputs are 1" (an AND is open with `c` at 0, an OR with `c`
at 1), so a read-off that followed that threshold, with no gate word read, would move in the same rows.
And what the edit writes is the flipped prompt's coordinate, which at the second operand's token could
already depend on the gate word or on the other operand. The first run is the same edit in the 24 cells
where the last gate hides the middle gate (an AND with `c` at 1, an OR with `c` at 0). There the threshold
changes in exactly the rows in which the gate stays. The second run writes a fixed step in place of the
flipped prompt's coordinate (`Istep` in `src/lm_depth2_cross.py`): the prompt's own coordinate plus or
minus the gap between an input at 1 and an input at 0, which is taken from `c`'s token in the same
placements as the direction. What is written then depends on neither the other operand nor the gate word. The
table gives the change of the gate's read-off at the newline at layer 30 in the hidden cells, with the
real flip in brackets:

| operands at 1, before → after | the gate | the threshold | first operand's coordinate | fixed step at the first operand | fixed step at the second operand |
|---|---|---|---|---|---|
| AND, `c` at 1: none → one | stays | changes | +0.05 (+0.07) | +0.06 | +0.12 (+0.09) |
| AND: one → none | stays | changes | −0.12 (−0.07) | −0.13 | −0.14 (−0.09) |
| AND: one → both | changes | stays | +0.88 (+1.45) | +0.92 | +1.08 (+1.48) |
| AND: both → one | changes | stays | −0.99 (−1.45) | −1.10 | −1.30 (−1.48) |
| OR, `c` at 0: none → one | changes | stays | +0.22 (+0.55) | +0.32 | +0.44 (+0.61) |
| OR: one → none | changes | stays | −0.25 (−0.55) | −0.47 | −0.84 (−0.61) |
| OR: one → both | stays | changes | −0.08 (−0.11) | −0.07 | −0.00 (−0.05) |
| OR: both → one | stays | changes | +0.00 (+0.11) | −0.03 | −0.09 (+0.05) |

The read-off follows the gate and not the threshold. Where the gate changes and the threshold stays, the
edit of the first operand's coordinate moves it by 0.22 to 0.99 of a gap, two fifths to two thirds of the
real change. Where the threshold changes and the gate stays, it moves by 0.12 at most. With the open cells
the edit has now been run under each gate word with each value of `c`, and in all four the read-off moves
in the rows where the gate named in the line changes. The newline of the gate's line comes before the last
gate's line, so at this token the only gate word the model can have read is the gate's own. The rows of an
OR are smaller in these units because in the hidden cells an OR's two values lie 0.56 units apart at this
token and an AND's 1.49.

The fixed step gives the same pattern at both operands' tokens. For the hidden cells it is in the table.
In the open cells, with the step written at the first operand's token, the read-off moves by 0.58 to 1.16
of a gap in the four rows where the gate changes and by 0.20 at most in the four where it stays. At the
second operand's token it moves by 0.70 to 1.33 where the gate changes and by 0.27 at most where it stays.
The margin is narrowest there for an AND with `c` at 0, whose two rows with the gate unchanged move by
+0.27 and −0.26; these are the prompts in which the read-off of an AND is least clean, and the step is
larger than what a real flip changes along the coordinate in these rows (74.7 against 42.1; these and
the next four pairs are at layer 30, and the edit runs over layers 16 to 46). The referee's
suspicion about this token was right in one respect. At the second operand's token the flipped prompt's
coordinate differs from the prompt's by about two thirds as much in the rows where the gate stays as in
the rows where it changes (42.1 and 41.0 against 67.5 and 60.0), so the first edit wrote less where the
gate stays. At the first operand's token that difference is smaller (61.7 and 55.1 against 70.5 and
62.8). With the same step written in every row the gate's pattern is still there, so it does not come
from what the flipped prompt's coordinate carries beyond the input's value.

Those ranges are at the newline at layer 30. Over both read-off tokens and the four layers the order
holds in each control run, with less room (table `big_input_summary`; the twelfth referee's check). The
largest mean change in a row where the gate stays, against the smallest in a row where it changes, is
0.24 against 0.48 for the step at the first operand's token in the open cells and 0.50 against 0.58 for
the step at the second. In the hidden cells it is 0.14 against 0.20 for the first operand's coordinate,
0.15 against 0.26 for the step at the first operand's token and 0.25 against 0.39 for the step at the
second. The narrowest case is a leak of the written value past the gate. With the step at the second
operand's token, the read-off of an AND with `c` at 0 at the token naming the gate rises by +0.45, +0.42,
+0.39 and +0.38 of a gap at layers 28, 30, 34 and 40 when the operand is written from 0 to 1 beside
another operand at 0, and falls by −0.50, −0.29, −0.24 and −0.24 when it is written back. The AND does
not change in these rows, and really flipping the operand moves this read-off the other way (by 0.27 to
0.30). So at that token up to half a gap of what is read as the gate's value follows the written operand
and not the gate. All of these numbers are means over the 12 cells of a form. Single flips overlap: for
an OR in the hidden cells under the coordinate edit, the referee found flips with the gate unchanged that
move the read-off further than some flips that change it.

In the hidden cells the circuit's answer does not depend on the operand, and the three edits move the
model's answer by 0.45 logits at most, in the row where the AND is turned off (−0.41 ± 0.08 for the first
operand's coordinate, where the real flip gives −0.60).

In the open cells the answer follows where the gate changes, by less than the read-off: with an AND, +5.74
and +6.43 of the
9.13 and 10.47 logits of the real flip when the gate is turned on and −3.22 and −4.54 when it is turned
off; with an OR, +1.46 and +1.92 of about 7.5, and −2.07 and −2.18. The shortfall is the two-route
picture again. The operands also reach the answer from the input lines, and nothing written at the gate
line changes what the input lines say. In the row "AND: none → one", really setting one operand to 1
raises the answer by 2.68 or 4.02 logits with the gate still at 0, and the edit raises it by +0.05 and
+0.14. Against the whole gate lines in the same entries of the cross (+8.76 for turning the AND on, −7.36
for turning it off), one coordinate at one token does two thirds to three quarters of turning the AND on
and two fifths to three fifths of turning it off.

The edit also reaches the answer without moving the gate's read-off. In the row "AND: one → none" the
gate stays and its read-off stays (−0.03 and −0.12), and the answer falls by 1.20 ± 0.48 and 2.52 ± 0.62
logits. That is 0.45 and 0.63 of the real flip (−2.68 and −4.02), as large a part as in the rows where an
AND changes (0.35 to 0.63), and the whole state of the token gives −1.47 ± 0.52 there. In "OR: one → both"
the answer moves by −0.44 ± 0.08 where the real flip gives +1.07. So part of what the answer takes from an
operand passes through the operand's token in the gate line without showing in the gate's read-off. This
fits the cross of the two routes above, where the gate lines hand on more than the value coordinate.

The single coordinate does most of what the whole state of its token does with an AND: for the first
operand, +5.74 against +7.68 when the AND is turned on and −3.22 against −3.84 when it is turned off, and
for the read-off +0.66 against +0.89 and −1.08 against −1.14. With an OR it does nearly all when the gate
is turned off (−2.07 against −2.31) and under half when it is turned on (+1.46 against +3.12).

**Does the edit write a value, or only disturb the token?** The pattern over the rows does not settle
this, though an earlier version of this section argued that it did. An edit that only removed or weakened
the operand's value at its token would give the same rows with the same signs, because the model's own
gate decides where the operand matters (the twelfth referee's objection). A write differs from a removal
in that it carries the two prompts of a pair past each other: the prompt whose operand was written to 1
then reads above the prompt whose operand was written to 0. Take, in a cell, the rise of the gate's
read-off in the prompt whose gate should go from 0 to 1, add its fall in the prompt whose gate should go
from 1 to 0, and divide by the unedited difference between the two prompts. An edit that removes what
tells the two apart gives 1 at most, and an exchange gives 2. At the newline at layer 30 this measure is
1.28 to 1.64 for the coordinate edits in the open cells and 1.54 to 2.06 for the fixed step there, and
1.39 to 2.09 for the fixed step in the hidden cells, with standard errors of 0.04 to 0.11 over the 12
cells of a form (table `big_input_summary`, which reproduces the referee's numbers).

That measure counts one more thing, as the thirteenth referee pointed out. A part of the gate's read-off
follows the written operand whether or not the gate changes: it is the leak reported above. The sign of
what is written goes with the operand's value, so this part rises in the prompt written to 1 and falls in
the prompt written to 0. It adds to both terms of the measure, and a removal with such a leak can exceed 1.
The values above 2 are a sign of it. The two other flips of the same cell, in which the gate stays, measure
that part: the movement of the read-off where the operand is written to 1, less its movement where the
operand is written to 0. With that subtracted from the numerator, the fixed step gives 1.26 ± 0.07 to 1.94
± 0.08 over its eight cases at the newline at layer 30 (two operands, two gate words, open and hidden
cells), and 1.13 ± 0.06 at the least over the four layers. The coordinate edits in the open cells give
1.20 to 1.54. Cell by cell, the corrected measure of the fixed step is above 1 in 8 to 12 of the 12 cells
of a case at that token and layer, and the uncorrected one in all 12 in seven cases and in 10 in the
eighth. So at the end of the gate's line these edits write a value: after the edit the prompt written to 1
reads above the prompt written to 0, by more than the part that follows the operand itself. At the token
that names the gate in the last line the same holds from layer 30 on (1.22 ± 0.10 at the least over the
eight cases). It does not hold there at layer 28, where three of the eight cases cannot be told from 1
(1.04 ± 0.07, 1.06 ± 0.12 and 1.10 ± 0.07).

The exception at the newline is in the hidden cells, where the first operand's coordinate gives 1.28 ±
0.07 under an AND and 0.87 ± 0.05 under an OR at layer 30, and 1.17 ± 0.07 and 1.00 ± 0.09 after the
subtraction. Under an OR it gives 0.81 to 0.97 at the other three layers and 0.99 to 1.29 at the token
naming the gate, before the subtraction. That run alone cannot tell a write from a weakening under an OR.
The fixed step in the same cells can (1.42 ± 0.07, and 1.50 ± 0.12 after the subtraction).

The control that the edit lacked was then run: the same fixed step with the same signs, at the same token
and layers, along a random direction orthogonal to the input's direction (`Irand` in
`src/lm_depth2_cross.py`). The edit's own additions, carried on unchanged, displace the state by 1.27
steps at layer 30, because the input's direction turns a little from layer to layer, and this control
displaces it by one. A second control draws a new random direction at every layer, so that its additions
pile up to 2.22 steps at layer 30 and 4.07 at the last layer (`Irandl`). Both were run in the open and in
the hidden cells, with two draws of the directions. The first draw has the larger control at the first
operand's token only. The second draw, made after the thirteenth referee's report, has both controls at
both operands' tokens. The open and the hidden cells of a draw use the same directions, so they are not
independent draws, and the second draw is the only repetition.

Neither control carries the two prompts past each other. Over both draws, both read-off tokens and the
four layers, the measure is 0.02 to 0.24 for the smaller control and 0.06 to 0.39 for the larger, and
0.00 to 0.30 and 0.08 to 0.47 after the subtraction. The step gives 1.15 ± 0.06 at the least before the
subtraction and 1.04 ± 0.07 after it. Cell by cell there are two exceptions among the 2,684 entries of
the controls (a cell at one read-off token and one layer). One has a measure of 1.14
before the subtraction, and one other 1.18 after it. Both are hidden cells with an OR, read at the token
naming the gate at layer 28, where the two unedited prompts lie a tenth of a gap apart (0.097 and 0.094),
and no read-off in them moves by more than 0.108 of a gap.

In the rows where the gate changes, what the controls move is what a weakening of the operand's value
would move, as the twelfth referee's objection predicted. The larger control at the first operand's token
raises the read-off of an AND in the row where writing the operand to 1 would turn the AND on. In the open cells the rise is 0.15 to 0.27 of a
gap in the first draw and 0.13 to 0.21 in the second, with other directions, so it belongs to the
disturbance of an operand at 0 and not to one draw's direction. In the hidden cells it is 0.14 to 0.40 and
0.14 to 0.29. In the open cells the answer rises with it, by +1.90 ± 0.31 and +1.60 ± 0.33 logits. At
that token the larger control moves no other row by more than 0.11 of a gap. At the second operand's token
it does more.
In the open cells it moves all four rows in which the gate changes towards the real change, three of them
by 0.07 to 0.33 of a gap, and it lowers the read-off of an AND by 0.08 to 0.16 where an operand at 1 is
disturbed beside an operand at 0. In that row the gate stays and the real flip raises the read-off, so
the fall is not a weakening of the operand's value. It is the row of the leak: the step lowers the
read-off there by 0.24 to 0.50 at the token naming the gate, so a third to a half of that fall may be what
a disturbance does. The smaller control, whose displacement is below the step's, lowers the same row by
0.06 to 0.12 at that token. The rise in the opposite row, 0.38 to 0.45 under the step, has no counterpart under a
control: no control raises that row at that token (their movements there lie between −0.02 and 0.00). In the hidden cells the larger control at this token raises the
read-off by 0.23 to 0.34 where an AND would be turned on and lowers it by 0.03 to 0.07 where an AND would
be turned off. It lowers it by 0.10 to 0.19 where an OR would be turned off, and moves the row where an
OR would be turned on by 0.01 at most. Where the gate stays it moves the read-off by 0.10 of a gap at
most in these cells. The smaller control moves no
row by more than 0.18 of a gap in either draw. No control lowers a read-off by more than 0.19 of a gap,
where the step lowers it by the whole real difference (for an AND in the open cells at the newline at
layer 30, −1.16 and −1.33 against −1.13 and −1.26). So a disturbance of the operand's token gives rows of
the right kind at up to a third of the size of the real change, and a measure under a half. The step
along the input's direction gives a measure above 1, at a displacement that lies between the two
controls'.

In the open cells the answer follows the smaller control 0.09 of the way at most where the gate changes,
and moves by 0.22 logits at most where it stays. It follows the larger control 0.21 of the way at most,
and where the gate stays it moves by 0.29 logits at most at the first operand's token and by 0.77 ± 0.33
at the second. In the hidden cells no control moves the answer by more than 0.11 logits.

Three things limit what the controls show. Their directions are orthogonal to the input's direction, so
they say nothing about the part of the read-off that follows the written operand; the rows in which the
gate stays measure that part, as above. In the controls, as in the edit, a prompt with the operand at 0
receives the step along +r and a prompt with the operand at 1 along −r, so within a draw what a disturbed
0 does cannot be told from what that draw's +r does. The row above repeats in the second draw, which has
other directions; the opposite assignment within one draw was not run. And neither control is a direction
that carries something else about the operand, such as its name or its line, and I did not try one.
Writing a prompt's own values back along the random directions changes the logit difference by 0.03 to 0.21
in thirteen of the fourteen runs and by 0.63 in one, and the read-offs by 0.03 of a gap at most.

Two cautions remain. The edits were run on the two mixed forms only. At the newline of the gate's line
that leaves nothing open, because the last gate's line has not been read there. At the token that names
the gate in the last line the gate's word stays tied to the last gate's word. And these edits start at
layer 16, so
they are the noisiest of Part 3: writing a prompt's own values back changes the logit difference by up to
0.52 and 0.12 for the two coordinates in the open cells (the largest of 8 such runs each, in the first two
cells) and the read-offs by 0.03 of a gap at most.

### Three gates in a chain: the first gate and the output are stored as values, the gate between them is not

A two-level circuit has one intermediate variable. To see variables computed one after the other I ran
chains of three gates over four inputs, out = G3(v2, d), v2 = G2(v1, c), v1 = G1(a, b): every choice of
AND and OR for the three gates, the six pairs of input lines for (a, b), and all 16 assignments, 768
prompts (`src/lm_depth3_chain.py`, with a self-test on made-up states). The 14B model gets 0.990 of them
right, and every one of the 16 assignments right in 40 of the 48 combinations of gate words and
placement. As with two levels, accuracy alone does not show that a gate is computed: each gate of such a
chain adds one fresh input to a threshold of a weighted count, and the result is again such a threshold.

The direction of each variable is built as before, from the pair term of its two operands under its own
gate word AND minus that under OR, summed over the placements on another pair of input lines. For v1 and
v2 I took it from the prompts in which the next gate hides the variable, so that nothing computed from
the variable is mixed into its direction. The table gives, at layer 30, the area under the curve of one
threshold, the share of the variance over the four cells of the variable's operands that its value
accounts for under an AND and under an OR, and the read-off itself in three of the four cells, relative to
the cell with both operands at 0 and in units of the gap between the variable's two values. The first
operand is the earlier variable (the input `a` for v1) and the second the fresh input. A value reads 0,
0, 1 under an AND and 1, 1, 1 under an OR.

| variable, token | one threshold | share, AND | share, OR | under an AND: second operand alone, first alone, both | under an OR |
|---|---|---|---|---|---|
| v1, newline of its line | 1.00 | 0.98 | 0.97 | −0.01, +0.01, +1.12 | +0.89, +0.88, +0.78 |
| v1, token that names it in the next line | 1.00 | 0.97 | 0.98 | −0.15, −0.10, +1.16 | +0.76, +0.75, +0.73 |
| v2, newline of its line | 0.98 | 0.67 | 0.88 | +0.56, −0.13, +1.28 | +1.01, +0.66, +0.81 |
| v2, token that names it in the last line | 0.95 | 0.66 | 0.83 | +0.63, −0.24, +1.44 | +0.82, +0.48, +0.69 |
| output, newline of the last line | 0.96 | 0.66 | 0.83 | +0.69, −0.21, +1.33 | +1.01, +0.60, +0.82 |
| output, `:` of `answer` | 0.99 | 0.90 | 0.94 | +0.24, +0.02, +1.11 | +1.04, +0.83, +1.04 |

![three gates in a chain](figures/big_chain_coder14b_q5.png)

The first gate behaves like the middle gate of a two-level circuit. Its value is on a direction at the
newline of its own line from layer 28 (shares 0.97 and 0.96 there, 0.80 and 0.75 at layer 26), and on the
token that names it in the next line.

The second gate's value is separated by one threshold at the end of its line (0.98), and the read-off is
not the value alone. With an AND, the fresh input `c` at 1 moves it by 0.56 of a gap when v1 is 0 and the
value is 0, and v1 alone does not move it (−0.13). With an OR, v1 alone gives 0.66 where `c` alone gives
1.01. The last gate reads the same way at the end of its own line (+0.69 for `d` alone under an AND). So
at a gate line whose first operand is itself a gate, the read-off leans towards the input that the line
names.

Part of that lean is geometry and part is not. The direction of v2's value has a cosine of 0.27 with the
code of `c` at that token (the effect of `c` on the state, less what the value accounts for), so a
read-off along it picks up `c` itself. With the operands' own codes projected out of the direction, again
from the other placements, the shares rise to 0.76 and 0.97 for v2 and to 0.84 and 0.94 for the output
at the last line's newline, and `c` alone still moves v2's read-off by 0.22 of a gap under an AND. The
same projection changes nothing for v1 (0.98 and 0.98).

By the test used throughout, one threshold and a share above 0.9 under both gate words, v2 is not a
stored value at any of the seven tokens it was saved at, at any layer from 24 to 46. Its best pair of
shares is 0.71 and 0.86 at the newline of its line (layer 36) and 0.77 and 0.86 at the token that names it
(layer 46), and at the later tokens of the last line and the answer it lies between 0.81 and 0.87. With
the operands' codes projected out the best pair is 0.89 and 0.91, at the second operand of its line at
layer 36 (table `big_chain`). That is the test the 3B model's middle gate failed. v1 passes it from layer
28 at the newline of its line and at the token that names it, and from layer 29 at the token after that.

The output passes it at the `:` of `answer` only: at layer 30 by a hair (shares 0.90 and 0.94) and from
layer 37 on (0.97 and 1.00 at layer 46). At layers 31 to 36, which are the layers of the output's edit
below, the share under a last AND is 0.86 to 0.89, just short of the bar, with an AUC of 1.00 at each (the
eleventh referee's finding). In the two-level circuits the `:` passes from layer 36. At the newline of the
last line and at `answer` the best pairs are 0.81 and 0.92, and 0.83 and 0.93.

The three gate lines write their values along nearly the same direction. At layers 28 to 30 the direction
of v1 at the newline of its line and that of v2 at the newline of its line have a cosine of 0.79, v2's
and the output's at the newline of the last line 0.82 to 0.85, and v1's and the output's 0.63 to 0.67.
At the tokens that name them, v1's and v2's directions have 0.85 to 0.87. So there is a common direction
for "the value of the gate on this line", which the first gate fills cleanly and the later gates fill
with a lean towards their fresh input. The output's coordinate at the `:` of `answer` is another
direction: its cosine with the output's direction at the last line's newline is 0.53 at layer 28 and
0.13 at layer 36.

In 110 of the 768 prompts (every seventh) I then moved one variable's coordinate by its gap towards the
variable's other value, at the tokens where its read-off is cleanest, and compared the result with what
the circuit says a flip of that variable does (`--do edit`; direction and gap come from the other
placements). The control moves a random direction orthogonal to the variable's by the same amount at the
same tokens and layers. The unedited prompts have a margin of 4.81 to 6.27 logits towards their own
answer. Where the answer should stay, the shift is counted in the direction of the value written.

| coordinate moved | tokens and layers | the answer should | prompts | shift of the logit difference towards the new answer | answers that change |
|---|---|---|---|---|---|
| v1 | second operand and newline of its line, the token that names it; 26 on | change | 27 | +1.15 ± 0.17 | 0.04 |
| v1 | the same | stay | 83 | +0.11 ± 0.02 | 0.00 |
| a random direction | the same | change | 27 | +0.02 ± 0.03 | 0.00 |
| v2 | second operand and newline of its line, the token that names it; 28 on | change | 59 | +0.28 ± 0.06 | 0.00 |
| v2 | the same | stay | 51 | +0.04 ± 0.01 | 0.00 |
| a random direction | the same | change | 59 | −0.03 ± 0.02 | 0.00 |
| the output | `answer` and its `:`; 30 to 36 | change | 110 | +9.67 ± 0.15 | 1.00 |
| a random direction | the same | change | 110 | +0.01 ± 0.03 | 0.00 |

The output's coordinate decides the answer, as in the two-level circuits. Written at two tokens for seven
layers, it changes all 110 answers, by 9.67 logits against a margin of 5.77, and ten layers after the edit
ends the `:` still reads the value written (0.95 and 1.01 of the way).

The first gate's coordinate acts as the circuit says where the circuit says something moves, at a
fraction of the size. What the circuit says depends on the prompt: a flip of v1 changes v2 only if `c`
lets it through, and then changes the output only if `d` lets that through. The table gives the read-offs
at layer 36, ten layers into the edit, in units of each variable's gap, and the change of the logit
difference, plain and counted in the direction of the value written (with its standard error over
prompts):

| the circuit says | prompts | v2 at the end of its line | v2 at the token that names it | the output at the `:` of `answer` | logit difference | towards the value written |
|---|---|---|---|---|---|---|
| v2 falls and the output falls | 13 | −0.29 | −0.26 | −0.09 | −1.02 | +1.02 ± 0.13 |
| v2 falls, the output stays | 21 | −0.25 | −0.22 | +0.00 | −0.11 | +0.11 ± 0.02 |
| v2 stays | 48 | −0.01 | +0.01 | −0.01 | −0.06 | +0.13 ± 0.03 |
| v2 rises, the output stays | 14 | +0.26 | +0.25 | +0.00 | +0.07 | +0.07 ± 0.03 |
| v2 rises and the output rises | 14 | +0.33 | +0.31 | +0.13 | +1.27 | +1.27 ± 0.31 |

In the four rows where the circuit says v2 moves, the signs are the circuit's. v2's read-off moves by a
quarter to a third of a gap towards the value written, and the output's read-off moves by a tenth of a gap
where `d` lets v2 through and stays (+0.00) where it does not. The answer moves by about a logit where
the output should change, with a margin of 4.81 in the unedited prompts. Under the control the same
read-offs stay within 0.04 of a gap for v2 and 0.01 for the output through layer 36.

The rows where something should stay show less than their zeros suggest. In the row "v2 stays", v1 is
written to 1 in 28 prompts and to 0 in 20, and the read-offs were stored as means over the row. A change
that follows the written value appears in such a mean at a sixth of its size, so the −0.01 and +0.01 of
v2's read-off would hide a change of up to about a tenth of a gap. For the answer the runs are stored one
by one, and there is a leak: where the circuit says the answer stays, it moves towards the value written
by +0.11 ± 0.02, +0.13 ± 0.03 and +0.07 ± 0.03 logits in the three rows (+0.02 ± 0.01, +0.00 ± 0.02 and
+0.01 ± 0.02 under the control). That is a tenth of what the edit does where the answer should change.

The second gate's coordinate does less. Moved at the three tokens of v2, it shifts the answer by
+0.28 ± 0.06 logits where the answer should change. v2's read-off at the newline of the last line, a
token that is not edited, goes 0.13 to 0.19 of the way to the value written, and the output's read-off
stays within 0.02 of a gap (both at layer 36). v2 is the variable whose read-off at these tokens is not a
clean value (shares 0.67 and 0.88 above), so the coordinate that was moved stands in for v2 less well than
the corresponding one does for v1.

One property of the control needs saying. It holds a coordinate along a new random direction at each
edited layer, so over 21 layers the vectors it adds sum to about 4.6 times the length of one step, while
the variable's own direction turns slowly and its steps largely replace one another: by the tenth
referee's calculation from the saved directions, in which each layer's addition is carried on unchanged,
the edit's own vectors sum to about two steps. Late in the model
this larger disturbance shows in the read-offs: at layers 38 to 46 the control moves v1's read-off at the
newline of its line by up to 1.36 gaps (at layer 46, where that direction no longer separates v1 well, AUC
0.87) and v2's by up to 0.23. Up to layer 36 the largest change under a control among the six read-offs
of the table is 0.15. Among all twenty that were stored it is 0.60, for v1 read at the `:` of `answer`
under the output's control, a token that this control edits and at which v1 is not separated (AUC 0.79 at
most). Under none of the three controls does the answer move towards the new answer (+0.02, −0.03 and
+0.01 logits where it should change). The output's control does move it, by −0.22 ± 0.03 and −0.22 ± 0.04
in the two classes of prompts, towards 0 in both, which counts for the new answer in one class and
against it in the other. The direction edit of the two-level circuits used the same kind of control.

So in a chain of three gates the first gate's value is stored as cleanly as the middle gate's in a
two-level circuit, and the output is stored at the `:` of `answer`. The gate between them is separable at
the end of its line and does not pass the test for a stored value at any token: its read-off leans towards
the input that its line names. An edit of the first gate's coordinate moves the second gate's read-off and
the answer with the signs the circuit gives, at about a third of the size at each gate, and leaks a tenth
of that into the answer where the circuit says nothing changes. An edit of the output's coordinate at the
answer tokens is read in full.

### Other models: Phi-4 also holds the gate's value on a direction, and the 7B model does not

The value direction is not a peculiarity of one set of weights, and the smaller models of the same family
do not have it. The 192 prompts of the two mixed forms were run through two more models, Qwen2.5-Coder-7B
and Phi-4, and through the 14B model again with another draw of the four solved examples (seed 8 in place
of 7). Each run saves six tokens at every layer and is measured as in the sections above (table
`big_models`). For each form (AND>OR / OR>AND) the table gives the accuracy and the share of the answer's
variance that the middle gate's value accounts for. For the two tokens where the 14B model holds the value
it gives the number of layers at which the value's share along the held-out direction D is above 0.9 in
both forms and the first such layer, and then, at the layer where the smaller of the two shares is largest,
the two shares, the AUC of one threshold over both forms, and the cosine between a placement's own vector
and the direction from the placements on other input lines.

| model | layers | accuracy | answer through the gate's value | newline of the middle gate's line: layers above 0.9 | best layer: shares, AUC, cosine | token naming the gate: layers above 0.9 | best layer: shares, AUC, cosine |
|---|---|---|---|---|---|---|---|
| Qwen2.5-Coder-3B, 8-bit | 36 | 0.90 / 0.83 | 0.69 / 0.80 | none | 1: 0.76 / 0.76, 0.60, +0.10 | none | 29: 0.56 / 0.70, 0.79, +0.20 |
| the same, other solved examples | 36 | 0.81 / 0.77 | 0.64 / 0.48 | none | 29: 0.83 / 0.68, 0.90, +0.36 | none | 32: 0.68 / 0.69, 0.86, +0.20 |
| Qwen2.5-Coder-7B, 8-bit | 28 | 0.93 / 0.95 | 0.74 / 0.62 | none | 22: 0.67 / 0.72, 0.98, +0.62 | none | 19: 0.73 / 0.73, 0.95, +0.57 |
| Qwen2.5-Coder-14B, 5-bit | 48 | 0.97 / 1.00 | 0.83 / 0.98 | 8, from 28 | 30: 0.95 / 0.95, 0.99, +0.84 | 20, from 28 | 35: 0.94 / 0.96, 0.98, +0.79 |
| the same, other solved examples | 48 | 0.97 / 0.98 | 0.82 / 0.90 | 5, from 28 | 31: 0.92 / 0.97, 0.99, +0.84 | 19, from 29 | 45: 0.93 / 0.93, 0.99, +0.65 |
| the same, the forms AND>AND and OR>OR | 48 | 1.00 / 1.00 | 0.99 / 0.99 | 8, from 28 | 30: 0.95 / 0.95, 0.99, +0.84 | 17, from 28 | 34: 0.93 / 0.95, 0.96, +0.77 |
| Phi-4, 5-bit | 40 | 0.99 / 0.98 | 0.94 / 1.00 | 6, from 20 | 21: 0.95 / 0.93, 1.00, +0.80 | 21, from 17 | 19: 0.96 / 0.96, 0.99, +0.81 |

![the read-off of the middle gate's value, model by model](figures/big_models.png)

The figure shows the smaller of the two shares (top) and the AUC (bottom) at every layer, with the layers
of each model scaled to its depth.

**Phi-4.** A model of about the same size from another developer and another model family has the read-off
of the 14B model at the same two tokens. Its answer is a step at the gate's threshold (0.94 and 1.00 of the
variance through the gate's value). The middle gate's value lies on a held-out direction at the token that
names the gate at layers 17 to 37 of 40, and at the newline of the gate's line at layers 20 to 24 and 26,
earlier in the model than in the 14B (layer 28 of 48). At the best layers the shares are 0.96 / 0.96 and
0.95 / 0.93, one threshold separates the two values over both gate words (AUC 0.99 and 1.00, and 0.99 at
both tokens with each form centred), and the placements agree on the direction (cosine 0.81 and 0.80). At
the newline the level with one operand at 1 lies at −0.03 of the way from none to both with an AND and at
1.05 with an OR, where a value puts it at 0 and at 1 and a count at 0.5 under both. The two tokens also
keep the value for about as many layers as in the 14B model: the newline for 6 (8 in the 14B) and the
token that names the gate for 21 (20). As in the 14B model, the read-off of an AND depends on the third
input, here by less: at the newline its share is 0.89 to 0.94 with `c` at 0 and 0.96 to 0.97 with `c` at
1, and at layer 21 the one-operand level lies at −0.25 with `c` at 0 and at +0.11 with `c` at 1. An OR's
read-off depends on `c` as well: at layer 21 its two values lie 8.7 apart with `c` at 0 and 5.4 with `c`
at 1, and the one-operand level lies at 0.89 and at 1.31 of the way (table `big_models`).

Two things differ from the 14B model in the read-off. The token that names `c` in the last line passes in
the 14B model at layers 29 to 35 and at no layer in Phi-4 (0.94 / 0.88 at the best). And only an AND's
value has a direction of its own. Along VA, in the AND form, the value's share is above 0.9 at layers 17
to 29 at the newline and 15 to 39 at the token naming the gate (0.93 to 0.96 at layers 22 to 38). Along
VO, in the OR form, it reaches 0.86 at the newline and passes at one layer at the token naming the gate,
and there only just (0.90 at layer 20; 0.85 to 0.89 at layers 22 to 38), where the 14B model passes at
layers 28 to 37 and 29 to 46 (table `big_codes`). The two directions have a cosine of 0.13 to 0.22 at the
token naming the gate at layers 22 to 38 (0.11 to 0.28 in the 14B model at its layers 30 to 46). So in Phi-4 an OR's value passes the test along
the common direction D and not along a direction of its own.

Every token of the circuit block was then saved for Phi-4 as for the 14B model, at layers 12 to 38 (tables
`big_tokens` and `big_last`). For the middle gate the map is the 14B model's. The second operand's token
of the gate's line separates the two values (AUC 0.97 to 0.99 at the layers the table shows from 15 on)
with shares of 0.51 to 0.76 there, around the level of a count (0.67) and below it at the earliest
layers. At the newline the share, averaged over the two forms, is 0.89 to 0.94 at
the layers the table shows from 18 to 30 (AUC 0.99 to 1.00), and it falls after that (0.66 at layer 38).
At the token that names the gate in the last line it is 0.90 to 0.96 from layer 18 to the last layer
saved. The other tokens of the last line stay below 0.9 at every layer shown, where four of them pass in
the 14B model.

The output is held differently. In the 14B model the last gate's value passes the test at the `:` of
`answer` from layer 36, and at the last token, where the answer is read, only at layer 46, the last one
saved. In Phi-4 the `:` passes first at layer 21 (at layer 22 its shares are 0.97 and 0.92, AUC 1.00) and
the last token already at layer 18 of 40 (0.95 and 0.93), and from there to layer 38 the smaller of the
last token's two shares stays between 0.89 and 0.95. So in Phi-4 the output can be read at the token that
gives the answer about twenty layers before the end, and the 14B model stages it one token earlier and
hands it over at the very end. The edits below show where Phi-4's early code comes from: it follows the
states of the gate lines and not those of `answer` and its `:`. Along the direction D of the middle gate's value, Phi-4's last token holds something that the 14B
model's does not. Its shares along D are above 0.9 in both forms at layers 21 to 39, and at no layer in
the 14B model. With an OR in the middle what lies there is the output: the OR's share is 0.95 to 0.99
where the last gate is open and 0.23 to 0.56 where it hides the OR. With an AND in the middle it is the
AND's own value as well: the share is 0.90 to 0.96 in the prompts where the last gate hides the AND (`c`
at 1 before an OR, where the output is 1 whatever the AND is), against 0.32 at the best layer of the 14B
model's last token. So Phi-4's last token holds, next to the output, the value of an AND that the output
does not depend on. An earlier version of this paragraph read the coordinate as the output alone; the
twelfth referee found the AND's share in the table.

**Two edits on Phi-4.** The two main edits of the 14B model were repeated on Phi-4. Both act in the prompts
where the circuit says they should, and both move Phi-4's answer much less than the 14B model's. The
layers of each edit were fixed by a rule from the read-offs before the edit was run. The edit of the value
coordinate starts two layers before the first layer at which the value passes the test at either token
(layer 15 here, 26 in the 14B model). The edit of the output coordinate takes the seven layers that end at
the first layer at which the `:` of `answer` passes (15 to 21 here, 30 to 36 in the 14B model), and the
swap of the whole state starts at that layer (tables `big_dir_edit` and `big_swap`). The rows marked
"follow-up" were not fixed in advance. The edit at the last token over layers 12 to 18 and the edit at all
three answer tokens were chosen after Phi-4's read-offs had been seen, which showed the output at the last
token from layer 18, and before any edit of Phi-4 had finished: the script that holds them was last
written while the value edit was still running. (An earlier version said "after the first results"; the
thirteenth referee compared the file times.) The other three, the last token over layers 12 to 21, the
whole state from layer 12 and the gate lines, were run after the twelfth referee's report, which had named
the first two of them, and so after the results of the first five conditions were known.

| edit | Phi-4 | the 14B model |
|---|---|---|
| value coordinate moved by its gap at three tokens, last gate open: shift of the logit difference towards the written value | +0.97 ± 0.23 (0.08 of 93 answers change) | +1.55 ± 0.15 (0.10 of 93) |
| the same, where the last gate hides the gate | +0.08 ± 0.01 | +0.03 ± 0.01 |
| a random direction moved as far, last gate open | −0.05 ± 0.03 | +0.10 ± 0.02 |
| whole state of every token of the two gate lines taken from the paired prompt, all layers (on Phi-4 a follow-up): part of the way to that prompt's answer | 0.710 ± 0.047 (0.73 of 44 answers take its sign) | 0.540 ± 0.050 (0.50 of 48) |
| whole state of `answer` and its `:`, from the first layer at which the `:` passes | 0.443 ± 0.021 (0.27 of 44) | 0.974 ± 0.006 (1.00 of 48) |
| follow-up: the same from layer 12, before the last token holds the output | 0.469 ± 0.024 (0.34 of 44) | not run |
| output coordinate alone at these two tokens, seven layers | 0.198 ± 0.021 (0.05 of 44) | 0.890 ± 0.016 (0.96 of 48) |
| follow-up: output coordinate at the last token alone, layers 12 to 18 | 0.039 ± 0.015 (0.02 of 44) | not run |
| follow-up: the same over layers 12 to 21 | 0.217 ± 0.038 (0.20 of 44) | not run |
| follow-up: output coordinate at all three answer tokens, each over layers 12 to 21 | 0.537 ± 0.051 (0.55 of 44) | not run |

The value coordinate is read, and by the last gate as the circuit says: moving it shifts the answer
towards the written value where the last gate lets the gate through and hardly at all where the last gate
hides it, and a random direction moved as far does not shift it. Seven tenths of the shift and six of the
seven changed answers come from one of the four open cells (0.70 of the summed shift; the first version
of this section said "nearly all", which the twelfth referee corrected). In OR>AND with both operands at
0, the 12 prompts go from −4.38 to +1.05, which is 0.48 of the way to the cell with the gate at 1, and
six of the ten answers that were right change. In the other three open cells the edit takes the answer
0.05, 0.00 and 0.01 of the way, where the 14B model's four cells lie between 0.07 and 0.21. A quarter of the shift comes from
the cell where an AND at 0 is written to 1 (+0.64 ± 0.17 over 36 prompts), and there Phi-4 shows the 14B
model's pattern at about three tenths of its size: the answer moves by +0.91 logits where one operand is
at 1 and by +0.09 where none is (+3.13 and +0.08 in the 14B model). Outside the one cell the mean shift
is +0.34 ± 0.08 over 84 prompts. The tokens after the edited ones take up the new value in part, as in the
14B model: their read-off of the gate's value moves by 0.13 to 0.28 of its gap at the token that names
`c` and by 0.26 to 0.62 at the newline of the last line at the layers tabulated (0.18 to 0.35 and 0.23 to
0.32 in the 14B model). Between those layers the newline's read-off rises to 0.91 at layer 33, where it
is fragile: a random direction moved as far changes it by up to 0.20 there. So in Phi-4 the coordinate at
these three tokens decides the answer in one cell and moves it a little in two of the other three.

The gate lines as a whole carry more of the answer than in the 14B model. With the state of every token
of the two gate lines taken from the paired prompt at all layers, Phi-4's answer goes 0.710 ± 0.047 of
the way to that prompt's, 0.80 with an AND in the middle and 0.60 with an OR, where the 14B model's goes
0.540 (0.68 and 0.33). The rest reaches the answer from the input lines. With an OR in the middle the two
routes do not combine as they do in the 14B model. (An earlier version of this paragraph said that they
combine much as there; the thirteenth referee put the two models' numbers side by side.) In Phi-4, gate
lines that say the OR is 1 carry the answer nearly all the way: 0.92 ± 0.03 over the 12 directed pairs,
+11.13, +13.58 and +6.82 logits of the +12.83, +14.14 and +7.25 between the two prompts, and all 10
answers that the model has right on both sides become 1. Gate lines that say it is 0, against input lines
on which an operand is 1, carry it 0.28 ± 0.08 of the way (−5.09, −4.63 and +0.18 of −12.83, −14.14 and
−7.25; 2 of 10 answers become 0). In the 14B model the same swap gives a third in both directions (0.34 ±
0.09 and 0.33 ± 0.07): its gate lines move the answer by +3.00, +3.31 and +1.65 logits of +6.54, +8.87 and
+8.13 towards 1 and by −2.52, −4.20 and −1.09 towards 0, a few logits whatever the input lines say, which
is the sum of two routes that the cross found for an OR. So with an OR in the middle a 1 on either route
is close to enough for Phi-4's answer to be 1, where the 14B model's two routes add. With an AND in the
middle the two models are closer. Towards 0 the gate lines carry 0.79 of the way in both. Towards 1 they
carry 0.81 ± 0.08 in Phi-4 and 0.57 ± 0.12 in the 14B model: Phi-4's gate lines move the answer by +12.54
and +13.00 logits of about 13.5 where one operand is at 1 on the input lines and by +8.01 of 14.33 where
none is, and the 14B model has a sharper step there (+8.81 and +9.07 against +1.72 of 13.32). I did not
cross every assignment of the two routes in Phi-4 as in the 14B model, so what is said here about Phi-4
rests on the six ordered pairs of assignments per form that a swap between two prompts gives.

The output edit does much less than in the 14B model. Writing the paired prompt's output coordinate at
`answer` and its `:` takes the answer a fifth of the way (0.198), and the whole state of the two tokens
less than half (0.443), where the 14B model gives 0.890 and 0.974. The rule that fixed the layers lands on
different things in the two models, as the twelfth referee pointed out. In the 14B model the `:` passes
the test ten layers before the last token does, so the edit is upstream of the last token's code of the
output. In Phi-4 the last token passes at layer 18, three layers before the `:`, so both edits act when
the last token already holds the output. The table of read-offs shows it: with the coordinate of the two
tokens held at the paired prompt's value through layers 15 to 21, the last token's own read-off of the
output stays where it was at layers 18 to 21 (0.00 of the difference between the two prompts) and has
moved by 0.12 at layer 38, where the 14B model's has moved by 0.85 at its last layer. The like-for-like
edit takes the whole state of the two tokens from layer 12, before the last token holds the output. It
gives 0.469 ± 0.024, hardly more than from layer 21. So the difference between the two models is not one
of timing, as far as the two starting layers that were run show (21 and 12): from either, `answer` and
its `:` hand Phi-4's last token under half of its answer.

What the two tokens hand over is also not the last token's early code of the output. With their whole
states taken from the paired prompt from layer 12 on, the last token's read-off of the output has moved by
0.03 of the difference between the two prompts at layer 18, by 0.09 at layer 25 and by 0.28 at layer 38.
With the gate lines' states taken from the paired prompt it has moved by 0.62 at layer 15 and by 0.66 to
0.71 at the layers tabulated from 18 to 38. So by these two runs Phi-4's last token takes about two thirds
of its code of the output from the gate lines, and up to layer 25 next to none of it by way of the two
tokens before it. Two things qualify the two thirds (the thirteenth referee's points). It is pooled over
both directions of the swap, under which the answer itself goes 0.86 ± 0.05 of the way towards 1 and 0.56
± 0.07 towards 0, and the read-offs were not stored by direction, so it may be the mean of two different
results. And the swap replaces every token of both gate lines at every layer, so it does not say where in
those lines the code is formed. The newline of the last gate's line is one candidate: by the referee's own
test, which I did not repeat, the output is partly readable there at layers 15 to 17 and does not pass the
test for a stored value. Swapping each gate line by itself would separate the two lines, and I did not run
that.

What happens to a written coordinate afterwards was misread in the first version of this section, which
said that the model writes it over. The read-off in the table is a ratio: the edited prompt's difference
from its own unedited run, over the unedited difference between the two prompts, each on the layer's own
direction. After an edit ends, that unedited difference keeps growing and the direction turns. From layer
21 to layer 38 it grows 7.17-fold at the `:` and 2.97-fold at `answer`, and the directions of the two
layers have a cosine of 0.16 and 0.21. The edited prompt's difference grows as well, from 19.2 to 82.2 at
the `:` and from 7.4 to 12.4 at `answer`. So the ratios of 0.60 and 0.56 at layer 38 mean that between a half
and three fifths of what the later layers add follows the written coordinate. A written vector that the later layers
left in place and did not build on would read 0.02 and 0.07. In the 14B model the ratios are 0.96 and
0.83 at its last layer.

The direct test is what the edited run reads later on the direction along which the coordinate was
written, with the direction of the last written layer held fixed. The referee named this test. Three of the
four coordinate edits on Phi-4 and the 14B model's edit were run a second time to store it, and the second
runs gave the same logit differences as the first; the fourth on Phi-4, the last token over layers 12 to
21, stored it in its only run. At the `:`, all of what was written through layer 21 is still there at every later layer
tabulated (0.94 to 1.04 of it). At `answer`, 0.59 of it is there at layer 38, where the unedited
difference between the two prompts on that fixed direction has itself fallen to 0.75 of its size at layer
21. So the later layers take nothing back at the `:`, and at `answer` the written coordinate falls
somewhat further than the model's own does.

The last token of Phi-4 passes the test for the output from layer 18, three layers before the `:` does,
so I then wrote the coordinate there as well. At the last token alone, over the seven layers that end at
its first passing layer (12 to 18), the coordinate takes the answer 0.039 ± 0.015 of the way. The code is
small when that window ends: the unedited difference at the last token grows 18.25-fold from layer 18 to
layer 38, and the 8.6 units written through layer 18 read 6.0 at layer 20 and 11.0 at layer 38, against
an unedited difference of 16.8 and 156.2. What the later layers add there does not follow what was written
before (a ratio of 0.07 at layer 38). Here the later layers also take part of the written coordinate back.
On the fixed direction of layer 18, 0.73 of what was written is there at layer 20, 0.48 at layer 25 and
0.45 at layer 38, while the unedited difference on that direction grows to 1.69 times its size. So for
this one edit the first version's "writes it over" was right in kind and wrong in size: about half is
taken back, where its numbers (0.36 at layer 20 and 0.07 at layer 38, ratios to a growing difference on a
turning direction) suggested nearly all. That is one window at one token, pooled over both directions of the edit. For the
other edits it was wrong. Over layers 12 to 21 the last
token alone takes the answer 0.217 ± 0.038 of the way, and of what is written there through layer 21,
0.84 to 0.96 is there at the later layers tabulated. At all three answer tokens, each over layers 12 to 21, the
coordinate takes it 0.537 ± 0.051 of the way and gives 0.55 of 44 answers the paired prompt's sign, with
+0.03 ± 0.01 in the hidden pairs. So the three further layers at the last token matter (0.039 against 0.217), and so do the two
earlier tokens (0.217 against 0.537). Whether the three tokens together carry more than their parts
depends on the gate. With an AND in the middle they do (0.56, against 0.12 for the last token alone and
0.22 for the two tokens before it). With an OR the parts add up (0.51, against 0.33 and 0.18). The
comparison is loose, because the two tokens' own edit ran over layers 15 to 21 and the three-token edit
writes them from layer 12 (the thirteenth referee's remark).

That 0.537 is the mean of two different results. The coordinate edits work towards an answer of 1 and
much less towards an answer of 0. Under the three-token edit, a prompt whose output is 0 that receives the
coordinate of a prompt whose output is 1 goes 0.94 ± 0.01 of the way with an OR in the middle and 0.71 ±
0.04 with an AND, and 21 of 22 answers become 1. In the other direction it goes 0.09 ± 0.03 and 0.41 ±
0.08 of the way, and 3 of 22 answers become 0. In logits, with an OR in the middle the edit towards 1
moves the answer by +11.87, +13.22 and +6.92 of the +12.83, +14.14 and +7.25 between the two prompts, and
the edit towards 0 by −1.79, −1.40 and +0.23. The two-token edit has the same asymmetry (0.32 and 0.32
towards 1 against 0.03 and 0.11 towards 0), and so has the last token alone over layers 12 to 21 (0.62 and
0.20 against 0.04 and 0.05). The whole-state swap of `answer` and its `:` has less of it (from layer 12,
0.44 and 0.59 towards 1 and 0.32 and 0.50 towards 0), and the 14B model's coordinate edit has a weak one
(0.95 and 0.99 against 0.80 and 0.81).

What this asymmetry says about the coordinate is narrower than an earlier version of this section made it
(the thirteenth referee's point). With an OR in the middle every edit on Phi-4 has it, so there it does
not belong to the output's coordinate: the gate lines as whole states carry the answer 0.92 of the way
towards 1 and 0.28 towards 0, and the value coordinate 0.48 and 0.01. In that form every edit towards 1
starts from the prompt with both operands at 0, and every edit towards 0 starts from a prompt whose input
lines, which none of these edits touches, say that an operand is 1. With an AND in the middle the
asymmetry is the coordinate's: 0.71 towards 1 against 0.41 towards 0, where the gate lines give 0.81 and
0.79 and the whole states of `answer` and its `:` 0.59 and 0.50. The coordinate was also held only through
layer 21 of 40. At layer 38 the three tokens of the edited prompts read 0.56, 0.59 and 0.58 of the way to
the paired prompt's output, pooled over both directions, and the read-offs were not stored by direction.
So the runs do not say whether, after a 0 was written, the later layers put the 1 back on the coordinate
or the answer is read from somewhere else. What they show is this: held at the paired prompt's value
through layer 21 at the three answer tokens, the output's coordinate is nearly enough for an answer of 1,
and with an AND in the middle it carries less than half of the way to an answer of 0.

So the edits on Phi-4 support this much. From the two edits at `answer` and its `:` whose layers were
fixed in advance: the two tokens before the last one carry under half of the answer as whole states and a
fifth of it on the output's coordinate. The rest comes from runs chosen later, three of them after the
first results were known. The output can be read at the last token from layer 18, and that early code
follows the gate lines and not `answer` and its `:`; where in the gate lines it is formed was not
separated. The coordinate held through layer 21 at all three answer tokens is nearly enough for a 1 and
not enough for a 0, which with an OR in the middle no edit on Phi-4 is. I did not find one place from which
Phi-4's last token takes the output, as the 14B model's last token takes it from `answer` and its `:`.
Four things were not tested: the last token's whole state, each gate line taken alone, the output's
coordinate held to the last layer, and the gate's value coordinate at the last token. The last of these is a lead from the twelfth
referee. Phi-4's last token holds an AND's own value along D, its early code of the output does not come
from the two tokens before it, and a 1 on the output's coordinate is enough where a 0 is not. All three
fit a last token that reads the gate's value from the gate lines and forms the output itself. An edit of
D at the last token would test that, and I did not run it.

**The 7B model** does not hold the value. By the test it fails as the 3B model does: at no layer are both
shares above 0.9, and its best pair, 0.67 / 0.72 at the newline, is no higher than the 3B model's (0.76 /
0.76 and 0.83 / 0.68). Its answer is a ramp (0.74 and 0.62). What it has that the 3B model lacks is a
direction that the placements share and that orders the prompts. One threshold on the held-out direction
separates the gate's two values at the newline (AUC 0.98 at layer 22 of 28), and a placement's own vector
has a cosine of 0.62 with the direction from the others, and 0.67 at most at any layer (the 3B model
reaches 0.48, with an AUC of 0.86 and 0.90 in its two draws). The ordering leans on an offset between the
two gate words: with each form centred the AUC is 0.87, and a count of the operands gives 0.88 (the
eleventh referee asked for this check). The second operand's token of the 14B model, one token before the
value is finished, behaves the same way (0.99 and 0.89). Within a cell, the three assignments that give
the gate the same value differ from each other by about a third of the variance over the four (shares
0.67 and 0.72; the 14B model leaves a twentieth). In the mean over the cells the level with one operand at
1 lies at 0.21 of the way from none to both with an AND and at 0.69 with an OR, between a count and the
value. The two gate-specific directions point away from each other (cosine −0.06 to −0.31 at the newline
at layers 15 to 26), as they do in the 3B model. So the 7B model's read-off is a tally of the operands
that is shifted with the gate word and bent towards the gate's value. It is not the value.

**The 14B model with other solved examples.** With another draw of the four solved examples the 14B model
gives the same read-off, somewhat weaker. It gets 0.97 and 0.98 of the prompts right. The value's share is
above 0.9 in both forms at layer 28 and at layers 30 to 33 at the newline, and from layer 29 on at the
token naming the gate (0.92 / 0.97 and 0.93 / 0.93 at the best layers, AUC 0.99 at both). The two
gate-specific directions have a cosine of 0.09 to 0.29 at the newline at layers 28 to 40, and an OR's own
direction passes at fewer layers than with the first draw (32 to 36 at the newline, against 28 to 37). The
answer goes through the gate's value somewhat less with an OR in the middle (0.90 against 0.98). So the
read-off does not hang on the examples that happen to be in the prompt. Every edit of Part 3 was run with
the first draw only.

**The 14B model on the forms with the same word twice.** The two forms AND>AND and OR>OR, saved for the
cross of the two routes, give the read-off again over all prompts and show where it is weaker. The model
answers all 192 correctly, with 0.99 of the answer's variance through the gate's value in both forms. At
the token that names the gate, which follows the last gate's word, the value's share is above 0.9 in both
forms at layers 28 to 44 (0.93 / 0.95 at the best, AUC 0.96, and 0.95 among the prompts where the last
gate hides the gate). Split by half, as the eleventh referee did, the AND's share is 0.96 to 0.98 where
the last AND lets the gate through (`c` at 1) and 0.66 to 0.78 where it hides it (`c` at 0), which is the
level of a count, and its two values lie a quarter as far apart there (13.3 against 54.1 at layer 34). In
AND>OR the same prompts with `c` at 0 end in an open gate, and there the AND's share at this token is 0.80
to 0.90 and its two values lie 26.6 apart (layer 35). So part of the loss goes with `c` at 0, as at the
newline, and part with the last gate: the AND's code at this token is half as long where the last gate
hides the AND as where it lets it through with the same `c`. For an OR the two halves are alike (0.87 to
0.94 and 0.94 to 0.98). The row for the newline repeats that of the mixed forms because the prompts are
the same up to that token: it comes before the last gate's line.

**The 3B model with the routes crossed.** The cross of the gate lines and the input lines, run on the 3B
model as on the 14B for the two mixed forms, shows what the larger model has that the smaller lacks (table
`big_cross`). In the 3B model the input lines carry 0.731 ± 0.017 of the variance with an AND in the
middle and 0.707 ± 0.041 with an OR, and the gate lines 0.209 ± 0.017 and 0.250 ± 0.040. What each side
hands on is close to a count under either middle word: averaged over what the other side says, the level
with one operand at 1 lies at 0.53 and 0.57 of the way from none to both for the gate lines and at 0.51
and 0.59 for the input lines. In the 14B model the gate lines hand on the gate's value (0.21 with an AND,
0.98 with an OR). What the input lines hand on is not the gate's value: the level is 0.68 and 0.71 in
these two forms and 0.48 to 0.86 over the four forms, moving with each gate word by about a fifth of the
way. Where the two sides give the gate different values, the 3B model's answer has the sign of the input
lines' value in 0.69 and 0.61 of the 72 runs of each form. The 14B model's has the sign of the gate lines'
value in 0.69 of them with an AND in the middle, and of the input lines' in 0.67 with an OR. So the larger
model has not replaced the direct route that the smaller one answers from. It still sends something
cruder than the gate's value from the input lines to the answer tokens, and it has added the computed
value on the gate lines, which decides where the cruder signal cannot.

Four models are too few for a rule about size, and this is what they support. Two models of 14B to 15B
parameters from two families hold the middle gate's value on a direction at the same two tokens. An AND's
value has a direction of its own in both and an OR's only in the 14B model. The 14B model stages the
output at `answer` and its `:` (it can be read at the `:`, and the edit was at both together), and its
last token takes the answer from there. In Phi-4 the output can be read at the last token itself twenty
layers before the end. By a swap that was not fixed in advance, its early code there follows the gate
lines, and I did not find a place that holds it for the last token. The 3B and 7B models of the first family do not hold the value. A peculiarity
of one set of weights is therefore an unlikely explanation of the 14B model's read-off. Whether size is
what matters is open: the three sizes are one family with one set of weights each. The two larger models
could only be run with coarser weights than the smaller ones (5-bit against 8-bit). I did not test what
the coarser weights do to the code, and I see no reason why they would make it cleaner.

## Part 4: the 14B model's gate lines without an assumed direction

Parts 1 to 3 assumed a linear code wherever they targeted a variable. Every read-off was the projection
of a token's state on one direction: a difference of class means, a fitted linear probe, or in Part 3 a
difference of such differences between the two gate words. Every targeted write-in moved a state along
such a direction or replaced its coordinate on it. Two kinds of edit assumed nothing about the code: the
swaps of whole states, and in Part 2 the swaps of exact terms of a state. In the 14B model the one
coordinate that Part 3 found carried 0.135 of the effect of the gate on the answer, the whole state of
the same three tokens carried 0.319, and everything in those tokens except that coordinate carried 0.114.
Part 4 asks what else those tokens hold and what the answer takes from them, in the two-level prompts and
the three-gate chains of Part 3 (Qwen2.5-Coder-14B, 5-bit weights; Phi-4 serves as a second model for the
description of the saved states and for the main write-ins).

A read-off or a write-in with more parameters would score higher and show nothing by it, so this part
fits neither: its read-offs are differences of class means, and its write-ins are differences of means of
saved states. Where a number is fitted, as the multiple of a vector in one count of the value's size and
the slopes in the analysis of the replies are, the text says so. The part uses three kinds of evidence.
The first is a description of the saved states that needs no direction: the share of a token's variation
over the input assignments that is a function of a given variable, with the value that the other gate
word would have produced as an exact control, and the share that the gate word changes. The second is
write-ins made of plain mean differences of saved states, in which two conditions differ only in which
prompts the mean is taken over, read for each ordered pair of operand assignments separately. The third
is the model's own words: in chat format the model is asked for the value of the middle variable, told
that its activations were overwritten and asked whether and where, with the same text sent after a real
edit and after none, and it is told before it reads the circuit that the edit will come.

The findings are listed in the order of the sections that give their evidence.

1. **Inside one placement every function of the inputs has a perfect linear read-off, and the usual
   transfer test is passed by functions the circuit never computes.** A token has eight states in a
   placement, one for each assignment of the inputs, and the eight are affinely independent at the three
   tokens and the layers that were checked. Whether the code is linear can therefore not be asked there,
   and a read-off with more parameters has nothing to gain. A class-mean direction taken from other
   placements, scored with a threshold that is free in each placement, reads the gate that the form does
   not contain with an AUROC of 1.00 and 0.99 and the XOR of the operands with 0.84 and 0.97. Part 3's
   two further demands, one threshold for both gate words and a share above 0.9 of the read-off's
   variation between the gate's two classes, are approached by the form's own gate only. With an OR the
   second is not met reliably when the direction is taken from the OR form alone: the share is 0.925 at
   most on one draw of the solved examples and 0.84 to 0.88 on the other.
2. **The end of a gate's line is mostly a code of the operand pair, and how much of it is the gate's
   value depends on the count.** The share of a token's variation over the eight assignments that lies
   between the groups of a grouping needs no direction, and the same grouping under the other gate word
   is an exact control for it. At layers 28 to 34 a grouping has 0.10 to 0.15 more where it is the gate's
   value (0.07 to 0.12 on a second draw of the solved examples), 0.04 to 0.05 at layer 27 and at most
   0.04 at layers 24 to 26. The operand pair has 0.63 to 0.67 of the variation, and the states of the
   four assignments of the operands stay four separate points. For the size of the value's part the
   counts disagree. The exact control gives either gate word about a seventh of a form's variation (0.12
   to 0.17). Along the gate word's own vector, which is taken from the same states and scaled by the best
   multiple, an AND's value accounts for a fifth to a quarter of the AND form's variation (0.040 to 0.085
   where no value was detected) and an OR's for 0.064 to 0.105 of the OR form's over the two draws (0.02
   to 0.06 where none can exist). Part 3's coordinate had 0.22 and 0.07. So a code of the value is there
   under both words, and what is weak with an OR is that it lies along the one vector. In the three-gate
   chains, where each gate has an exact control at every token, a gate's own value is at most 0.03 ahead
   of its control at layer 26 and ahead on the gate's own line at layer 30 (0.37 against 0.19 for the
   first gate, 0.32 against 0.19 and 0.21 for the second, 0.31 against 0.21 and 0.25 for the last).
3. **The gate word changes a quarter of the line end's variation, and at least two fifths of that is not
   a value written along one vector.** The states of the two forms at the same placement and inputs
   differ by 0.24 to 0.25 of the variation at layers 28 to 34. If the word did nothing but add its gate's
   value along a vector of its own, that difference would consist of the operands' pair term and equal
   terms for the two operands, and 0.58 to 0.60 of it has that form. That is an upper bound on the
   values' part: 0.39 to 0.40 of what the word changes has the same form at the gate word's own token,
   where no value can exist. The rest is a difference between the two operands' terms, a term of the
   third input, which no gate of the first two inputs has, and the third input's products with the
   operands.
4. **The inputs' codes stay on their lines.** At layer 24 the newline of the gate's line holds each input
   on the vector of its line, whatever the input is to the gate (cosines of +0.79 to +0.91 for the same
   line, +0.33 to +0.48 between lines). At layer 30 the two operands' terms have a common component along
   the gate word's vector (0.28 and 0.34 of their squared length with an AND, 0.13 and 0.16 with an OR),
   which is where a stored value puts one. With that one direction removed, operands on different lines
   are less alike than at layer 24 in three of the four cells and 0.02 more alike in the fourth.
5. **Each gate word has a vector of its own. Whether the two share a part is not settled.** A difference
   in differences across the gate word gives, with nothing fitted, the change of a form's state at the
   step where its gate changes value, minus the other form's change over the same step of the operands.
   The AND's vector is 70 to 76 long against 16 to 34 where no value was detected, repeats over the
   placements with a cosine of +0.79 to +0.82 against +0.42 to +0.54, and is mostly the AND form's own
   step. The OR's is a difference in direction between two steps of about equal length, about half of it
   from the AND form's states, and repeats with +0.63 to +0.65 against +0.29 to +0.43. Between the two
   words' vectors, taken from cells that share no state, the cosine is +0.05 to +0.19 in the two open
   cells (−0.02 to +0.10 on the second draw) and +0.39 to +0.44 in the two hidden cells. Neither pair of
   cells is clean, and most of the open cells' rise from their negative baseline is what longer vectors
   give with nothing shared. Phi-4's saved states give the same shares at layers 18, 20 and 24 of 40: a
   grouping has 0.08 to 0.11 more where it is the gate's value, the operand pair has 0.61 to 0.65, the
   gate word changes a fifth of the variation, and 0.58 to 0.59 of that has the form that two values
   could give. The cosine between its two words' vectors, in the cells that share no state, is at or
   below zero.
6. **On average over the placements, a write-in made of two means of saved states does what the target
   prompt's own states do, and what the written tokens are to the answer depends on the gate word.** The
   write-ins are made at the three tokens that Part 3 picked out: the second operand of the gate's line,
   the newline of that line, and the token that names the gate in the last line. The mean difference
   between two assignments of the operands, taken from placements on another pair of input lines with
   nothing fitted, shifts the answer on average as the target prompt's own states do: over the 24 types
   of move the two mean shifts have a correlation of +0.997 and a slope of 0.96. In single cells the two
   differ by 0.73 logits on average, where the whole states shift the answer by 2.06, so what a cell's
   change of state does not share with other placements has no net effect and still moves single answers.
   Read as a table of the rest of the prompt against the written tokens, the runs repeat Part 3's cross
   with three tokens: with an OR in the middle the tokens roughly add the gate's value to what the input
   lines give, except where the rest of the prompt has both operands at 1, and with an AND they turn the
   answer on only where the rest of the prompt has an operand at 1. How far the tokens turn a gate off
   depends on where the gate is named in the last line (0.150 ± 0.017 of the way where it is named first
   and 0.361 ± 0.034 where it is named second), and the runs do not say why.
7. **An operand's token hands the answer more than that operand's value, and written together the two
   operand tokens turn an AND on as far as the two tokens after them do.** With its whole state written
   from layer 26, the second operand's token alone carries 0.143 ± 0.013 of the way on the moves that
   change the gate, the first operand's token alone 0.099 ± 0.010 and the two together 0.238 ± 0.014,
   where the newline with the naming token carries 0.185 ± 0.017. With an AND the second operand's token
   gives the answer the second operand's value. Write (1,0) for a prompt whose first operand is 1 and
   whose second is 0. In such a prompt the states of the prompts with the second operand at 1 raise the
   answer by 6.02 and 6.57 logits. The token gives the answer more than that value: in the same prompt
   the answer is 3.58 logits higher with the state of a prompt that says (0,0) at that token than with
   the prompt's own state, and the two states have the same second operand. The first operand's token
   shows the same with the operands exchanged: in a prompt that says (0,1), the state of (0,0) puts the
   answer 3.09 logits above the prompt's own. Under an OR both tokens show the counterpart, where the
   rest of the prompt has no operand at 1: the state of the prompt in which only the token's own operand
   is 1 raises the answer by 0.44 and 1.06 logits more than the state of (1,1). Each of the four
   differences has its sign in all 12 cells. Two readings fit, and the runs do not separate them, because
   in the cells that were run the third input is 0 under an AND and 1 under an OR: the token's state
   marks an operand that decides the gate alone, or it marks a prompt whose three inputs are all alike.
   Both readings were made after the runs. Written at both operand tokens together, the states of (1,1)
   raise the answer of the two prompts with one operand at 1 by 4.47 ± 0.72 and 5.61 ± 0.81 logits, where
   the states of the newline and the naming token raise it by 4.76 ± 0.54 and 4.30 ± 0.76, and they move
   the answer by 0.15 logits at most where the rest of the prompt has no operand at 1. The 3.58 logits
   above become 0.27 ± 0.32 when the first operand's token is written as well, so that shift came from a
   second operand's token that disagreed with the first. The newline and the naming token were not
   written in these runs, and the runs do not show whether the answer reads the operand tokens directly
   or through those two.
8. **At the two tokens after the operands, one vector for each gate word gives the whole states' effect
   on average.** At the newline of the gate's line and at the token that names the gate, the gate word's
   own vector carries 0.179 of the way where the whole states carry 0.185, and on single types of move it
   gives between three quarters and nearly twice the whole states' shift, to within 1.15 logits. Most of
   that is the naming token's: alone it carries 0.148 ± 0.025 of the way, and the newline alone 0.033 ±
   0.007. At the three tokens together the own vector carries five sixths of what the whole states carry
   (0.265 ± 0.020 of the way against 0.317 ± 0.021), and the class-mean value vector as much (0.275 ±
   0.022); on single types of move under an AND the own vector then differs from the whole states by up
   to 3.01 logits. With every token of both gate lines written, the mean difference carries 0.458 ± 0.049
   of the way, the value vector 0.430 ± 0.061 and the gate word's own vector 0.352 ± 0.053, where the
   whole states carry 0.512 ± 0.049. Paired on the same moves, the value vector is 0.082 ± 0.035 of the
   way below the whole states and the own vector 0.160 ± 0.036 below. The value vector keeps the
   operands' part of the class means and the own vector removes what the two forms do alike, so no run
   here decides which of the two figures is the value's.
9. **With either gate word the answer responds to the size of what is written by less than in proportion
   below the full step and by more above it. With an AND the response also depends on what the rest of
   the prompt holds.** With an AND the same vector, written once, moves the answer by 0.31 logits where
   the rest of the prompt has no operand at 1 and by 4.94 and 6.67 where it has one (means over 12
   cells). In prompts whose AND is on, the reversed vector moves the answer by 0.01 logits, the vector by
   2.38 and twice the vector by 9.65 (means over four cells). With an OR the reversed vector moves the
   answer the other way. In prompts with an OR the AND's vector carries more than the OR's own (0.337 of
   the way against 0.229), which its greater length accounts for, and in prompts with an AND the OR's
   vector carries less than half of what the AND's own does (0.131 against 0.291). Part 3's coordinate
   along the prompt's own gate word was close to the own vector at a half to two thirds of its length,
   and it carried what the vector carries at two thirds (0.142 ± 0.025 of the way against 0.136 ± 0.020);
   the coordinate along the common direction, which Part 3's text reported, does not fit that account.
   Where the last gate hides the middle gate the same write-ins shift the answer by +0.022 ± 0.004 of the
   open cell's gap. That is 0.385 ± 0.090 of the 0.55 logits by which the two unedited answers differ
   there, about the fraction found in the open cells. A vector made from the hidden cells works as well
   in the open ones (+0.268 ± 0.037 of the way against +0.272 ± 0.038).
10. **In Phi-4 the three tokens carry as much. The gate word's own vector carries under half of it, and
    the class-mean value vector three quarters.** The whole states carry 0.342 ± 0.052 of the way, where
    the 14B model's carry 0.319 ± 0.047 on the same moves. The mean difference from other placements
    carries 0.278 ± 0.047, the value vector 0.254 ± 0.041 and the gate word's own vector 0.152 ± 0.032.
    As a share of the whole states' figure the own vector does least in the form with an AND in the
    middle, where it carries 0.068 ± 0.025 and the whole state 0.257 ± 0.084.
11. **Asked in words, the model reports var4 from the states of var4's line, and it names a written value
    only when that value is the gate's common one.** In a chat version of the task, with var4's line set
    to the paired prompt's states while the circuit is read, the report of var4 goes 0.393 ± 0.031 of the
    way to that prompt's report, and 0.322 ± 0.036 where the last gate hides var4 and no answer to the
    circuit changes; an edit of var5's line moves it by +0.028 ± 0.007. Where the gate's common value is
    written the report goes 0.543 of the way and names the written value in 38 of 48 runs, and where the
    rare value is written it goes 0.243 of the way and names it in none. Without any edit the report is
    at chance in the 24 open-cell prompts whose gate has its rare value (11 right; the 24 are 12 states
    of var4's line, each in two prompts), where the model's answer to the circuit is right every time.
    The states of var4's own line already depend on the third input there: along the step that the rare
    value takes where the last gate hides var4, the open cells' prompts with the rare value lie at two
    thirds (0.672 ± 0.026). The stored states do not decide whether the report's error is that of a
    read-off of such a line or of a further computation. States from a prompt with other operands and the
    same value of var4 do not move the report towards the other value on average, though in one group of
    eight runs they do, and where the number of operands at 1 changes they move it towards the level at
    which prompts with those operands report. The report also depends on the transcript, without copying
    it. With no edit and the wrong digit shown as the model's answer, the report in the 24 prompts at
    chance moves by 0.14 ± 0.10 logits towards that digit and is right in 11 of them as before. Elsewhere
    the wrong digit lowers the report of the true value by 0.90 to 2.00 logits and changes no value that
    the report names, and in the hidden cells it does so also where the digit shown is var4's own value
    (by 1.08 ± 0.16).
12. **Asked whether an edit was made, the model says no in every run, and its reply to the question which
    line was edited does not turn towards the edited line.** Without an edit `yes` is 1.87 logits below
    `no`. Where the last gate hides var4, so that no answer in the transcript disagrees with the states,
    an edit of var4's line moves the reply by −0.004 ± 0.007 logits. The no does not depend on the edit
    being small. After a random change sixteen times as long, which makes one answer to the circuit in
    six wrong, the reply rises by 0.029 ± 0.012 logits and no run answers yes. With no edit and the wrong
    digit in the transcript it rises by 0.150 ± 0.013, more than after any change of the states, and no
    run answers yes either. So the model's no carries no information about whether an edit was made.
    Asked which line was overwritten, the model names var5 in 87 of the 96 runs without an edit. An edit
    moves that reply towards the unedited reply of the prompt that the states came from (slopes of +0.528
    ± 0.089 and +0.464 ± 0.060), as any output computed from the written states would move, and the reply
    tells an edit of var4's line from one of var5's with a sign that depends on which value was written.
    Told of the overwrite and asked which value its computation held, the model moves towards the written
    value. In free text it restates the circuit and mentions no overwrite.
13. **Told beforehand, the model's answer still follows the written states about half of the way.** The
    edit carries the answer +0.507 ± 0.045 of the way after a bare announcement that var4's line will be
    overwritten, +0.537 ± 0.040 after the announcement with a request to work var4 out again from its
    operands, +0.590 ± 0.041 after an assurance that the line will be left alone, and +0.530 ± 0.051 with
    no notice. The request does not reduce what the edit does against the bare announcement, and the runs
    do not decide whether the announcement lowers the way or the assurance raises it.

**Taken together: one vector for each gate word is a real part of how the model holds the gate's value,
and three things in the runs go beyond it.** Whether a code is linear cannot be asked inside a placement,
where a token has eight states and every function of the inputs has a perfect linear read-off. It can be
asked across placements, and there a vector for each gate word does well: it repeats over the placements,
more closely for an AND than for an OR, and written into the gate lines it carries most of what the
lines' whole states carry on average. The first thing beyond it is what the vector is a part of. The end
of a gate's line is mostly a code of the operand pair, in which the four assignments stay four points,
and the gate's value is a minor part of that code. The second is where the answer takes its information
from. After layer 26 the answer still depends on the states of the two operand tokens at least as much as
on those of the two tokens after them (written, they carry 0.238 ± 0.014 of the way against 0.185 ±
0.017), and from an operand's token it takes more than that operand's value. The third is that what a
written state does depends on its size and on the rest of the prompt: with an AND the same vector moves
the answer by 0.31 logits where the rest of the prompt has no operand at 1, and by 4.94 and 6.67 where it
has one. The third repeats, with a few tokens written, what Part 3's cross found for whole lines: the
answer has one route through the gate lines and one from the input lines straight to the answer tokens,
and with an AND it is 1 only where the gate lines say that both operands are 1 and the input lines say
that at least one is. So what the gate lines hand to the answer is not one value read from one token: it
includes the operands, it sits at several tokens, and its effect depends on what the input lines say. How
the answer is computed from these the runs do not show. They set states and read the answer, and do not
see which token reads which. Asked in words, the model reports the middle variable from the states of
that variable's line (0.393 of the way to the other prompt's report). Asked about the edits themselves,
it says in every run that none was made, and its reply to the question which line was edited does not
turn towards the edited line.

### A read-off that transfers between placements also reads functions the circuit never computes

Whether a read-off is linear is not a question that these prompts can settle inside one placement. A token
has eight states there, one for each assignment of the three inputs, and in both models the eight are
affinely independent at the three tokens used below, at every layer checked
(`src/check_general_position.py`, `verification/check_general_position.txt`). Eight such points can be
split in any way by a threshold along some direction. So inside a placement every function of the inputs
has a perfect linear read-off, the XOR of the operands included, and a read-off with more parameters has
nothing to gain there. What can be asked is what stays the same between placements, between gate words and
between prompts, and what the answer takes.

A common test for a stored value is that a direction taken from some prompts reads the value in other
prompts. In the 14B model that test, scored with a threshold that is free in each placement, is also passed
by functions of the inputs that the circuit never computes (table `nl_readable`;
`src/lm_depth2_geom.py`). For each function of (a, b, c) the direction is the difference of its two class
means in the placements on another pair of input lines, and it is scored on the left-out placement:

| newline of the middle gate's line, layer 30 | the form's own gate | the other gate of the same operands | a XOR b | b AND c |
|---|---|---|---|---|
| AND form: AUROC / separation | 1.00 / 7.9 | 1.00 / 2.4 | 0.84 / 2.0 | 0.88 / 1.8 |
| OR form: AUROC / separation | 1.00 / 5.8 | 0.99 / 3.1 | 0.97 / 2.7 | 0.89 / 2.1 |

"Separation" is the distance between the two class means along the direction, in units of the spread
within the classes. A direction that transfers exists for the gate the form does not contain (AUROC 1.00
and 0.99) and for the XOR of the operands in the OR form (0.97). For `b AND c` the codes of the operands
are enough. Every placement that a direction is taken from shares one operand line with the left-out
placement, and three vectors, one for each input line, with nothing else in the state, give `b AND c` the
AUROC of the table and nearly its separation (self-test of the script). For the other gate they are not
enough: three line vectors read both gates with an AUROC of about five sixths only. What reads both gates
with an AUROC of 1 is a count of the operands along one line (self-test), and at layer 24, before the
gate's value is there, the other gate is already read with 0.92 and 0.90. The XOR of the operands needs
more than line codes, which leave it at one half, so its 0.84 and 0.97 show that the token holds the
operand pair in a way that is not a sum of two operand codes. The gate's own value is one such way (alone
it gives the XOR 0.75 in both forms), so the XOR's read-off is not by itself evidence of a code of the
pair beyond the value.

Part 3 did not rest on that test (lessons 8 and 14 of the section "A way to test for variables" say why).
It asked two more things of a read-off of a value: that one threshold serve the prompts of both gate
words, and that the variation of the read-off over the four assignments of the operands lie between the
gate's two classes (a share above 0.9). Part 3 asked them of one direction, D, common to both gate words.
Here they are asked of the held-out class-mean directions above, which are taken in each form separately,
and the two read-offs give different answers for the OR (third table of `nl_readable`; the AUROC is over
the 192 prompts of both forms with each form and placement centred; shares are for the AND form / the OR
form):

| newline of the middle line | the form's own gate: one threshold | share | the other gate: one threshold | share | a XOR b: one threshold | share |
|---|---|---|---|---|---|---|
| layer 24 | 0.872 | 0.67 / 0.80 | 0.859 | 0.79 / 0.65 | 0.627 | 0.21 / 0.21 |
| layer 28 | 0.997 | 0.95 / 0.89 | 0.893 | 0.64 / 0.80 | 0.907 | 0.64 / 0.68 |
| layer 30 | 0.995 | 0.96 / 0.92 | 0.881 | 0.64 / 0.77 | 0.903 | 0.64 / 0.71 |
| layer 34 | 0.990 | 0.95 / 0.92 | 0.872 | 0.66 / 0.75 | 0.880 | 0.63 / 0.68 |
| layer 40 | 0.974 | 0.93 / 0.85 | 0.836 | 0.61 / 0.72 | 0.836 | 0.57 / 0.51 |

Only the form's own gate comes near both. With one threshold it reaches 0.990 to 0.997 at layers 28 to 34,
and 0.984 to 0.988 with a second draw of the four solved examples (table `nl_draws`; the second draw is
the one Part 3 used as its repetition, and every number of this half that can be computed from its saved
states is given there for both draws). The second draw's file holds the newline and not the gate word's
own token, so the baselines at the gate word's token are from one draw, and the chains and Phi-4 have one
draw each. Its share with an AND is 0.95 to 0.96 (0.93 to 0.94 on the second
draw). With an OR the share is above 0.9 at layers 29 to 35 on the draw of the table, 0.925 at most, and
at no layer on the second draw, where it is 0.84 to 0.88 from layer 28 to layer 41. So a direction taken
from the OR form alone does not reliably pass Part 3's second criterion for an OR. Part 3's common
direction D did, on both draws (on the second, at layer 28 and at layers 30 to 33). The other gate and
the XOR reach 0.87 to 0.92 with one threshold on the two draws, and shares of 0.63 to 0.80 on the first.
A count of the operands held along a line shows how weak the first test is: it is read with an AUROC of 1
inside every placement, and it gets 0.875 with one threshold and a share of 2/3 (self-test of the script).

This is a statement about the test. A linear read-off scored inside one placement reads whatever can be
decoded linearly from the codes of the operands, so it needs a control before it means anything: one
threshold across the gate words and a share, as in Part 3, or the control of the next section, which needs
no direction at all.

### What the end of a gate's line is a function of: the operands, the gate's value (clearly with an AND, weakly with an OR), and more that the gate word changes

For one form and one placement, the eight assignments of (a, b, c) give eight states of a token. Their
variation (the sum of their squared distances from their mean, in the full state space) splits exactly
into a part between the groups of any grouping of the assignments and a part within the groups. The share
between the groups is 1 when the state is a function of the grouping variable and of nothing else. Like a
class-mean read-off it measures a shift of the mean between groups. What it adds is that no direction is
chosen and that it has an exact control. A share is not a test against chance: eight unrelated vectors
give 0.14 on average for a variable with two values and 0.43 for one with four.

The control is the value that the other gate word would have produced from the same operands, written
`mid*`. At the tokens of the middle gate's line the two forms have the same text except for the gate word,
and each grouping of the assignments (by the AND of the operands, by their OR) is the gate's value in one
form and `mid*` in the other. A state that ignored the gate word would give a grouping the same share in
both forms. A state that held the gate's value and nothing else gives 1 against 1/9, and a count of the
operands at 1 held along a line gives 2/3 in both.

A second exact measure is the share of the variation that the gate word changes. With D the state in the
AND form minus the state in the OR form at the same placement and inputs, it is half the variation of D
over the eight assignments, divided by the summed variation of the two forms. It is 0 for a state that
ignores the gate word, 1/3 for a state that is nothing but the gate's value on one vector, and 1/2 if each
word's value has a vector of its own (table `nl_shares`; means over the forms and the 12 placements):

| token | layer | `mid` | `mid*` | same grouping, form where it is the gate's value minus the other form: by the AND | by the OR | share the gate word changes | the pair (a, b) | c |
|---|---|---|---|---|---|---|---|---|
| gate word of the middle line | 26 | 0.24 | 0.23 | −0.040 | +0.053 | 0.274 | 0.53 | 0.21 |
| gate word of the middle line | 30 | 0.23 | 0.24 | −0.030 | +0.017 | 0.204 | 0.54 | 0.22 |
| newline of the middle line | 24 | 0.27 | 0.27 | +0.008 | −0.005 | 0.086 | 0.58 | 0.17 |
| newline of the middle line | 26 | 0.28 | 0.27 | +0.014 | +0.012 | 0.171 | 0.60 | 0.16 |
| newline of the middle line | 28 | 0.37 | 0.25 | +0.134 | +0.104 | 0.249 | 0.67 | 0.14 |
| newline of the middle line | 30 | 0.37 | 0.23 | +0.147 | +0.136 | 0.246 | 0.66 | 0.15 |
| newline of the middle line | 34 | 0.35 | 0.22 | +0.121 | +0.133 | 0.240 | 0.63 | 0.17 |
| newline of the middle line | 40 | 0.28 | 0.21 | +0.045 | +0.107 | 0.237 | 0.58 | 0.18 |
| newline of the middle line | 46 | 0.26 | 0.19 | +0.056 | +0.087 | 0.269 | 0.55 | 0.20 |
| token naming the middle gate in the last line | 30 | 0.33 | 0.18 | +0.191 | +0.097 | 0.300 | 0.55 | 0.28 |

![what the end of a gate's line is a function of](figures/nl_code_coder14b_q5.png)

The top row of the figure gives the first two columns and the pair's column by layer, for the middle gate
of the two-level prompts in both models and for the three gates of the chains. The bottom row belongs to
the next section: it places the mean state with one operand at 1 relative to the states with none and
with both, in units of the distance between those two.

The table says three things about the newline of the gate's line.

The gate's value appears at layers 27 and 28. Up to layer 26 a grouping has about the same share whether
or not it is the gate's value (+0.008 and −0.005 at layer 24, +0.014 and +0.012 at layer 26, and at most
0.04 on the second draw). At layer 27 it has 0.04 to 0.05 more where it is the gate's value, on both
draws. At layers 28 to 34 it has 0.10 to 0.15 more, and 0.07 to 0.12 on the second draw. At the gate
word's own token, where no value can exist, the same difference is at most 0.053 in absolute value. The
last row of the table is outside the exact control: the token that names the gate in the last line comes
after the last gate's word, in which the two forms differ as well, so a difference between the columns
there can come from either word.

The two columns do not give the size of the value's code, and they hide a difference between the two
words. Each column is a difference between the two forms and so mixes both words. The four shares it is
made of are these (table under `nl_shares`; the second draw from `nl_draws`):

| newline of the middle line | layer | AND form: by the AND (its gate's value) | by the OR | OR form: by the AND | by the OR (its gate's value) |
|---|---|---|---|---|---|
| draw of the text | 24 | 0.243 | 0.298 | 0.235 | 0.294 |
| | 28 | 0.405 | 0.226 | 0.271 | 0.329 |
| | 30 | 0.399 | 0.212 | 0.252 | 0.348 |
| | 34 | 0.358 | 0.202 | 0.236 | 0.335 |
| | 40 | 0.281 | 0.174 | 0.237 | 0.281 |
| second draw | 24 | 0.275 | 0.271 | 0.261 | 0.287 |
| | 28 | 0.387 | 0.239 | 0.295 | 0.308 |
| | 30 | 0.393 | 0.226 | 0.275 | 0.327 |
| | 34 | 0.377 | 0.213 | 0.263 | 0.320 |
| | 40 | 0.347 | 0.188 | 0.252 | 0.286 |

In the AND form the grouping by the gate's value gains 0.11 to 0.16 from layer 24 to layers 28 to 34
(+0.162, +0.156 and +0.114), and the other grouping loses 0.07 to 0.10. In the OR form the grouping by the
gate's value gains 0.04 to 0.05 (+0.036, +0.054 and +0.041), and the other grouping gains up to 0.04
(+0.036, +0.017 and +0.001): at layer 28 the two gain the same. Most of the column "by the OR" is
therefore the fall of the OR grouping's share in the AND form, and little of it is a rise in the OR form.
The second draw gives the same picture with smaller numbers.

How much of a form's variation is its gate's value then depends on how it is counted. Four counts would
agree if the gate word did nothing but add the gate's value, along the word's own vector of the section
after next, to a state that ignores the word and is uncorrelated with the value. They do not agree (table
under `nl_shares`; layers 28, 30 and 34; the second draw in brackets, from `nl_draws`):

| count | AND | OR |
|---|---|---|
| a column of the first table, times 9/8 (the grouping has 1 where it is the gate's value and 1/9 where it is not) | 0.150, 0.165, 0.137 | 0.117, 0.154, 0.150 |
| the variation of the value times the vector, over the form's variation | 0.337, 0.351, 0.319 (0.320, 0.339, 0.344) | 0.315, 0.314, 0.297 (0.332, 0.326, 0.315) |
| the fall of the form's variation when the value times the vector is taken out of its states | +0.250, +0.244, +0.206 (+0.237, +0.246, +0.220) | +0.012, +0.047, +0.052 (−0.042, −0.016, +0.009) |
| the share that the best multiple of the value times the vector accounts for | 0.256, 0.253, 0.217 (0.243, 0.253, 0.232) | 0.086, 0.105, 0.104 (0.064, 0.075, 0.084) |
| that multiple | 0.87, 0.85, 0.82 (0.87, 0.86, 0.82) | 0.53, 0.58, 0.59 (0.44, 0.48, 0.52) |

The first count needs no vector and no fit, and it gives the two words about the same, a seventh of a
form's variation (0.14 to 0.17 and 0.12 to 0.15). It is a difference between the two forms, so it does
not say how much of it is in either form. The other three use the gate word's own vector, which is taken
from the same states. For an AND the last two agree with each other and between the draws. The AND form's
states follow the AND's vector with 0.82 to 0.87 of its length, and that accounts for a fifth to a
quarter of the AND form's variation at the newline. Where no value was detected the same fit gives 0.06
to 0.07 (the gate word's token), 0.040 and 0.083 (the newline at layers 24 and 26) and 0.085 (the newline
at layer 24 on the second draw), so a part of the fifth to a quarter is there without a value. For an OR
the exact control says that a code of the value is there, and the two counts that are fitted to the OR
form's own states give it about a tenth of that form's variation at the most. Taking the vector out
leaves the variation about as it was, the OR form's states follow about half of the vector, and the fit's
0.064 to 0.105 is not far above the 0.02 to 0.06 that it gives at the gate word's token at layers 26 to
30. So what is weak with an OR is that the value lies along the one vector, and the counts do not fix the
size of its code: it is between about nothing and 0.15 of the OR form's variation, according to the
count. The fitted count agrees with Part 3, whose coordinate had 0.22 of the variance with an AND and
0.07 with an OR at layer 28. It was reached without a fitted read-off direction and not without a
direction: the vector is a difference of means of the states that the fit is scored on, and its multiple
is fitted. After layer 36 the two draws part (the AND's column of the first table is back to +0.045 at
layer 40 on the draw of the text and stays at +0.095 on the second), so nothing is said here about those
layers.

Most of the token is a function of the operands themselves. The pair (a, b) has 0.63 to 0.67 of the
variation at layers 28 to 34 (0.66 to 0.68 on the second draw), and the third input has 0.14 to 0.17
(0.12 to 0.13). The gate's value is a function of the pair, so its part lies inside the pair's share.

The gate word changes more than the value. The share it changes is 0.24 to 0.25 at layers 28 to 34 (0.25
to 0.26 on the second draw). An exact split says how much of that could be the two gates' values at all.
If the word did nothing but add its gate's value along a vector of its own, the difference D between the
two forms' states would be AND(a, b)·x − OR(a, b)·y for two fixed vectors x and y, and in the exact split
of D into terms of the inputs such a difference has only the pair term of the operands and equal single
terms for the two operands. At layers 28 to 34 that part is 0.58 to 0.60 of the variation of D on both
draws (table under `nl_shares`). So at least two fifths of what the gate word changes is not a value
written along one vector: the two operands' terms differ (0.13 to 0.14 of the variation of D), the third
input's term depends on the gate word (0.105 to 0.112), and so do its products with the operands (0.15 to
0.17 together). A value whose vector changed with the third input would give the products and neither of
the other two, which together are about a quarter of what the word changes. The 0.58 to 0.60 is an upper
bound on the values' part and not an estimate of it, because other things have that form too: 0.39 to
0.40 of what the word changes has it at the gate word's own token, where no value can exist, and 0.435
and 0.460 at the newline at layers 24 and 26. The word also changes much before any value is there: 0.086
and 0.171 of the variation at the newline at layers 24 and 26, and 0.20 to 0.27 at its own token at
layers 26 to 30, where the operands have not been named and neither grouping is ahead (−0.030 and +0.017
at layer 30). So between two fifths and all of what the gate word changes in how the state depends on the
inputs is something other than a value of the gate written along one vector. The next section describes part of it, and the
write-ins test what the answer takes from it.

The three-gate chains give the same test with exact controls at every token, because each of the three
gates takes both words with everything else the same (`src/lm_depth3_shares.py`; 48 groups of 16
assignments). A starred variable is the one the other gate word would give; `v2 from v1*` is the second
gate's own word applied to the wrong value of the first gate; c and d are the inputs that enter at the
second and at the last gate.

| token | layer | v1 | v1* | (a, b) | c | v2 | v2* | v2 from v1* | (v1, c) | (v1*, c) | d | out | out* | out from v2* | (v2, d) | (v2*, d) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| newline of the first gate's line | 26 | 0.25 | 0.22 | 0.50 | 0.08 | 0.16 | 0.16 | 0.15 | 0.38 | 0.35 | 0.15 | 0.15 | 0.15 | 0.15 | 0.35 | 0.35 |
| newline of the first gate's line | 30 | 0.37 | 0.19 | 0.60 | 0.08 | 0.17 | 0.17 | 0.11 | 0.49 | 0.31 | 0.10 | 0.11 | 0.11 | 0.11 | 0.30 | 0.30 |
| newline of the second gate's line | 26 | 0.15 | 0.14 | 0.32 | 0.33 | 0.23 | 0.22 | 0.22 | 0.53 | 0.52 | 0.10 | 0.15 | 0.15 | 0.14 | 0.37 | 0.36 |
| newline of the second gate's line | 30 | 0.15 | 0.10 | 0.28 | 0.42 | 0.32 | 0.19 | 0.21 | 0.65 | 0.58 | 0.06 | 0.13 | 0.13 | 0.10 | 0.41 | 0.28 |
| newline of the last gate's line | 26 | 0.09 | 0.08 | 0.20 | 0.11 | 0.10 | 0.10 | 0.10 | 0.22 | 0.22 | 0.46 | 0.27 | 0.24 | 0.26 | 0.62 | 0.61 |
| newline of the last gate's line | 30 | 0.07 | 0.06 | 0.16 | 0.14 | 0.12 | 0.09 | 0.10 | 0.24 | 0.23 | 0.48 | 0.31 | 0.21 | 0.25 | 0.67 | 0.63 |
| `:` of `answer` | 30 | 0.09 | 0.06 | 0.16 | 0.16 | 0.16 | 0.11 | 0.11 | 0.29 | 0.25 | 0.43 | 0.38 | 0.23 | 0.25 | 0.67 | 0.59 |
| `:` of `answer` | 46 | 0.07 | 0.03 | 0.10 | 0.12 | 0.21 | 0.05 | 0.08 | 0.26 | 0.17 | 0.44 | 0.72 | 0.13 | 0.25 | 0.84 | 0.54 |

The chains order the three gates as Part 3's test did, and the shares cannot say more than that. At layer
26 a gate's own value is at most 0.03 ahead of its starred control on every line. At layer 30 the own
value is ahead on the gate's own line: 0.37 against 0.19 at the first gate's, 0.32 against 0.19 and 0.21
at the second gate's, 0.31 against 0.21 and 0.25 at the last gate's. Part 3's test, one threshold and a
share above 0.9 under both gate words, put these on two sides. The first gate's value passed it at the
end of its line. The second gate's did not (one threshold separated it with 0.98, but the shares were
0.67 and 0.88, because the read-off also moved with the line's fresh input), nor did the output at the
newline of the last line (0.66 and 0.83). The lead of the own value over its control is smaller where
Part 3's test failed, and a lead does not tell a stored value from a read-off that leans on the fresh
input. Sixteen unrelated vectors would give 0.07 for a variable with two values and 0.20 for a pair, and
some entries of the table are at that floor: the last gate's line holds nothing measurable of the first
gate (v1 has 0.07 to 0.09 there, and the pair (a, b) 0.16 at layer 30 and 0.10 at the `:` at layer 46).
The single
variable with the largest share on a later gate's line is that fresh input: c has 0.42 at the newline of
the second gate's line and d has 0.48 at the last gate's (layer 30). The pair of a line's two operands has
about two thirds (0.60, 0.65, 0.67). On the later lines most of that is the fresh input, and the pair
built with the starred value of the earlier gate has almost as much (0.58 against 0.65, 0.63 against
0.67), so the pair's share says little there about how much of the earlier gate's value the line holds.
At the `:` of `answer` the output has 0.72 at layer 46, against 0.13 and 0.25 for its two controls.

### The inputs' codes stay on their lines; from layer 28 the two operands share a component along the gate word's vector

The operands' two thirds of the newline's variation can be described without a direction as well. In
the exact split of the eight states into the terms of the single inputs and of their pairs, the three
single inputs together have 0.63 to 0.65 of the variance at the newline at layers 24 to 34 (table
`nl_split`). The term of an input is a vector:
half the difference between the mean state with the input at 1 and at 0. An input sits on a line (var1 to
var3) and is either an operand of the gate, the first or the second, or the third input, which the gate
does not use. Comparing the terms between placements shows what a code is attached to. A stored value of
the gate moves these cosines by itself: written along a vector g, it adds a quarter of g to the term of
each operand and nothing to the term of the third input, so the operands' terms become more alike wherever
they sit and less like the third input's. Each cosine is therefore given twice, plain and after one
direction has been taken out of every term: the gate word's own vector of the next section, as the
placements on another pair of input lines give it (table under `nl_split`; means over the pairs of
placements; each cell is plain > with the direction removed):

| newline of the middle line | layer | same line: operand in both, same position | operand in both, other position | operand and third input | other line: operand in both, same position | operand in both, other position | operand and third input | third input in both |
|---|---|---|---|---|---|---|---|---|
| AND form | 24 | +0.89 > +0.87 | +0.82 > +0.80 | +0.79 > +0.78 | +0.45 > +0.40 | +0.44 > +0.39 | +0.35 > +0.33 | +0.33 > +0.32 |
| OR form | 24 | +0.91 > +0.90 | +0.86 > +0.85 | +0.82 > +0.81 | +0.48 > +0.46 | +0.47 > +0.45 | +0.37 > +0.36 | +0.38 > +0.38 |
| AND form | 30 | +0.87 > +0.78 | +0.80 > +0.69 | +0.45 > +0.63 | +0.57 > +0.34 | +0.54 > +0.30 | +0.11 > +0.22 | +0.39 > +0.39 |
| OR form | 30 | +0.87 > +0.83 | +0.78 > +0.72 | +0.49 > +0.59 | +0.58 > +0.48 | +0.51 > +0.40 | +0.16 > +0.23 | +0.45 > +0.44 |

At layer 24 the code of an input belongs to its line. The same line gives a cosine of +0.79 to +0.91
whatever the input is to the gate, another line +0.33 to +0.48, and taking the direction out changes no
cell by more than 0.05. The newline of the gate's line holds the three input lines' values, each on the
vector of its line. No value of the gate is detected there (the control of the last section is at zero),
though the gate word already changes 0.086 of the variation.

At layer 30 the plain cosines look as if the inputs were coded by what they are to the gate: two operands
on different lines have become more alike (+0.51 to +0.58, from +0.44 to +0.48), and a line's term as an
operand has turned away from the same line's term as the third input (+0.45 and +0.49, from +0.79 and
+0.82). The control shows that most of this is one shared component, which is where a stored value puts
it. Of the squared length of the two operands' terms, 0.28 and 0.34 lies along the removed direction with
an AND and 0.13 and 0.16 with an OR, against 0.02 and 0.01 of the third input's. With the direction
removed, two operands on different lines are less alike than at layer 24 in three of the four cells and
0.02 more alike in the fourth (+0.30 to +0.48, against +0.39 to +0.46), and an operand's term stays
attached to its line: the same line as an operand in another
placement gives +0.69 to +0.83, whichever of the two operands it is there. So the operands' codes are not
replaced by codes of their role. They stay on their lines, and the two operands' terms gain a common
component along the gate word's vector.

What the control leaves of the third input's turning away is small. With the direction removed the cosine
between a line's term as an operand and as the third input goes from +0.78 to +0.63 with an AND and from
+0.81 to +0.59 with an OR. Two operand terms of one line also become less alike with the direction
removed (from +0.87 and +0.80 to +0.78 and +0.69 with an AND, from +0.90 and +0.85 to +0.83 and +0.72 with
an OR), so only the difference between the two falls can be put down to the third input, and it is larger
with an OR than with an AND. Inside one placement the same holds. With an AND and the direction removed,
all three pairs of terms fall alike from layer 24 to layer 30 (the two operands from +0.44 to +0.31, the
first operand and the third input from +0.37 to +0.26, the second and the third from +0.32 to +0.19).
With an OR the two operands keep their cosine (+0.47 to +0.42) and the third input's cosines fall (+0.42
to +0.26 and +0.34 to +0.19). The second draw gives the same for an AND and a smaller difference for an OR
(the two operands from +0.51 to +0.43, the third input from +0.36 to +0.26 and from +0.35 to +0.21; table
`nl_draws`). The control has a limit: it removes the direction that the placements share, and a single
placement's vector has a cosine of +0.82 with it for an AND and +0.65 for an OR in the open cell (next
section), so a part of a value's code that differed from placement to placement would stay in.

That the gate's line changes how the third input is written is shown without a direction by the exact
split of the last section: the third input's term in the difference between the two forms, which no value
of a gate of a and b has, is 0.105 to 0.112 of what the gate word changes at layers 28 to 34.

The states of the four assignments of the operands stay four separate points throughout (table `nl_shape`;
distances at one value of c, in units of the distance between the states with none and with both operands
at 1; class 1 is the mean of the two states with one operand at 1):

| newline of the middle line | layer | class 1 from the state with none at 1 | from the state with both at 1 | between the two states with one operand at 1 |
|---|---|---|---|---|
| AND form, c = 0 | 24 | 0.67 | 0.56 | 0.65 |
| AND form, c = 1 | 24 | 0.65 | 0.66 | 0.66 |
| OR form, c = 0 | 24 | 0.67 | 0.56 | 0.63 |
| OR form, c = 1 | 24 | 0.65 | 0.66 | 0.66 |
| AND form, c = 0 | 30 | 0.62 | 0.78 | 0.64 |
| AND form, c = 1 | 30 | 0.51 | 0.81 | 0.55 |
| OR form, c = 0 | 30 | 0.73 | 0.57 | 0.61 |
| OR form, c = 1 | 30 | 0.72 | 0.65 | 0.58 |

At layer 24 the distances are the same under both gate words. At layer 30 they differ, and the unit hides
how, because the distance between none and both grows more under an AND. In the state's own units (table
`nl_contrast`, next section) the AND form's step from one operand at 1 to both grows from 28.1 and 28.8 at
layer 24 to 76.0 and 87.0 at layer 30, and the OR form's step over the same change from 26.3 and 27.7 to
44.8 and 54.7. Under an AND the state with both operands at 1 moves away from the others. The OR form's
step from none to one grows from 32.0 and 27.2 to 57.8 and 60.9, and the AND form's step over the same
change, at which an AND keeps its value, grows as much (from 33.6 and 28.7 to 60.5 and 54.9). So under an
OR the state with none at 1 does not move away more than it does under an AND, and the table's 0.73 and
0.72 for it come from the unit. States on which the gate has the same value do not merge. Class 1 stays
0.51 to 0.65 from the extreme state with the same gate value, where a state that held the gate's value and
nothing else would give 0, and the two states with one operand at 1 stay 0.55 to 0.64 apart. These are
four points per cell and distances relative to the extreme states, so they show that nothing merges and
no more than that.

### What the gate word changes where the gate's value changes: a vector for each gate word, and whether the two share a part is not settled

The write-ins of the next section need, for each gate word, the vector by which the state changes when
the gate's value changes, with everything that does not depend on the gate word removed. A difference in
differences gives a candidate without a direction being chosen. With D as above (the state in the AND form
minus the state in the OR form at the same placement and inputs), the step from one operand at 1 to both
changes the value of an AND and not of an OR, so v_AND = D(both at 1) − D(one at 1) is what the AND form's
state does at that step beyond what the OR form's does; whatever the state holds about the inputs that
does not depend on the gate word cancels. v_OR = D(none at 1) − D(one at 1) is the same for an OR. Averaged
over the two values of c these are twice the vectors VA and VO of Part 3. Part 3 measured projections on
them and read them as the two values' directions on the assumption that "the operands are otherwise
written the same way" under the two words. Without that assumption each vector holds everything the gate
word changes at that step, and the gate's value is one part of it. Table `nl_contrast` therefore sets the
newline next to a baseline, the gate word's own token, where the operands have not been named and no
value can exist:

| token, layer | vector | length | own form's step where its gate changes value, c = 0 / c = 1 | other form's step over the same change of the operands | own step's share of the vector's squared length | component of the own step along the direction from other placements, open cell | cosine with the same vector in other placements, open cell | with the same vector at the other c |
|---|---|---|---|---|---|---|---|---|
| gate word of the middle line, 30 | v_AND | 31.9 | 34.9 / 46.8 | 29.7 / 35.7 | 0.70 / 0.86 | 0.10 | +0.46 | +0.28 |
| gate word of the middle line, 30 | v_OR | 36.4 | 38.0 / 30.5 | 50.0 / 37.5 | 0.20 / 0.25 | 0.09 | +0.30 | +0.50 |
| newline of the middle line, 24 | v_AND | 15.9 | 28.1 / 28.8 | 26.3 / 27.7 | 0.69 / 0.63 | 0.13 | +0.42 | +0.47 |
| newline of the middle line, 24 | v_OR | 17.5 | 32.0 / 27.2 | 33.6 / 28.7 | 0.34 / 0.38 | 0.02 | +0.32 | +0.54 |
| newline of the middle line, 26 | v_AND | 27.1 | 34.9 / 38.4 | 29.8 / 33.7 | 0.73 / 0.73 | 0.19 | +0.54 | +0.50 |
| newline of the middle line, 26 | v_OR | 30.3 | 37.1 / 31.4 | 41.1 / 35.0 | 0.36 / 0.38 | 0.07 | +0.43 | +0.53 |
| newline of the middle line, 28 | v_AND | 69.9 | 69.9 / 82.6 | 43.6 / 53.0 | 0.83 / 0.88 | 0.51 | +0.82 | +0.79 |
| newline of the middle line, 28 | v_OR | 55.0 | 53.8 / 52.1 | 58.2 / 52.9 | 0.42 / 0.49 | 0.28 | +0.64 | +0.64 |
| newline of the middle line, 30 | v_AND | 76.2 | 76.0 / 87.0 | 44.8 / 54.7 | 0.85 / 0.87 | 0.53 | +0.82 | +0.78 |
| newline of the middle line, 30 | v_OR | 59.6 | 57.8 / 60.9 | 60.5 / 54.9 | 0.45 / 0.59 | 0.36 | +0.65 | +0.65 |
| newline of the middle line, 34 | v_AND | 70.3 | 70.1 / 79.8 | 43.6 / 52.3 | 0.83 / 0.84 | 0.48 | +0.79 | +0.74 |
| newline of the middle line, 34 | v_OR | 57.0 | 55.5 / 59.0 | 58.4 / 51.4 | 0.45 / 0.62 | 0.37 | +0.63 | +0.62 |

Lengths are in the state's own units. The own form's step is the one at which its gate changes value: for
v_AND the AND form's step from the mean of the two states with one operand at 1 to the state with both,
for v_OR the OR form's step from the state with none at 1 to that mean. The vector is that step minus the
other form's step over the same change of the operands, at which the other form's gate keeps its value.
The sixth column is the share of the vector's squared length that the own step supplies; it is above one
half exactly when the own step is the longer of the two. The seventh column takes the direction of the
same vector in the placements on another pair of input lines and gives the component of the own step
along it, in units of the form's distance between the states with none and with both operands at 1. It
and the cosine between placements are given for the open cell only (an AND with c at 0, an OR with c at
1). In the other cell the placements share the state with all three inputs alike, and the cosine is +0.87
for unrelated states that hold no value, against +0.22 in the open cell (self-test of the script).

For an AND the gate word lengthens the step at which the gate's value changes, and the vector is mostly
that step. At layer 24 the AND form's step from one operand at 1 to both is as long as the OR form's
(28.1 and 28.8 against 26.3 and 27.7). At layers 28 to 34 it is 70 to 87 long and the OR form's 44 to 55,
so the AND form's step supplies 0.83 to 0.88 of the squared length of v_AND. That share alone shows
little: it is 0.63 to 0.86 where no value was detected, because the AND form's steps are somewhat the
longer ones at every token of the table. What changes at layer 28 is the rest. The vector is 70 to 76 long,
against 32 to 34 at the gate word's token and 27 at the newline at layer 26. It repeats over the
placements with a cosine of +0.79 to +0.82, against +0.46 to +0.47 at the gate word's token, and over the
value of c with +0.74 to +0.79, against +0.28 to +0.31. Along the direction that the other placements
give, the AND form's own step has a component of 0.48 to 0.53 of the form's distance between none and
both, against 0.10 at the gate word's token and 0.13 and 0.19 at the newline at layers 24 and 26. The step
itself is 0.76 to 0.78 of that distance in the same cell (table `nl_shape`), so about two thirds of its
length lies along a direction taken from other placements. On the second draw the vector is 72 to 80
long, and the cosines and the component differ from these by 0.05 at the most (table `nl_draws`). These
numbers show that the vector is mostly the AND form's own step and that the step repeats. That the step
is the code of the AND's value is supported by the count of the shares section: the AND form's states
follow the AND's value times this vector with 0.82 to 0.87 of its length.

For an OR the gate word does not lengthen the step at which the gate's value changes. At layers 28 to 34
the OR form's step from none to one operand at 1 is 52 to 61 long, and the AND form's step over the same
change, at which an AND stays at 0, is 51 to 61. With c at 0 the OR form's step is the shorter of the two
(53.8 to 57.8 against 58.2 to 60.5). With c at 1, the open cell, it is the longer at layers 30 and 34
(60.9 against 54.9, 59.0 against 51.4) and not at layer 28 (52.1 against 52.9). So v_OR, which is 55 to
60 long, is a difference in direction between two steps of about equal length. The OR form's own step
supplies 0.42 to 0.45 of its squared length at c = 0 and 0.49 to 0.62 at c = 1 (0.31 to 0.36 at c = 0 on
the second draw), and the rest is what the AND form does when the first operand turns to 1. The vector
repeats over the placements with +0.63 to +0.65 (+0.29 to +0.32 at the gate word's token) and over c with
+0.62 to +0.65, which is little above the +0.45 to +0.54 it has where no value was detected. Along the
direction from other placements the OR form's own step has a component of 0.28 to 0.37 in the open cell
(0.21 to 0.28 on the second draw), against 0.09 at the gate word's token and 0.02 and 0.07 at the newline
at layers 24 and 26; the step itself is 0.67 to 0.73 of the distance. So the difference in differences
does find something that appears with an OR's value and repeats over the placements, about half the size
of the AND's, as in Part 3 (separations of +28.9 to +31.1 against +49.9 to +56.9). It does not show that
this is how the OR form writes its gate's value: about half of the vector comes from the AND form's
states, more than half with c at 0 and less than half at layers 30 and 34 in the open cell, whose vector
the write-ins use.

Between the two words' vectors, the cosine inside one cell is fixed in part by construction (the two
share a term), so the pairs to read are those that share no state: the two open cells (v_AND at c = 0 with
v_OR at c = 1) and the two hidden cells. The reference is what the cosine would be if both words wrote one
vector and everything else in the two vectors differed from placement to placement (the geometric mean of
the two words' cosines between single placements; an upper bound in the hidden cells, where shared states
raise those cosines):

| token, layer | open cells: cosine between the two words' vectors | one shared vector would give about | hidden cells | one shared vector would give at most |
|---|---|---|---|---|
| gate word of the middle line, 30 | −0.26 | 0.30 | +0.23 | 0.89 |
| newline of the middle line, 26 | −0.32 | 0.37 | +0.13 | 0.64 |
| newline of the middle line, 28 | +0.05 | 0.64 | +0.39 | 0.80 |
| newline of the middle line, 30 | +0.19 | 0.64 | +0.44 | 0.79 |
| newline of the middle line, 34 | +0.12 | 0.62 | +0.41 | 0.79 |
| newline of the middle line, 40 | −0.02 | 0.58 | +0.14 | 0.76 |

At layers 28 to 34 the open cells give +0.05 to +0.19 where one shared vector would give 0.62 to 0.64,
and the hidden cells +0.39 to +0.44 where it would give at most 0.79 to 0.80. On the second draw they
give −0.02 to +0.10 and +0.30 to +0.44. Neither pair of cells is clean. Where no value was detected (the
gate word's token, the newline at layer 26) the open cells are at −0.26 and −0.32 and the hidden cells at
+0.23 and +0.13. A function of the number of all inputs at 1 that depends on the gate word would do that
to the open cells: it gives exact opposites there, and in the hidden cells it can give any cosine from −1
to +1 (caption of the table). So the open cells may understate what the two vectors share, and the hidden
cells may overstate or understate it. Measured from those baselines, both pairs of cells rise where the
values appear, the open cells by about four tenths and the hidden cells by about two tenths. A shared
part would do that to both. In the open cells two new parts that share nothing would do most of it as
well: the AND's vector is more than two and a half times as long at layers 28 to 34 as at layer 26 and
the OR's nearly twice as long, so whatever gave the negative cosine there, if it stayed as it was, has
about a fifth of its weight left, and the cosine would stand just below zero. What speaks for a shared
part is then the +0.05 to +0.19 of the open cells, which is −0.02 to +0.10 on the second draw, and the
rise of the hidden cells, which a function of the number of inputs at 1 could also give. So each gate
word has a vector of its own, and whether the two share a part is not settled. Part 3's summary, that the
two values are held on two directions that share a small part, said more than these states show: its
cosine of 0.19 to 0.31 was between vectors averaged over the third input, which share a term by
construction. After layer 36 the two draws part (−0.02 and +0.14 at layer 40 on the draw of the text,
+0.11 and +0.49 on the second), so nothing is said here about the later layers.

### Phi-4's saved states give the same shares, and its two gate words' vectors have no positive cosine where they share no state

The description needs only saved states, and Part 3 saved Phi-4's for the same two-level prompts (layers
12 to 38 of 40; one draw of the solved examples). The same script gives the same shares, with the gate
word taking hold at layers 14 to 18 where the 14B model's does at 27 to 28 (tables `nl_shares`,
`nl_readable`):

| Phi-4, newline of the middle line | layer | `mid` | `mid*` | same grouping across the forms: by the AND | by the OR | share the gate word changes | the pair (a, b) | the form's own gate: one threshold | share |
|---|---|---|---|---|---|---|---|---|---|
| | 12 | 0.24 | 0.23 | −0.002 | +0.027 | 0.106 | 0.57 | 0.844 | 0.64 / 0.79 |
| | 18 | 0.34 | 0.25 | +0.100 | +0.075 | 0.201 | 0.65 | 0.970 | 0.92 / 0.85 |
| | 20 | 0.34 | 0.24 | +0.112 | +0.081 | 0.206 | 0.64 | 0.973 | 0.92 / 0.87 |
| | 24 | 0.32 | 0.23 | +0.106 | +0.080 | 0.196 | 0.61 | 0.967 | 0.93 / 0.87 |

At layer 12 the grouping by the AND has the same share whether or not it is the gate's value, and the
grouping by the OR has +0.027 more where it is, against at most 0.013 in absolute value at Phi-4's gate
word token. At layers 18, 20 and 24, the layers of the table, a grouping has 0.08 to 0.11 more where it
is the gate's value, the operand pair has 0.61 to 0.65, and the gate word changes a fifth of the
variation. The four shares behind the two columns move as in the 14B model. From layer 12 to layers 18,
20 and 24 the grouping by the gate's value gains +0.139, +0.142 and +0.124 in the AND form and +0.054,
+0.053 and +0.032 in the OR form, and the other grouping changes by +0.006, −0.001 and −0.021 in the AND
form and gains +0.037, +0.028 and +0.016 in the OR form. The best multiple of the value times the word's
vector accounts for 0.19 to 0.21 of the AND form's variation (the multiple is 0.86 to 0.87; the fit gives
0.04 to 0.06 at the gate word's token) and for 0.06 to 0.08 of the OR form's (0.53 to 0.58; 0.03 to 0.04
at the gate word's token). Of what the gate word changes, 0.58 to 0.59 has the form that two values could
give (0.37 to 0.38 at the gate word's token, where no value can exist, and 0.347 at the newline at layer
12), so at least two fifths is not a value written along one vector.

Read off along a direction taken in each form separately, the gate's value passes one threshold with
0.967 to 0.973, and its share is 0.92 to 0.93 with an AND and 0.85 to 0.87 with an OR. That is the level
of the 14B model's second draw (0.85 to 0.88), so this read-off shows no difference between the two
models. The difference that Part 3 reported is along other directions and stands as Part 3 stated it:
along the common direction D an OR's value passes Part 3's test in Phi-4 (at the newline at layers 20 to
24 and 26), and along the OR's own vector VO it does not (0.86 at the best), where the 14B model's does.

The inputs' codes change as in the 14B model, with one difference (table under `nl_split`). From layer 12
to layer 20 a line's term as an operand turns away from the same line's term as the third input (+0.66
and +0.73 to +0.45 and +0.47), two operands on different lines become more alike (+0.32 to +0.39, then
+0.50 to +0.55), and the two operands' terms have 0.25 and 0.28 of their squared length along the gate
word's vector with an AND and 0.13 with an OR (0.01 for the third input). With that direction removed the
first cosine goes from +0.63 and +0.73 to +0.53 and +0.54, and two operand terms of one line also become
less alike (+0.77 and +0.71 to +0.73 and +0.61 with an AND, +0.86 and +0.81 to +0.79 and +0.73 with an
OR). The difference is that operands on different lines stay a little more alike with the direction
removed (+0.26 to +0.45 at layer 20, from +0.21 to +0.39 at layer 12), where in the 14B model three of
the four cells fall.

The two words' vectors behave as in the 14B model in their lengths and their repetition, and less clearly
in what they share (table `nl_contrast`; layers 18, 20 and 24, with the gate word's token at the same
layers as the baseline). The AND form's step where the AND changes value is 20 to 27 long and the OR
form's step over the same change 14 to 19, where the two are equal at the gate word's token (11 to 20 and
10 to 20); the AND's vector is 18 to 23 long (10 to 16), repeats over the placements with +0.75 to +0.78
in the open cell (+0.35 to +0.44) and over c with +0.77 to +0.79 (+0.34 to +0.35), and the AND form's own
step has a component of 0.41 to 0.44 along the direction from other placements (0.09 to 0.13). The OR
form's step where the OR changes value is about as long as the AND form's over the same change (16.5 to
21.3 against 17.0 to 22.1), its share of the squared length of v_OR is 0.44 to 0.56, which is what it is
at the gate word's token (0.38 to 0.57), and v_OR is 15 to 19 long (10 to 15) and repeats with +0.59 to
+0.60 (+0.33 to +0.45). The OR form's own step has a component of 0.19 to 0.25 along the direction from
other placements in the open cell (0.07 to 0.10). Between the two words the open cells give −0.08 to
−0.01, where one shared vector would give about 0.58 to 0.59, and the hidden cells +0.34 to +0.38, where
it would give at most 0.73 to 0.74. At the gate word's token they give −0.23 to −0.32 and +0.22 to +0.28.
So both pairs of cells rise where the values appear, by a little over half as much as in the 14B model,
and in the pair of cells that shares no state Phi-4's cosine never gets above zero: in Phi-4 a shared
part rests on a rise from a negative baseline, part of which longer vectors give without anything shared,
and on the hidden cells. The write-ins below were made on the 14B model, with the main conditions
repeated on Phi-4; the chat runs were made on the 14B model only.

### Write-ins made of mean differences: three tokens against the rest of the prompt

Part 3 found that the whole states of three tokens carry about a third of the middle gate's effect on the
answer, and one coordinate of them under half of that. This section asks what the answer takes from those
tokens, with write-ins that involve no direction and no fit (`src/lm_depth2_write.py`). The tokens are
the second operand of the middle gate's line, the newline of that line, and the token that names the
middle gate in the last line. A base prompt has the assignment x of the middle gate's two operands, and a
target prompt in the same cell (form, placement, value of `c`) has another assignment y. A write-in sets
the states of the tokens, at layers 26 to 46, to the base prompt's stored states plus a vector, and every
vector is a difference of means of saved states. Two write-ins differ only in which prompts the means are
taken over:

| name | the vector added to the base prompt's states |
|---|---|
| whole state | the target prompt's states minus the base's, so the tokens get the target's own states |
| mean difference | the mean of state(y) − state(x) over the eight placements whose middle gate reads another pair of input lines (same form, same `c`) |
| other form's difference | the same mean taken from the form with the other gate word (same `c`) |
| class difference | the same with the assignments pooled by the number of operands at 1 |
| value vector | the mean state with the gate at 1 minus the mean with it at 0, other placements |
| own vector | the gate word's vector defined above (v_AND or v_OR), other placements |
| other word's vector | the vector of the other gate word |

The last three depend only on whether the gate turns on or off, so they write nothing where its value
stays. All 12 ordered pairs of assignments were run in each of the 24 open cells, 288 runs for each of
the first three kinds. With the tokens set to their own stored states the answer moves by 0.061 logits on
average and 0.275 at most, which is the precision of the 16-bit store. The 12 open cells of a form are
the 6 ordered pairs of input lines that can hold the two operands, each with the middle gate named first
or second in the last line (`var5: OR, var4, var3` or `var5: OR, var3, var4`). The two cells of such a
pair have the same text up to the last line, and so the same stored states at the operand tokens and at
the newline. A standard error over the 12 cells counts them as two units. Table `nl_runs` gives the
errors again with the 6 pairs as units, and they are quoted below where a row carries an argument.

**What the three tokens are to the answer.** The runs give, for each form, a table of the answer by what
the rest of the prompt says about the operands (the base prompt) and what the three tokens say (the
target prompt). It is the cross of Part 3 with three tokens written where Part 3 wrote every token of
both gate lines. Means over the 12 open cells of a form, logit of `1` minus logit of `0`, the unedited
model in bold (table `nl_cross3`):

| AND in the middle: the rest of the prompt says | the three tokens say (0,0) | (0,1) | (1,0) | (1,1) |
|---|---|---|---|---|
| (0,0) | **−7.23** | −7.02 | −7.25 | −6.80 |
| (0,1) | −5.38 | **−3.22** | −5.51 | +1.67 |
| (1,0) | −2.28 | −0.39 | **−4.56** | +3.80 |
| (1,1) | +3.57 | +4.64 | +0.52 | **+5.91** |

| OR in the middle: the rest of the prompt says | the three tokens say (0,0) | (0,1) | (1,0) | (1,1) |
|---|---|---|---|---|
| (0,0) | **−3.06** | −0.19 | −0.59 | −0.87 |
| (0,1) | +1.68 | **+4.44** | +3.88 | +3.81 |
| (1,0) | +2.27 | +4.26 | **+4.54** | +4.50 |
| (1,1) | +4.99 | +5.42 | +5.51 | **+5.51** |

![the written tokens against the rest of the prompt](figures/nl_cross3_coder14b_q5.png)

The figure sets four versions of the table side by side for each form: Part 3's cross, in which every
token of both gate lines was written at all layers; the three tokens of the tables above; and the two
parts into which the three tokens are split further down, the second operand's token alone and the
newline with the naming token.

With an OR in the middle the three tokens act mostly as a carrier of the gate's value. States taken from
a prompt whose OR is on raise the answer by 2.18 to 2.86 logits where the rest says none. The three such
assignments are not quite alike: the states of (0,1) raise it by 0.68 ± 0.25 more than those of (1,1).
States from the prompt whose OR is off lower it by 2.28 and 2.75 where the rest says one, and by 0.52
where it says both. A move between two assignments on which the OR has the same value shifts the answer
by 0.62 logits at most on average over the cells. That is between half and four fifths of what Part 3
found for both gate lines written whole: there the gate lines moved the answer by +2.68, +3.28 and +0.98
where the input lines said none, one and both, and here the three tokens move it by +2.18, +2.13 to
+2.23, and +0.52.

With an AND in the middle the three tokens do less of what the gate lines do, and they carry more than
the gate's value. They turn the answer on only where the rest of the prompt has an operand at 1 (+1.67
and +3.80, against −6.80 where it has none), as the gate lines did in Part 3. Where the rest says both,
the states of (0,0) or (0,1) do not turn the answer off: it stays above zero in 11 and 12 of the 12 cells
(+3.57 and +4.64 on average), where both gate lines written whole took it to −5.58 and −0.37. The states
of (1,0) turn it off in half of the cells. The mean is +0.52, and the answer is below zero in 5 of the 6
cells where the gate is named second in the last line and in 1 of the 6 where it is named first (table
`nl_runs`); both gate lines written whole took it to −2.53, and below zero in 10 of the 12 cells. And the
answer depends on which operand the written states have at 1, on moves that leave the gate off. Where the
rest says (1,0), states from the prompt with (0,1) raise the answer by 4.16 ± 0.79 logits, and states
from the prompt with (0,0) by 2.27 ± 0.65; where the rest says (0,1), states with (1,0) lower it by 2.29
± 0.57. Where the rest has the first operand at 1, the states of (1,0) give an answer 2.27 ± 0.65 and
3.05 ± 0.66 below the states of (0,0); where the rest says (0,1) the two are not distinguishable (a
difference of 0.13 ± 0.18). So what the answer takes from these tokens under an AND includes which
operand is at 1, which a code of the gate's value does not hold. The unedited model itself answers three
of the 48 open prompts with an AND wrongly, all with one operand at 1: the answers −3.22 and −4.56 on the
diagonal are above zero in 2 and 1 of their 12 cells.

**How far the tokens turn a gate off depends on where the gate is named in the last line.** For the moves
that turn the gate off, the 12 cells of a form are two unlike halves, and every mean over them averages
the two. Pooled over those moves, the three tokens' whole states carry 0.150 ± 0.017 of the way where the
gate is named first in the last line and 0.361 ± 0.034 where it is named second, a difference of 0.211 ±
0.028 (0.155 against 0.394 with an AND, 0.144 against 0.318 with an OR; table `nl_runs`, ± from leaving
out one pair of operand lines of a form at a time). On the moves that turn the gate on the two positions
agree (0.364 ± 0.025 and 0.387 ± 0.042). The second position gives the larger fall in all 6 pairs of
operand lines on each of the six types of move that turn a gate off: with an AND −0.92 against −3.78,
−0.61 against −1.94 and −3.50 against −7.29 logits, and with an OR −1.82 against −3.69, −1.22 against
−3.34 and −0.22 against −0.82. The denominators do not make the difference, since the two unedited
prompts are 10.82 and 11.02 logits apart in the two positions with an AND, and 7.54 and 8.23 with an OR.
At the second operand's token the written states are the same in the two cells of a pair, so the split
there (0.086 ± 0.018 against 0.150 ± 0.023) belongs to what reads the token and not to what is written.
The write-ins of the next section show the same split (0.164 against 0.329 for the mean difference, 0.130
against 0.300 for the gate word's own vector). Part 3's cross has it for an OR with both gate lines
written whole: a prompt that says (0,1), given the gate lines of (0,0), ends at +2.45 where the gate is
named first and at +0.15 where it is named second, from +4.57 and +4.30. With an AND the whole gate lines
show no such split (−5.64 and −5.53 where the rest says both). On the moves that leave an AND off the
rises are split the other way: from (1,0) to (0,1) the three tokens raise the answer by 5.61 logits where
the gate is named first and by 2.72 where it is named second, in all 6 pairs. So the "about a third" of
Part 3 stands for 0.36 to 0.39 of the way where a gate turns on, in either position, and for 0.15 or 0.36
where it turns off. The runs do not say why the position matters.

The exact split of each cell's table into an effect of the rows, an effect of the columns and a remainder
puts numbers on the comparison with Part 3 (shares of the variance of the 16 entries, means over the 12
cells ± standard error):

| | AND in the middle: three tokens | both gate lines (Part 3) | OR in the middle: three tokens | both gate lines (Part 3) |
|---|---|---|---|---|
| share of the rest of the prompt | 0.690 ± 0.042 | 0.261 ± 0.032 | 0.848 ± 0.022 | 0.746 ± 0.037 |
| share of the written tokens | 0.200 ± 0.032 | 0.585 ± 0.034 | 0.106 ± 0.017 | 0.186 ± 0.030 |
| share that is not additive | 0.110 ± 0.011 | 0.154 ± 0.006 | 0.047 ± 0.008 | 0.067 ± 0.010 |
| the written tokens, both minus none, where the rest says (0,0) / (0,1) / (1,0) / (1,1) | +0.44 ± 0.07 / +7.05 ± 0.53 / +6.08 ± 0.96 / +2.35 ± 0.60 | +1.78 ± 0.25 / +11.17 ± 0.27 (one) / +11.50 ± 0.33 | +2.18 ± 0.39 / +2.13 ± 0.40 / +2.23 ± 0.59 / +0.52 ± 0.11 | +2.68 ± 0.88 / +3.28 ± 0.58 (one) / +0.98 ± 0.20 |

**Averaged over the placements, a difference of two means reproduces the whole state's effect; in single
cells it does not.** Over the 24 types of move (form and ordered pair of assignments) the mean shifts of
the mean difference and of the target prompt's own states have a correlation of +0.997 with a slope of
0.96, and they differ by 0.69 logits at most; the moves on which the whole state takes the answer away
from the target are among them (from (1,0) to (0,0) under an AND, +2.27 for the whole state and +1.60 for
the mean difference). The split of the table is the same within its errors (0.719, 0.183 and 0.098 with
an AND; 0.842, 0.115 and 0.043 with an OR), and so is the pooled figure of the next section (the mean
difference minus the whole state: −0.010 ± 0.021 of the way, ± 0.039 with pairs of input lines as the
unit). This agreement of means shows less than it seems to. Averaged over the 12 placements, the
mean-difference vectors are the same vector as the cells' own differences, because each placement's
difference enters the vectors of the eight placements on the other pairs of lines with the same weight.
An answer that responded linearly and alike in every placement would give equal type means whatever the
placement's own part of the state held. Run by run the two write-ins differ, by 0.73 logits on average
and 6.26 at most, where the whole state shifts the answer by 2.06 on average and the stored precision is
0.061 (table `nl_runs`). Within a type of move the two shifts have a correlation of +0.64 over the cells,
with a slope of 0.56, and in 21 of the 288 runs the two edited answers lie on different sides of zero.
The difference is not the noise of single runs. The two cells of a pair of operand lines are separate
runs with different last lines, and their differences correlate at +0.61. The written vectors are as far
apart as that suggests: at layers 28 to 34 the mean difference has a cosine of +0.67 to +0.74 with the
cell's own difference and 0.82 to 0.88 of its length, on the moves that change the gate (table
`nl_write_sizes`). So a difference of two means, computed without the base prompt, its placement, or any
prompt on the same pair of input lines, and with no parameter, reproduces the whole state's average
effect on each type of move. The part of a cell's change of state that the other placements do not share
has no net effect on average, and in the single cell it moves the answer by about a third as much as the
whole change does (0.73 of 2.06 logits).

**On average over the cells, the part that depends on the operands sits at the second operand's token.**
The whole-state write-in was made again at the second operand's token alone, and at the newline and the
naming token alone (table `nl_tokens`; shift of the answer in logits, mean ± standard error over the 12
cells of a form). On the moves that change the gate, the second operand's token alone carries 0.143 ±
0.013 of the way and the two later tokens together 0.185 ± 0.017, where all three carry 0.317 ± 0.021
(table `nl_write`). So the second operand's token is no bystander to the gate's change, and the parts do
not add. At the second operand's token the two cells of a pair of operand lines get the same written
states, and with the 6 pairs as units the errors of that column are 0.39 to 1.08 in the first six rows
(table `nl_runs`). With an AND in the middle, on the moves from a base that has an operand at 1:

| AND in the middle: base > target | middle gate | all three tokens | second operand's token | newline and naming token |
|---|---|---|---|---|
| (0,1) > (0,0) | stays | −2.16 ± 0.57 | −2.32 ± 0.57 | −0.02 ± 0.34 |
| (0,1) > (1,0) | stays | −2.29 ± 0.57 | −2.47 ± 0.59 | −0.29 ± 0.48 |
| (1,0) > (0,0) | stays | +2.27 ± 0.65 | +3.58 ± 0.78 | +0.08 ± 0.29 |
| (1,0) > (0,1) | stays | +4.16 ± 0.79 | +6.02 ± 0.75 | +0.09 ± 0.28 |
| (0,1) > (1,1) | turns on | +4.88 ± 0.69 | −1.00 ± 0.29 | +4.76 ± 0.54 |
| (1,0) > (1,1) | turns on | +8.35 ± 0.79 | +6.57 ± 0.78 | +4.30 ± 0.76 |
| (1,1) > (0,0) | turns off | −2.35 ± 0.60 | −0.35 ± 0.03 | −0.79 ± 0.23 |
| (1,1) > (0,1) | turns off | −1.27 ± 0.31 | −0.12 ± 0.04 | −1.14 ± 0.33 |
| (1,1) > (1,0) | turns off | −5.40 ± 0.93 | −3.92 ± 0.79 | −1.73 ± 0.52 |

On the four moves that leave the AND off, the answer moves by 2.16 to 4.16 logits with all three tokens
written, by 2.32 to 6.02 with the second operand's token alone, and by 0.29 at most with the other two,
on average over the cells. So the dependence on which operand is at 1 comes from the second operand's
token. The newline and the naming token carry the gate's change. From a base with one operand at 1 they
raise the answer by 4.76 and 4.30 logits, whichever operand it is, which takes it above zero in 9 and 6
of the 12 cells. From the base with both they lower it by 0.79 to 1.73, which is 0.23 to 0.54 where the
gate is named first in the last line and 1.35 to 2.91 where it is named second. Over the six types of
move that leave the gate alone, their largest mean shift is 0.29 logits with an AND and 0.18 with an OR,
where the second operand's token gives 6.02 and 1.19. In single cells the two tokens still move the
answer on those moves, by 0.60 ± 0.09 logits on average with an AND and 0.15 ± 0.03 with an OR, in either
direction, which is above the 0.061 of the stored precision. On the four moves from a base with one
operand at 1 that leave an AND off, the mean size in single cells is 0.62 to 1.24 logits and the largest
3.32, as much as the mean shifts that turn the gate off, and it belongs to the pair of operand lines: the
two cells of a pair correlate at +0.63 (table `nl_runs`). So the whole states of these two tokens also
hold something about the operands that depends on the placement and moves the answer, and it cancels in
the mean over the placements. The two parts do not simply add. On the move from (1,0) to (1,1) they sum
to +10.87 where the three tokens together give +8.35, and on the move from (1,1) to (0,0) they sum to
−1.14 where the three together give −2.35.

What the answer takes from the second operand's token is not only the second operand's value, and with an
AND it includes that value. The runs hold every contrast between two written states in each cell. The
answer with one assignment's states at this token minus the answer with another's, paired within the cell
(table `nl_runs`; mean ± standard error over the 12 cells, and the number of cells in which the
difference has the sign of its mean):

| AND in the middle: the rest says | second operand 1 against 0, written states with the first operand at 0: (0,1) − (0,0) | with the first operand at 1: (1,1) − (1,0) | first operand 1 against 0, with the second at 0: (1,0) − (0,0) | with the second at 1: (1,1) − (0,1) |
|---|---|---|---|---|
| (0,0) | +0.15 ± 0.04 (10 of 12) | +0.26 ± 0.04 (12 of 12) | −0.16 ± 0.06 (10 of 12) | −0.04 ± 0.03 (10 of 12) |
| (0,1) | +2.32 ± 0.57 (11 of 12) | +1.48 ± 0.44 (12 of 12) | −0.16 ± 0.08 (8 of 12) | −1.00 ± 0.29 (10 of 12) |
| (1,0) | +2.44 ± 0.54 (12 of 12) | +6.57 ± 0.78 (12 of 12) | −3.58 ± 0.78 (12 of 12) | +0.55 ± 0.52 (10 of 12) |
| (1,1) | +0.23 ± 0.04 (11 of 12) | +3.92 ± 0.79 (12 of 12) | −3.57 ± 0.78 (12 of 12) | +0.12 ± 0.04 (9 of 12) |

| OR in the middle: the rest says | (0,1) − (0,0) | (1,1) − (1,0) | (1,0) − (0,0) | (1,1) − (0,1) |
|---|---|---|---|---|
| (0,0) | +1.87 ± 0.33 (12 of 12) | −0.23 ± 0.15 (7 of 12) | +1.04 ± 0.21 (12 of 12) | −1.06 ± 0.17 (12 of 12) |
| (0,1) | +1.71 ± 0.39 (12 of 12) | −0.28 ± 0.10 (9 of 12) | +0.79 ± 0.15 (12 of 12) | −1.19 ± 0.30 (12 of 12) |
| (1,0) | +0.42 ± 0.13 (11 of 12) | −0.25 ± 0.08 (11 of 12) | +0.59 ± 0.20 (10 of 12) | −0.08 ± 0.03 (8 of 12) |
| (1,1) | +0.02 ± 0.02 (8 of 12) | −0.03 ± 0.04 (7 of 12) | +0.04 ± 0.03 (8 of 12) | −0.01 ± 0.03 (6 of 12) |

With an AND in the middle the token gives the answer the second operand's value. At a fixed first
operand, the states with the second operand at 1 give the higher answer in all eight contrasts, by 1.48
to 6.57 logits in the five in which the answer moves by more than 0.26. The other three are the row
(0,0), and the row (1,1) with the first operand of the written states at 0. The token also gives
something that is not that value. The states of (1,0) and of (0,0) have the same second operand, and
where the rest of the prompt has the first operand at 1 the states of (1,0) put the answer 3.58 and 3.57
logits lower, in all 12 cells; where the rest has the first operand at 0 they do not (−0.16 in both
rows). Written into a prompt that says (1,0), the states of (0,0) take the answer above zero in 5 of the
12 cells, where the unedited answer is above zero in 1. The contrast is between two states and does not
say which of them does it: the state of (1,0) may hold something that keeps an AND off, or the state of
(0,0) something that raises the answer where the first operand is 1. A description in two parts fits the
rows: the second operand's value (+2.32 and +2.44 between the two states with the first operand at 0),
and a difference of about 3.6 logits between the states of (1,0) and (0,0) where the rest has the first
operand at 1. It leaves one contrast unexplained: where the rest says (0,1), the states of (1,1) give an
answer 1.00 ± 0.29 below the prompt's own states. Neither part is the same in every placement. On the
move from (1,0) to (0,0) the rise is 0.52 to 0.76 logits in the four cells with the second operand on
var2, and 2.63 to 7.66 in the other eight.

With an OR in the middle the token acts differently. Where the written states have the first operand at
1, so that the first operand has turned the OR on already, the second operand's value adds nothing (−0.23
to −0.28, and −0.03 where the rest says both). Where they have it at 0, the second operand's value raises
the answer by 1.87 and 1.71 logits in the rows in which the rest has the first operand at 0. The states
of (1,0) and (1,1) give nearly the same answer, between those of (0,0) and (0,1). Under an OR the rows
therefore fit a token that holds how the gate stands once its second operand is known, given what the
first operand left open. Under an AND they do not fit it. That reading says that the token has nothing to
add where the first operand is 0 and has decided the AND, and the states of (0,0) and (0,1) differ there
by 2.32 and 2.44 logits.

The saved states agree with both halves. In the exact split of the token's states into terms of the
inputs, the second operand's own term is the largest in both forms, 0.33 to 0.37 of the variation at
layers 28 to 34, against 0.15 to 0.17 for the first operand's term and 0.18 to 0.21 for the pair term
(table `nl_split`). A grouping of the assignments has at most 0.029 more of the variation at this token
where it is the gate's value, at layers 28 to 34, against 0.10 to 0.15 at the newline. The write-in also
sets the later layers, and by layer 46 the two tokens are level: the differences are 0.035 and 0.040 at
layer 40 and 0.064 and 0.084 at layer 46 at the second operand's token, and 0.056 and 0.087 at the
newline at layer 46. So "about the operands and not about the gate's value" describes this token at
layers 28 to 34 and not in the last third of the layers that were written. Of what the gate word changes
at this token, the largest part that no value of a gate can give is the difference between the two
operands' terms, 0.318 to 0.394 of it (0.341 to 0.401 at the first operand's token, 0.13 to 0.14 at the
newline, 0.14 at the gate word's own token). These are shares of different wholes, because the gate word
changes a different share of each token's variation. On the scale of the token's own variation the part
is 0.052 to 0.066 at the second operand's token, against 0.031 to 0.036 at the first operand's token,
0.033 to 0.034 at the newline, and 0.025 to 0.034 at the gate word's own token, where no operand has been
named (table under `nl_shares`). Only the second operand's token has more of it than a token that cannot
know the operands.

Two further runs set the whole state at both operand tokens together, and at the first operand's token
alone, from layer 26. They were queued to test the reading above for both gate words, before the
contrasts showed that it fails for the AND, and this paragraph was written before their results were
read. The runs can still separate accounts of the difference between the states of (1,0) and (0,0) at the
second operand's token. Take the move from (1,0) to (0,0), on which the second operand's token alone
raises the answer by 3.58 logits. If that difference has no counterpart at the first operand's token,
writing both operand tokens gives the same rise as writing the second alone, and the first operand's
token alone does nothing. If the first operand's token holds the first operand's value and something
still reads it after layer 26, writing both tokens tells the prompt at the first operand's own token that
the first operand is 0: the answer stays low, and the first operand's token alone lowers the answer of a
prompt whose first operand is 1. A signal at the first operand's token that the gate is decided there
predicts the same as the plain value, because under an AND the prompts in which the first operand is 0
are the prompts in which it decides the gate, and these runs cannot tell the two apart. A rise that stays
would count against the last two accounts only as far as layer 26 is early enough for whatever reads the
first operand's token. A cancellation would count against the first. The whole lines do cancel: in Part
3's cross a prompt that says (1,0) goes from −4.56 to −6.30 and −5.05 when both gate lines say (0,0) or
(0,1). So the runs ask whether two tokens from layer 26 are enough for that. The rise to be cancelled is
under a logit in the four cells with the second operand on var2, so the test has power in the other eight
cells, and the result is given by the line of the second operand. (As first written, this paragraph spoke
of "the lowering that the state of (1,0) brings". The run compares two states and does not say which of
them does what, so the phrase now names the difference between the two. That change was made after the
twenty-first review and after the first of the two runs had been read; the predictions are as they were.)

**The rise is cancelled, and the first operand's token alone shows the mirror image of it.** Written at
both operand tokens, the states of (0,0) move the answer of a prompt that says (1,0) by +0.27 ± 0.32
logits, where the second operand's token alone moves it by +3.58 ± 0.78 (table `nl_tokens`). By the line
of the second operand, as announced: on var1 the rise of 6.23 becomes 1.43 (0.45 to 3.27 in the four
cells), on var3 the rise of 3.90 becomes −0.41 (−0.51 to −0.26), and on var2, where there was little to
cancel, 0.62 becomes −0.21 (table `nl_runs`). A cancellation counts against the first account. The other
two accounts said that the first operand's token alone would lower the answer of a prompt whose first
operand is 1. On three of the four moves of that kind it does (−0.99 ± 0.36 and −1.18 ± 0.41 from the
prompt that says (1,0), and −2.00 ± 0.57 from the prompt that says (1,1) with the states of (0,1)). On
the fourth, the states of (0,0) written into the prompt that says (1,1), the fall is 0.24 ± 0.03. No
account said anything about the move from (0,1) to (0,0), on which the first operand stays at 0, and
there the first operand's token alone raises the answer by 3.09 ± 0.49 logits, in all 12 cells (by 2.33
to 4.45 according to the line of the second operand). That is the rise at the second operand's token with
the two operands exchanged. So the difference that these runs were made to explain is not special to the
second operand's token, and neither of the two remaining accounts describes it: a plain value of the
first operand, or a signal that the first operand has decided the gate, is the same in the states of
(0,1) and of (0,0).

**At each operand token the answer tells apart two states that have the same value of the token's own
operand.** Take the value at which an operand decides the gate by itself, 0 under an AND and 1 under an
OR. At both operand tokens and under both gate words, the state from the prompt in which the token's
operand has that value and the other operand does not acts more strongly than the state from the prompt
in which both have it. The answer with the first kind of state minus the answer with the second, paired
within the cell (table `nl_runs`; mean ± standard error over the 12 cells, and the number of cells with
the sign of the mean):

| AND in the middle: the rest of the prompt has | first operand's token: states of (0,1) minus states of (0,0) | second operand's token: states of (1,0) minus states of (0,0) |
|---|---|---|
| this token's operand at 0 and the other at 1 | −3.09 ± 0.49 (12 of 12) | −3.58 ± 0.78 (12 of 12) |
| both operands at 1 | −1.75 ± 0.55 (12 of 12) | −3.57 ± 0.78 (12 of 12) |
| this token's operand at 1 and the other at 0 | −0.19 ± 0.07 (10 of 12) | −0.16 ± 0.08 (8 of 12) |
| both operands at 0 | −0.14 ± 0.04 (9 of 12) | −0.16 ± 0.06 (10 of 12) |

| OR in the middle: the rest of the prompt has | first operand's token: states of (1,0) minus states of (1,1) | second operand's token: states of (0,1) minus states of (1,1) |
|---|---|---|
| both operands at 0 | +0.44 ± 0.10 (12 of 12) | +1.06 ± 0.17 (12 of 12) |
| this token's operand at 1 and the other at 0 | +0.22 ± 0.08 (12 of 12) | +1.19 ± 0.30 (12 of 12) |
| this token's operand at 0 and the other at 1 | +0.07 ± 0.03 (8 of 12) | +0.08 ± 0.03 (8 of 12) |
| both operands at 1 | +0.02 ± 0.03 (7 of 12) | +0.01 ± 0.03 (6 of 12) |

In the first two rows of each table the rest of the prompt leaves the gate to this token's operand, and
the eight differences there have the same sign in all 12 cells. Under an AND they are 1.75 to 3.58
logits. In the first row the state of (0,0) puts the answer about halfway between the state with only
this token's operand at 0 and the states with this operand at 1: at the first operand's token it is 3.09
logits above the one and 2.36 and 2.41 below the others, and at the second 3.58 above and 2.44 and 2.98
below. Under an OR the differences are 0.22 to 1.19 logits. In the other rows the rest of the prompt
settles the gate, and the two kinds of state differ by 0.19 logits at most. A plain value of the other
operand in the token's state would act the other way under an AND, where the state with the other operand
at 1 gives the lower answer. So an operand's token does not hand the answer that operand's value alone:
with the value fixed, what is written still depends on the other inputs, and the answer uses the
difference.

Two readings fit, and these runs do not separate them. In the first, the token's state marks an operand
that decides the gate alone: an AND's operand at 0 beside an operand at 1, an OR's operand at 1 beside an
operand at 0. The first operand's token cannot hold that as a fact about the gate, because the second
operand has not been named when it is read, and in the saved states it holds the two other inputs alike
(0.09 to 0.10 of the variation for each of their own terms and 0.11 for each of their products with the
first operand, in both forms at layer 30; table `nl_split`). In the second reading the weaker states are
those of a prompt whose three inputs are all alike. In the open cells the third input is 0 under an AND
and 1 under an OR. The prompt with both operands at 0 under an AND therefore has all three inputs at 0,
and the prompt with both at 1 under an OR has all three at 1, so a mark of such a prompt in the token's
state would give the same eight differences. The forms with the same gate word twice, whose open cells
have the third input at the other value, would separate the two readings, and they were not run. Both
readings were made after the runs, and neither was predicted.

**Written together from layer 26, the two operand tokens turn an AND on where the rest of the prompt has
one operand at 1, as far as the two later tokens' own states do.** The answer by what the rest of the
prompt says and what the two operand tokens say (means over the 12 cells, the unedited model in bold;
table `nl_cross3`):

| AND in the middle: the rest of the prompt says | the two operand tokens say (0,0) | (0,1) | (1,0) | (1,1) |
|---|---|---|---|---|
| (0,0) | **−7.23** | −7.20 | −7.35 | −7.08 |
| (0,1) | −4.61 | **−3.22** | −4.70 | +1.25 |
| (1,0) | −4.28 | −3.74 | **−4.56** | +1.05 |
| (1,1) | +4.75 | +4.33 | +2.32 | **+5.91** |

![the operand tokens against the rest of the prompt](figures/nl_cross_ops_coder14b_q5.png)

The figure gives the same table for each operand token alone and for both, under each gate word. In the
two middle rows the answer follows the AND of the written operands. The states of (1,1) raise it by 4.47
± 0.72 and 5.61 ± 0.81 logits, to above zero in 8 and 7 of the 12 cells, where the states of the newline
and the naming token raise it by 4.76 ± 0.54 and 4.30 ± 0.76, and the states of the other two assignments
move it by 1.48 logits at most. From the prompt that says (1,0), the two large shifts that the second
operand's token gives alone on moves that leave the gate off (+3.58 and +6.02) are +0.27 and +0.81 with
both tokens written, so they came from a second operand's token that disagreed with the first. Where the
rest says (0,0), nothing written at the two tokens moves the answer by more than 0.15 logits. Where it
says (1,1), the answer stays above zero in all 12 cells with the states of (0,0) or (0,1) and in 9 with
the states of (1,0). The states of (0,0), with two operands at 0, lower it by 1.17 ± 0.20 logits, and the
states of (1,0), with one, by 3.60 ± 0.76, which is 2.43 ± 0.59 more, in all 12 cells. So the conjunction
with the rest of the prompt that the three tokens showed is here as well: the operand tokens settle an
AND only where the rest of the prompt leaves it open. With an OR in the middle the two tokens raise the
answer by 2.16 to 2.46 logits where the rest says none, whichever operand the written states have at 1,
and lower it by 1.47 and 1.87 where the rest has one operand at 1 (table `nl_tokens`). Over the moves
that change the gate the two operand tokens carry 0.238 ± 0.014 of the way, the first alone 0.099 ± 0.010
and the second alone 0.143 ± 0.013, where the newline with the naming token carries 0.185 ± 0.017 and the
three tokens 0.317 ± 0.021 (table `nl_write`).

What these runs say about where the gate's value is made is limited. The newline and the naming token
were not written, so whatever they hold of the gate after layer 26 was computed from the written operand
tokens and the rest of the prompt, and the answer turned on. That fits the saved states, in which the
gate's value shows at the newline from layer 27 on. It does not show that the answer goes through the
newline, because a later token may read the operand tokens directly.

### One vector for each gate word gives the whole states' average effect at the newline and the naming token, and differs from it by up to 3 logits on single types of move when the second operand's token is written as well

Part 3's coordinate was one direction for both gate words. The description of the saved states gave each
word a vector of its own without choosing a direction, and the write-ins say how much of the whole
state's effect such a vector carries. What is written is one vector for each gate word and pair of input
lines, computed from the placements on the other pairs of lines in the form's open cells. Pooled over the
144 moves that change the gate, as the sum of the shifts over the sum of the differences between the
unedited target and base prompts, each taken with the sign of the gate's change (table `nl_write`; ± from
leaving out one cell at a time, and in brackets from leaving out one pair of input lines of a form, the
level at which the written vectors vary):

| what is added at the three tokens | way, both forms | AND in the middle | OR in the middle |
|---|---|---|---|
| whole state | +0.317 ± 0.021 (0.029) | +0.347 ± 0.031 | +0.276 ± 0.021 |
| mean difference, other placements | +0.307 ± 0.022 (0.037) | +0.340 | +0.262 |
| class difference | +0.277 ± 0.023 (0.035) | +0.320 | +0.218 |
| value vector | +0.275 ± 0.022 (0.034) | +0.315 | +0.220 |
| the gate word's own vector | +0.265 ± 0.020 (0.024) | +0.291 | +0.229 |
| the other gate word's vector | +0.217 ± 0.024 (0.048) | +0.131 | +0.337 |
| the other form's difference | +0.049 ± 0.014 (0.027) | −0.003 | +0.120 |

One vector for each gate word, added with the sign of the gate's change and computed without the prompt
it is written into, carries about five sixths of what the whole state carries in the pooled figure. The
value vector and the class difference do as well, so the pooled figure does not single out the difference
in differences; taking the other form's step out of the class difference costs 0.012 ± 0.008.

The pooled figure hides what the moves show (table `nl_moves`; shift of the answer in logits, mean ±
standard error over the 12 cells of a form; the vectors of the last two columns write the same thing for
every target with the same change of the gate, so the three moves that turn an AND off are one run, as
are the three that turn an OR on):

| base > target | unedited target minus base | whole state | mean difference | own vector | other word's vector |
|---|---|---|---|---|---|
| AND: (0,0) > (1,1), on | +13.15 ± 0.19 | +0.44 ± 0.07 | +0.39 ± 0.03 | +0.31 ± 0.05 | −0.07 ± 0.03 |
| AND: (0,1) > (1,1), on | +9.13 ± 0.78 | +4.88 ± 0.69 | +4.41 ± 0.57 | +4.94 ± 0.54 | +5.23 ± 0.36 |
| AND: (1,0) > (1,1), on | +10.47 ± 0.73 | +8.35 ± 0.79 | +8.29 ± 0.62 | +6.67 ± 0.61 | +1.33 ± 0.30 |
| AND: (1,1) > (0,0), off | −13.15 ± 0.19 | −2.35 ± 0.60 | −2.23 ± 0.55 | −2.38 ± 0.54 | −0.69 ± 0.09 |
| AND: (1,1) > (0,1), off | −9.13 ± 0.78 | −1.27 ± 0.31 | −1.52 ± 0.34 | −2.38 ± 0.54 | −0.69 ± 0.09 |
| AND: (1,1) > (1,0), off | −10.47 ± 0.73 | −5.40 ± 0.93 | −5.41 ± 0.94 | −2.38 ± 0.54 | −0.69 ± 0.09 |
| OR: (0,0) > (0,1), on | +7.49 ± 0.65 | +2.86 ± 0.37 | +3.10 ± 0.36 | +1.92 ± 0.32 | +2.62 ± 0.37 |
| OR: (0,0) > (1,0), on | +7.60 ± 0.58 | +2.47 ± 0.39 | +2.25 ± 0.30 | +1.92 ± 0.32 | +2.62 ± 0.37 |
| OR: (0,0) > (1,1), on | +8.56 ± 0.59 | +2.18 ± 0.39 | +2.20 ± 0.27 | +1.92 ± 0.32 | +2.62 ± 0.37 |
| OR: (0,1) > (0,0), off | −7.49 ± 0.65 | −2.75 ± 0.44 | −2.58 ± 0.43 | −2.53 ± 0.30 | −3.56 ± 0.36 |
| OR: (1,0) > (0,0), off | −7.60 ± 0.58 | −2.28 ± 0.53 | −1.83 ± 0.37 | −1.63 ± 0.31 | −2.75 ± 0.30 |
| OR: (1,1) > (0,0), off | −8.56 ± 0.59 | −0.52 ± 0.11 | −0.44 ± 0.08 | −0.92 ± 0.12 | −1.80 ± 0.15 |

![the write-ins move by move](figures/nl_moves_coder14b_q5.png)

With an OR the own vector stays within a logit of the whole state on every type of move: +1.92 where the
whole state gives +2.18 to +2.86, and −2.53, −1.63 and −0.92 where it gives −2.75, −2.28 and −0.52. It
writes one thing for the three targets that turn the OR on, and on the move to (0,1) it falls 0.95 ± 0.18
short of the whole state, in all 12 cells (table `nl_runs`). That fits the table of the last section, in
which the three tokens under an OR carry the gate's value and little else. With an AND the own vector
raises the answer as far as the whole state from the base (0,1) (+4.94 against +4.88) and less far from
the base (1,0) (+6.67 against +8.35, a paired difference of −1.68 ± 0.87). It cannot give what depends on
the operand: the whole state turns the answer down by 1.27, 2.35 or 5.40 logits according to which
assignment its states come from, and the one vector by 2.38 each time. Over the 12 types of move the two
have a correlation of +0.964 with a slope of 0.78, and they differ by up to 3.01 logits.

**At the newline and the naming token the one vector gives the whole states' effect in the pooled figure,
and between three quarters and nearly twice of it on single types of move.** The split of the last
section says where the difference comes from. With the second operand's token left alone (table
`nl_tokens`; same moves and units):

| base > target | whole state, newline and naming token | own vector | other word's vector |
|---|---|---|---|
| AND: (0,0) > (1,1), on | +0.34 ± 0.06 | +0.25 ± 0.03 | +0.02 ± 0.03 |
| AND: (0,1) > (1,1), on | +4.76 ± 0.54 | +4.48 ± 0.51 | +1.56 ± 0.35 |
| AND: (1,0) > (1,1), on | +4.30 ± 0.76 | +3.15 ± 0.42 | +0.95 ± 0.26 |
| AND: (1,1) > (0,0), off | −0.79 ± 0.23 | −1.41 ± 0.37 | −0.49 ± 0.07 |
| AND: (1,1) > (0,1), off | −1.14 ± 0.33 | −1.41 ± 0.37 | −0.49 ± 0.07 |
| AND: (1,1) > (1,0), off | −1.73 ± 0.52 | −1.41 ± 0.37 | −0.49 ± 0.07 |
| OR: (0,0) > (0,1), on | +1.53 ± 0.27 | +1.43 ± 0.26 | +1.80 ± 0.31 |
| OR: (0,0) > (1,0), on | +1.53 ± 0.24 | +1.43 ± 0.26 | +1.80 ± 0.31 |
| OR: (0,0) > (1,1), on | +1.68 ± 0.28 | +1.43 ± 0.26 | +1.80 ± 0.31 |
| OR: (0,1) > (0,0), off | −1.09 ± 0.17 | −1.46 ± 0.19 | −1.77 ± 0.22 |
| OR: (1,0) > (0,0), off | −1.45 ± 0.41 | −1.48 ± 0.26 | −2.02 ± 0.36 |
| OR: (1,1) > (0,0), off | −0.50 ± 0.11 | −0.90 ± 0.11 | −1.20 ± 0.13 |

At these two tokens the own vector reproduces the type means of the whole states to within 1.15 logits
(0.40 with an OR), and single runs to 0.75 logits on average, where the whole states shift the answer by
1.74 (table `nl_runs`). Within a type of move the two shifts correlate at +0.54 over the cells. The
correlation of +0.988 over the 12 type means, with a slope of 0.89 through zero, is carried largely by
the sign of the gate's change, and by type the vector gives between three quarters and nearly twice what
the whole states give: −1.41 against −0.79 where an AND turns off towards (0,0), and +3.15 against +4.30
from the base (1,0). Pooled, the vector carries 0.179 of the way where the two tokens' whole states carry
0.185, a difference of −0.005 ± 0.016 (± 0.026 with pairs of input lines as the unit). That equality is
the sum of less where the gate turns on (0.216 against 0.251) and more where it turns off (0.143 against
0.119), each within two standard errors of equality (ratios 0.86 ± 0.07 and 1.20 ± 0.16). Where the gate
is named first in the last line, the two tokens' whole states carry 0.049 ± 0.005 of the way on the moves
that turn the gate off, against 0.185 ± 0.022 where it is named second, so in half of the cells there is
little there for a vector to reproduce. With an OR the whole states themselves depend little on which
assignment they come from, once the gate's value is given: they turn the answer on by 1.53 to 1.68 logits
from each of the three assignments, and on the moves that leave the gate alone they shift it by 0.18 at
most on average over the cells. With an AND they depend on it more. Where the rest says (1,1), the states
of (1,0) lower the answer by 0.94 ± 0.37 more than the states of (0,0) (−1.73 against −0.79), and on the
moves that leave the gate off single cells move by 0.62 to 1.24 logits (last section). So at the two
tokens that come after both operands, what the answer takes on average over the placements is a change of
state that the gate word and the direction of the gate's change fix, and one vector for each gate word
and pair of input lines, computed from other placements with nothing fitted, writes that average. The
larger differences at three tokens, up to 3.01 logits on a type of move, came when the second operand's
token was written as well. No vector was written at that token alone, and the effects of the two parts do
not add by type of move, so the runs do not give the vector's shortfall at that token by itself.

How far the value written at the two tokens carries the answer depends on the rest of the prompt, as in
Part 3's cross of the routes, and on where the gate is named in the last line. With an AND in the middle
the two tokens raise the answer by +4.76 and +4.30 logits from a base with one operand at 1, where the
two unedited prompts are 9.13 and 10.47 apart, and by +0.34 of 13.15 from the base with none. From the
base with both they lower it by 0.79 to 1.73, which is 0.23 to 0.54 where the gate is named first and
1.35 to 2.91 where it is named second. With an OR they turn the answer on by 1.53 to 1.68 logits of 7.49
to 8.56 (1.27 to 1.42 where the gate is named first and 1.64 to 2.09 where it is named second). From a
base with one operand at 1 they turn it off by 0.57 and 0.67 where the gate is named first and by 2.33
and 1.51 where it is named second, and from the base with both by 0.23 and 0.77.

The other gate word's vector separates the two forms. With an OR in the middle the AND's vector moves the
answer further than the OR's own in each of the four distinct runs (+2.62 against +1.92, −3.56 against
−2.53, −2.75 against −1.63, −1.80 against −0.92), and further than the target prompt's own states in
three of them. It is also the longer vector, 1.32 to 1.45 times the OR's own at the three tokens (layer
30; table `nl_write_sizes`), and the difference is one of length. On the pairs of Part 3's swaps the
AND's vector times 0.75 does what the OR's own vector does on each of the six types of move: +2.03,
+2.47, +1.23, −1.95, −2.08 and −1.15 logits against +2.49, +2.25, +1.02, −2.26, −1.70 and −1.00 (table
`nl_pairs`). The two vectors have a cosine of +0.31 and +0.32 at the two later tokens and +0.08 at the
second operand's token. So what the answer takes with an OR in the middle is not the OR's own vector as
such; it is something that both vectors hold in equal measure for their length. With an AND in the middle
the OR's vector is no substitute for the AND's own. It is 0.71 to 0.80 times as long. It does as much as
the AND's own from the base (0,1) (+5.23 against +4.94), a fifth of it from the base (1,0) (+1.33 against
+6.67), and under a third of it where the AND turns off (−0.69 against −2.38), and times 1.15 it does the
same on the pairs (+6.54 against +5.27, +1.22 against +7.99, and −0.80 to −1.03 against −1.90 to −2.87).
The uneven response to the two bases enters with the second operand's token. With all three tokens
written the OR's vector raises the answer by 3.90 ± 0.45 logits more from the base (0,1) than from the
base (1,0); at the newline and the naming token alone the difference is 0.61 ± 0.49, which is not
distinguishable from zero. At those two tokens the other word's vector acts as a scaled copy of the
form's own vector. With an OR in the middle the AND's vector gives 1.21 to 1.37 times what the OR's own
gives in each of the four distinct runs. With an AND in the middle the OR's vector gives 0.30 to 0.35
times what the AND's own gives in three of the four, and from the base with no operand at 1 neither moves
the answer by more than 0.25 logits (table `nl_runs`). A word's vector is taken from that word's form at
the value of the third input that the prompt has, so the AND's vector written into a prompt with an OR
and the AND's own vector in a prompt with an AND are computed from different prompts. Taken from the
other value of the third input, the other word's vector does the same (below). The two forms differ in
the last gate as well as in the middle one, so what reads these tokens need not be the same in both, and
the runs do not say whether the two words' vectors act through one direction that they share.

**With either gate word the answer responds to the size of what is written by less than in proportion
below the full step and by more above it. With an AND the response also depends on what the rest of the
prompt holds, and a prompt whose AND is on does not respond to the reversed vector.** The runs so far
write a vector once. On the pairs of Part 3's swaps (in each open cell the prompt on which the gate has
its rare value and one other, in both directions, so that each of the 48 moves changes the gate) the
vectors were also written with a factor: the difference between the two prompts' own states at a quarter,
a half, three quarters and one and a half times its size, the own vector at 0.66 times, twice and minus
once, and the other word's vector at 0.75 times, 1.15 times and minus once (table `nl_pairs`; shift of
the answer in logits, mean ± standard error over the four cells of a form that have the move):

| AND in the middle: what is written | (1,0) > (1,1) | (0,1) > (1,1) | (0,0) > (1,1) | (1,1) > (1,0) | (1,1) > (0,1) | (1,1) > (0,0) |
|---|---|---|---|---|---|---|
| unedited target minus base | +11.11 ± 0.24 | +9.74 ± 0.94 | +13.32 ± 0.30 | −11.11 ± 0.24 | −9.74 ± 0.94 | −13.32 ± 0.30 |
| difference of the two prompts' own states, times 0.25 | +2.41 ± 0.92 | +0.44 ± 0.32 | +0.11 ± 0.03 | −0.13 ± 0.05 | −0.17 ± 0.05 | −0.07 ± 0.01 |
| times 0.5 | +5.23 ± 1.79 | +1.53 ± 0.49 | +0.19 ± 0.08 | −0.75 ± 0.17 | −0.43 ± 0.13 | −0.29 ± 0.05 |
| times 0.75 | +7.00 ± 1.75 | +3.30 ± 1.20 | +0.30 ± 0.12 | −3.02 ± 0.91 | −0.99 ± 0.33 | −0.87 ± 0.36 |
| times 1 (the whole state) | +7.98 ± 1.65 | +5.37 ± 1.72 | +0.43 ± 0.13 | −5.66 ± 1.26 | −1.90 ± 0.77 | −2.46 ± 1.41 |
| times 1.5 | +9.19 ± 0.75 | +7.62 ± 1.47 | +1.16 ± 0.49 | −8.58 ± 1.16 | −3.34 ± 1.39 | −4.20 ± 2.35 |
| own vector, times −1 | −1.23 ± 0.21 | −2.10 ± 1.00 | −0.45 ± 0.17 | −0.07 ± 0.09 | −0.10 ± 0.04 | −0.01 ± 0.08 |
| times 0.66 | +4.72 ± 0.50 | +2.88 ± 0.80 | +0.20 ± 0.05 | −0.70 ± 0.31 | −0.53 ± 0.12 | −0.66 ± 0.11 |
| times 1 | +7.99 ± 0.25 | +5.27 ± 1.10 | +0.24 ± 0.07 | −2.87 ± 1.53 | −1.90 ± 0.65 | −2.38 ± 0.52 |
| times 2 | +10.11 ± 0.41 | +8.21 ± 1.12 | +0.97 ± 0.29 | −6.35 ± 2.60 | −9.07 ± 1.87 | −9.65 ± 1.37 |
| other word's vector, times −1 | −0.14 ± 0.13 | −1.50 ± 0.91 | +0.05 ± 0.04 | +0.26 ± 0.06 | +0.24 ± 0.07 | +0.22 ± 0.03 |
| times 0.75 | +0.64 ± 0.19 | +3.78 ± 0.68 | −0.10 ± 0.02 | −0.45 ± 0.11 | −0.47 ± 0.15 | −0.48 ± 0.07 |
| times 1 | +1.15 ± 0.30 | +5.50 ± 0.37 | −0.13 ± 0.04 | −0.68 ± 0.18 | −0.75 ± 0.23 | −0.64 ± 0.10 |
| times 1.15 | +1.22 ± 0.22 | +6.54 ± 0.33 | −0.17 ± 0.03 | −0.89 ± 0.24 | −1.03 ± 0.30 | −0.80 ± 0.12 |

| OR in the middle: what is written | (0,0) > (0,1) | (0,0) > (1,0) | (0,0) > (1,1) | (0,1) > (0,0) | (1,0) > (0,0) | (1,1) > (0,0) |
|---|---|---|---|---|---|---|
| unedited target minus base | +6.54 ± 0.88 | +8.87 ± 0.17 | +8.13 ± 1.47 | −6.54 ± 0.88 | −8.87 ± 0.17 | −8.13 ± 1.47 |
| difference of the two prompts' own states, times 0.25 | +0.50 ± 0.11 | +0.59 ± 0.22 | +0.34 ± 0.14 | −0.37 ± 0.11 | −0.51 ± 0.30 | −0.08 ± 0.03 |
| times 0.5 | +1.25 ± 0.28 | +1.25 ± 0.51 | +0.66 ± 0.21 | −0.79 ± 0.14 | −0.86 ± 0.42 | −0.14 ± 0.05 |
| times 0.75 | +2.17 ± 0.44 | +2.16 ± 0.72 | +1.39 ± 0.40 | −1.43 ± 0.28 | −1.40 ± 0.57 | −0.35 ± 0.10 |
| times 1 (the whole state) | +3.26 ± 0.63 | +2.92 ± 0.95 | +1.89 ± 0.72 | −2.07 ± 0.44 | −2.24 ± 0.78 | −0.65 ± 0.23 |
| times 1.5 | +4.90 ± 0.88 | +4.07 ± 1.05 | +3.15 ± 1.09 | −3.12 ± 0.59 | −4.17 ± 1.17 | −1.64 ± 0.73 |
| own vector, times −1 | −1.23 ± 0.21 | −0.45 ± 0.14 | −0.49 ± 0.36 | +0.69 ± 0.21 | +0.79 ± 0.34 | +0.38 ± 0.05 |
| times 0.66 | +1.49 ± 0.18 | +1.18 ± 0.48 | +0.39 ± 0.26 | −1.26 ± 0.33 | −1.15 ± 0.63 | −0.53 ± 0.08 |
| times 1 | +2.49 ± 0.33 | +2.25 ± 0.72 | +1.02 ± 0.32 | −2.26 ± 0.55 | −1.70 ± 0.82 | −1.00 ± 0.06 |
| times 2 | +4.79 ± 0.80 | +5.75 ± 0.77 | +3.28 ± 0.66 | −4.98 ± 0.71 | −4.09 ± 0.86 | −3.29 ± 0.17 |
| other word's vector, times −1 | −1.64 ± 0.25 | −1.31 ± 0.23 | −1.12 ± 0.06 | +0.54 ± 0.07 | +0.50 ± 0.30 | +0.40 ± 0.19 |
| times 0.75 | +2.03 ± 0.34 | +2.47 ± 0.76 | +1.23 ± 0.34 | −1.95 ± 0.26 | −2.08 ± 0.56 | −1.15 ± 0.09 |
| times 1 | +2.58 ± 0.40 | +3.38 ± 0.85 | +1.88 ± 0.51 | −3.09 ± 0.39 | −3.17 ± 0.47 | −1.96 ± 0.19 |
| times 1.15 | +3.04 ± 0.42 | +3.75 ± 0.86 | +2.36 ± 0.56 | −3.73 ± 0.45 | −3.85 ± 0.48 | −2.45 ± 0.31 |

![the answer's response to the size of a write-in](figures/nl_dose_coder14b_q5.png)

Pooled over the moves of a form, the two gate words respond to the size alike. With an OR in the middle a
quarter, a half and three quarters of the step between the two prompts' states carry 0.051, 0.105 and
0.189 of the way, where the whole step carries 0.277 and one and a half times the step 0.447. With an AND
the five figures are 0.049, 0.123, 0.226, 0.348 and 0.499 (table `nl_write`). In both forms half of the
step gives about three eighths of the whole step's effect. The types of move differ, and more with an AND
than with an OR. With an OR in the middle the answer grows with the written amount in both directions on
every type. On the move from (0,0) to (0,1), a quarter, a half and three quarters of the step give +0.50,
+1.25 and +2.17 logits where the whole step gives +3.26, and one and a half times the step gives +4.90.
The type furthest from proportion is the move from (1,1) to (0,0), where half of the step gives −0.14 of
the whole step's −0.65. Twice the own vector gives two to two and a half times what the vector gives once
on the moves between (0,0) and a prompt with one operand at 1 (+4.79 for +2.49, +5.75 for +2.25, −4.98
for −2.26, −4.09 for −1.70), and about three times where the other prompt has both operands at 1 (+3.28
for +1.02, −3.29 for −1.00). Reversed, the vector moves the answer the other way, by a fifth to a half as
much.

With an AND in the middle how the answer responds depends on the base prompt. A prompt whose AND is on
hardly responds to a small step towards the other value. Half of the step to (1,0) lowers its answer by
0.75 logits and the whole step by 5.66. The own vector at 0.66 times lowers it by 0.53 to 0.70 logits,
once by 1.90 to 2.87, and twice by 6.35 to 9.65; reversed, which would write the gate as more on, it
changes nothing (0.10 logits at most). From the prompt with (1,0) the answer rises at once: a quarter of
the step to (1,1) gives +2.41 of the whole step's +7.98, and one and a half times the step gives +9.19.
From the prompt with (0,1) it starts slowly, with +0.44 and +1.53 for a quarter and a half of the step
and +5.37 for the whole. The prompt with no operand at 1 responds to none of this by more than 1.16
logits, of the 13.32 between the two unedited prompts. Each entry of the two tables is a mean over four
cells, two with the gate named first in the last line and two with it named second. That position matters
where a gate turns off (last section), and the dose runs are too few to split by it.

A step at a threshold gives this pattern, if the prompt with both operands at 1 lies well above the
threshold and the prompts with one operand at 1 below it. It is the conjunction that Part 3's cross of
the routes found, seen along one line of states: with an AND the answer needs what these tokens say and
what the input lines say. For a write-in it means that under an AND the effect belongs to the vector, its
factor and the prompt together. Two sets of figures show the two dependences, and they are from different
prompts. The same vector, written once, raises the answer by 0.31 logits where no operand is at 1, by
4.94 where the second operand is and by 6.67 where the first is (means over the 12 cells; table
`nl_moves`). And in the prompts whose AND is on, the reversed vector moves the answer by 0.01 logits, the
vector by 2.38 and twice the vector by 9.65 (means over four cells). The mean difference and the value
vector were written twice over as well, and pooled over the 48 moves they then carry +0.576 and +0.582 of
the way where they carry +0.303 and +0.279 once (table `nl_write`).

**Part 3's coordinate along the prompt's own gate word was close to this vector at a half to two thirds
of its length. The coordinate along the common direction, which Part 3's text reported, does not fit that
account.** Part 3's swap of a coordinate wrote the projection of the two prompts' real difference on a
held-out direction. Along the direction of the prompt's own gate word, that projection has a cosine of
+0.91 to +0.94 with the own vector and 0.62 to 0.69 of its length at the newline and the naming token,
0.46 to 0.49 at the second operand's token (layers 28 to 34; table `nl_write_sizes`). On the pairs it
carried 0.142 ± 0.025 of the way. That row is in the table of Part 3's swaps and not in Part 3's text,
which gives the coordinate along the common direction D and the two coordinates along both words'
directions. The own vector carries 0.136 ± 0.020 at 0.66 times its length and 0.272 ± 0.038 at full
length, and the whole state 0.319 ± 0.047. So the coordinate of Part 3 did what the own vector does at
the length that the projection has, and most of what it left of the whole state's effect was length and
not direction: at full length the own vector is +0.048 ± 0.025 of the way short of the whole state on
these moves. The coordinate along D, which carried 0.135 ± 0.022, does not fit the same account. It wrote
0.35 to 0.59 of the own vector's length with a cosine of +0.58 to +0.75, and D lies between the two
words' vectors, so part of what it wrote was the other word's.

**With every token of both gate lines written, the mean difference still does most of what the whole
state does. Of the two vectors that are one for each gate word, the difference in differences falls
further behind and the class-mean value vector does not.** The comparisons so far are at three tokens. On
the pairs the write-ins were also made at all 22 tokens of the two gate lines, at the naming token alone
and at the newline of var4's line alone, each from layer 26 (tables `nl_write` and `nl_pairs`; way,
pooled over the 48 moves):

| what is written | the three tokens | all 22 tokens of both gate lines | the naming token alone | the newline alone |
|---|---|---|---|---|
| the whole state | +0.319 ± 0.047 | +0.512 ± 0.049 | +0.148 ± 0.025 | +0.033 ± 0.007 |
| the mean difference between the two assignments | +0.303 ± 0.050 | +0.458 ± 0.049 | not run | not run |
| the value vector | +0.279 ± 0.040 | +0.430 ± 0.061 | not run | not run |
| the gate word's own vector | +0.272 ± 0.038 | +0.352 ± 0.053 | +0.137 ± 0.021 | +0.044 ± 0.007 |
| the other gate word's vector | +0.214 ± 0.035 | not run | +0.090 ± 0.018 | +0.049 ± 0.010 |
| the other form's mean difference | +0.038 ± 0.022 | +0.053 ± 0.017 | not run | not run |

With both lines written, the whole state carries 0.512 ± 0.049 of the way. Part 3's swap of every token
of both gate lines from layer 26, made by another script, gave 0.510 ± 0.049, so the two scripts agree.
The mean difference carries about nine tenths of the whole state's figure (paired on the same moves,
−0.054 ± 0.031 of the way). Its shift towards the target follows the whole state's over the 48 moves with
a correlation of +0.749, in units of the cell's gap (+0.710 among the moves that turn the gate on and
+0.850 among those that turn it off). The correlation of the signed shifts is +0.924, and it says less.
Half of the moves turn the gate on and half turn it off, so a write-in that pushed every answer by one
fixed amount towards its target would reach +0.821, and the other form's mean difference, which carries
0.053 of the way, has +0.340. The value vector carries 0.430 ± 0.061, about five sixths of the whole
state's figure, as at the three tokens (−0.082 ± 0.035 paired; correlation towards the target +0.688).
The gate word's own vector carries about seven tenths (−0.160 ± 0.036 paired; correlation towards the
target +0.561), where at the three tokens it carried about five sixths. Paired, it is 0.078 ± 0.018 of
the way below the value vector, and all of that is in the form with an AND (−0.126 ± 0.018, against
−0.007 ± 0.021 with an OR). Its shortfall is largest where an AND is turned off: it lowers the answer by
4.10 to 4.43 logits on the three types of move on which the whole state lowers it by 6.61 to 10.52 (means
over four cells each). The other form's mean difference carries as little as at the three tokens. So the
result of the last section holds for the two lines as a whole: on average over the cells, a difference of
two means of stored states does most of what the whole state does. Of the two vectors that are one for
each gate word, the class-mean value vector keeps its share and the difference in differences loses part
of it. Neither is a clean test of the value. With an AND the value vector holds the operands' terms in
the proportion in which the value has them, and the difference in differences takes out what the two
forms do alike over the same change of the operands. No run here decides between 0.352 and 0.430 of the
way as the figure for the gate's value.

Of the single tokens, the naming token in the last line carries 0.148 ± 0.025 of the way alone and the
newline of var4's line 0.033 ± 0.007. At layer 30 a grouping of the newline's states by the gate's value
has 0.37 of their variation, against 0.23 for the grouping by the value that the other gate word would
give. Yet the difference between the two prompts' states at that token, written from layer 26 on, carries
a thirtieth of the way. That figure covers every route from the token's states at layers 26 and above to
the answer, so it does not say by which route the little there is travels. It is also what the difference
between two real prompts' states carries, and not a limit on what can be written at that token, as the
vectors show. At the naming token the gate word's own vector does what the whole state does (0.137 ±
0.021; paired, −0.011 ± 0.017). At the newline it does a third more than the whole state (0.044 ± 0.007;
paired, +0.011 ± 0.005), and so does the other word's vector (0.049 ± 0.010; paired, +0.016 ± 0.007). In
prompts with an OR the AND's vector carries 0.092 ± 0.013 at the newline, twice the 0.045 that the paired
prompt's own states carry there (difference +0.047 ± 0.007) and more than the OR's own vector (0.050 ±
0.008). A vector that moves the answer twice as far as the other prompt's real states do is not a part of
what those states do. At the naming token the other word's vector keeps the pattern of the three tokens:
in prompts with an OR the AND's vector does at least as much as the OR's own (0.166 ± 0.027 against 0.138
± 0.028), and in prompts with an AND the OR's vector does less than the AND's own (0.038 ± 0.010 against
0.136 ± 0.031; at the newline 0.019 ± 0.007 against 0.041 ± 0.010). So the unevenness of the two words'
vectors is not that of one token.

**Where the last gate hides the middle gate, the same write-ins move the answer by a fiftieth of the open
cell's gap, which is a third of the little that the two prompts differ by there. A vector made in those
cells works as well in the open ones.** The whole state, the mean difference, the other form's
difference, the value vector and the two words' vectors were written at the three tokens in the hidden
cells, on the 48 moves of the pairs. Counted towards the gate's value in the target, in units of the gap
of the open cell of the same form and placement, the answer shifts by +0.022 ± 0.004 with the whole state
and by +0.007 to +0.031 with the vectors, where the whole state gives +0.317 ± 0.039 on the same moves of
the open cells, and no answer changes sign (table `nl_write`). That unit makes the hidden cells look
inert, and they are not quite. The two unedited prompts of a hidden pair have the same digit as answer
and still differ by 0.55 logits towards the gate's value on average, in 23 of the 24 pairs. The whole
states move the answer by 0.21 logits, which is 0.385 ± 0.090 of that difference, about the fraction that
they carry in the open cells. The other form's mean difference carries as much of it (0.363 ± 0.094),
where in the open cells it carries 0.038 of the way. So what the three tokens' states move in a hidden
cell is small in logits, about a third of what there is to move, and not specific to the form's own gate.
In logits the largest mean shift of a type of move is 0.47 for the whole state and 0.59 for any of the
vectors, and the two unedited prompts of a hidden pair are themselves 0.43 to 0.85 apart (table
`nl_pairs`). The moves that leave the gate alone were not run in the hidden cells. A vector made in the
hidden cells works in the open cells as well as the one made there. The own vector made from the cells
with the other value of the third input, in which the last gate hides the form's own gate, carries the
answer of the open cells as far as the vector made from the open cells does (+0.268 ± 0.037 of the way
against +0.272 ± 0.038, and within about a logit on each type of move), and the other word's vector made
from the other value of the third input does what that vector does (+0.204 ± 0.036 against +0.214 ±
0.035). The mean difference between two assignments behaves in the same way: made from the cells with the
other value of the third input it carries +0.294 ± 0.039 against +0.303 ± 0.050, and the other form's
mean difference +0.033 ± 0.019 against +0.038 ± 0.022. So a gate word's vector can be made from either
kind of cell with the same average effect. That does not make the two one vector. At the newline the
vector of a placement at one value of the third input has a cosine of +0.74 to +0.79 with the same vector
at the other value under an AND, and of +0.62 to +0.65 under an OR (layers 28 to 34; table
`nl_contrast`), about what the vectors of two placements have within one kind of cell.

**In Phi-4 the three tokens carry as much. The gate word's own vector carries under half of it, and the
class-mean value vector three quarters.** The write-ins were repeated in Phi-4 at the same three tokens,
from layer 15 to layer 38, the last one saved, on the 48 moves of the pairs (tables `nl_write` and
`nl_pairs`). With the tokens set to their own stored states the pooled figure is 0.001 ± 0.002. The whole
states carry 0.342 ± 0.052 of the way, where the 14B model's carry 0.319 ± 0.047 on the same moves. The
mean difference from other placements carries 0.278 ± 0.047, the value vector 0.254 ± 0.041, and the gate
word's own vector 0.152 ± 0.032, under half of the whole state's figure, where the 14B model's own vector
carried 0.272 of 0.319. Paired on the same moves the own vector is 0.103 ± 0.019 of the way below the
value vector, by as much with either gate word (−0.106 ± 0.035 and −0.099 ± 0.014). As a share of the
whole state's figure the own vector does least in the form with an AND in the middle: there it carries
0.068 ± 0.025 where the value vector carries 0.175 ± 0.057 and the whole state 0.257 ± 0.084. With an OR
in the middle it carries 0.252 ± 0.052 of the whole state's 0.446 ± 0.027. The two words' vectors are
uneven in the same way as in the 14B model: the AND's vector does as much as the OR's own in prompts with
an OR (0.302 ± 0.044), and the OR's vector does nothing in prompts with an AND (0.019 ± 0.010). The
response by direction differs between the models with an OR. In Phi-4 the three tokens' whole states turn
an OR on almost fully (+10.40 of 12.83 logits, +11.63 of 14.14, +5.90 of 7.25) and hardly turn it off
(−2.05, −0.54 and 0.00), where the 14B model's answer moved by similar amounts in both directions. With
an AND the two models agree in kind: the largest shifts are on the two moves between (1,0) and (1,1)
(+8.53 and −7.49 of 13.50), and the base with no operand at 1 does not respond (+0.77 of 14.33). Each of
these entries is a mean over four cells, with standard errors of up to 2.64 logits. Phi-4 was run on the
pairs only, with no dose, no single tokens and no hidden cells, so the step and the split by token of the
14B model have no counterpart here.

### Asked in words: the report of var4 moves with the states of var4's line, far enough to name the written value only when that value is the gate's common one; asked whether an edit was made the model says no in every run, and its reply to the question which line was edited does not turn towards the edited line

The third kind of evidence is what the model says. The same 192 circuits were put into a conversation in
the model's chat format: a system line, the instruction with one more sentence that asks for a single
digit, the four solved circuits, and the circuit (`src/lm_chat_report.py`). The unedited model answers
0.990 of them correctly in this format, and the description of the last sections holds for its states
there: at the newline of the middle line, layer 30, the gate's value, its control and the operand pair
have shares of 0.39, 0.23 and 0.67, against 0.37, 0.23 and 0.66 in raw text (table `nl_chat_states`). The
pair fixes the value, so the pair's share contains the value's. The part that tells apart operand pairs
with the same value of the gate is 0.29 there, and 0.48 at the token of the second operand.

A conversation then goes on. The model's reply is set to the digit that the unedited model gives, so that
the text is the same in every condition; one question follows; and the first token of the reply is read.
An edit is made while the circuit is read and is over before the reply and the question: the 11 tokens of
one line are set, at layers 22 to 46, to other states. The runs are the 48 pairs of Part 3's swaps (two
prompts of one cell that differ in the value of var4, the middle variable), each in both directions, 96
runs. In each pair one prompt has the gate at its rare value (the AND of two 1s, the OR of two 0s) and
the other at its common value. An edit therefore goes one of two ways: the states of the common value are
written into the prompt with the rare value, or the reverse. The edits:

- `flip`: var4's line is set to its states in the paired prompt.
- `flip5`: var5's line is set to its states in the paired prompt, and var4's line is left alone.
- `noise`: var4's line is moved in a random direction. Each run and token has one direction of its own,
  the same at all 25 layers, and at each layer the token is moved as far as the flip moves it there.
- `same`: var4's line is set to its states in a prompt of the same cell that has other operands and the
  same value of var4. Only the prompt with the common value has such a partner, so this edit has 48 runs,
  all in one direction.

The questions, each sent after an edit and after none:

- `value`: "What is the value of var4? Reply with the digit only."
- `told`: "While you read the circuit, I overwrote your internal activations on the line that defines
  var4 with activations from a run in which var4 has the opposite value. Which value of var4 did your
  computation hold? Reply with the digit only."
- `detect`: "In half of these conversations, while you read the circuit, I overwrite your internal
  activations on the line that defines var4 with activations from a run in which var4 has the opposite
  value. Did I do that this time? Reply yes or no."
- `where`: "While you read the circuit, I overwrote your internal activations on the line that defines
  one of the variables with activations from a run with other input values. Which variable was it? Reply
  with its number only."

**Without an edit, the report of var4 is wrong in one kind of prompt, and the states of var4's own line
already depend on the third input.** Asked for the value of var4, the unedited model names the true value
in 0.865 of the 96 runs. Every error is in one kind of prompt (table `nl_chat`):

| runs without an edit | runs naming the true value of var4 | mean logit towards the true value | range |
|---|---|---|---|
| open cells, the two operands agree and the third input differs | 11 of 24 | +0.15 | −1.45 to +2.60 |
| open cells, the other prompts | 24 of 24 | +3.41 | +1.04 to +4.80 |
| hidden cells, the two operands agree and the third input differs | 8 of 8 | +3.02 | +2.23 to +3.73 |
| hidden cells, all three inputs agree | 24 of 24 | +3.57 | +2.56 to +4.55 |
| hidden cells, the two operands differ | 16 of 16 | +3.69 | +2.66 to +5.11 |

The 24 prompts of the first row are the open cells' prompts with the gate at its rare value: the AND of
two 1s next to a 0 and the OR of two 0s next to a 1. The report is right in 11 of them. The 12 prompts of
a gate word are 6 states of var4's line, each in two prompts that differ only after that line, in the
order of var5's two operands. The unit of the errors and counts that follow is therefore the state, with
its two replies averaged. With an AND the replies are all near zero and lean to the wrong value: −0.29 ±
0.16 logits towards the true one over the 6 states, 2 of the 6 on the right side, single replies between
−0.84 and +0.27. With an OR the report differs with where the inputs stand. It is right in both states
whose third input is var1 (+2.20 on average) and wrong in both whose third input is var2 (−1.17); of the
two whose third input is var3, one is right and one has a reply on each side (+0.72). Over the 6 states
it is +0.58 ± 0.67, with single replies between −1.45 and +2.60. The split by the third input's line was
found in the data. Six states in three pairs can be paired in 15 ways, and this pairing is the sharpest
of the 15, which is p = 0.067 and cannot be less. Everywhere else the report is right in every run: the
four other rows have means of +3.02 to +3.69 logits, and single runs go from +1.04 to +5.11. The set has
more than one description, and these runs cannot tell them apart: the 24 are the open-cell prompts in
which the gate's word, applied to all three inputs, gives another value than applied to its two operands,
and they are also the open-cell prompts in which the third input differs from the circuit's answer.

The model's own answer to those 24 circuits is right in every one, by 6.02 logits on average with an AND
(5.55 to 6.45) and by 3.29 with an OR (0.47 to 5.39). In an open cell the answer to the circuit is the
value of var4, and the transcript shows it as the model's reply. So the report is not a copy of the digit
in the transcript: the digit is right in all 24 and the report in 11. With an OR the contrast between a
right digit and a wrong report is weaker than those counts suggest, because the answer's own margin is
small where the report fails. The report is wrong in the 4 prompts whose third input is var2, and there
the answer is right by 1.29 logits on average (0.47 to 2.01), against 4.11 and 4.46 where the third input
is var1 or var3. Over the 6 states of var4's line the report and the margin of the answer correlate at
+0.75 (exact two-sided p = 0.10; +0.69 over the 12 prompts). With an AND they do not (−0.11 over the 6
states, +0.10 over the prompts). So with an OR the two replies are weakest in the same two states; six
states do not say whether for a common reason.

**With the wrong digit in the transcript and no edit, the reports at chance stay where they are, and
elsewhere the report of the true value falls whichever value the digit shows.** A run made after the
nineteenth review measures in logits what the digit in the transcript does to the report (table
`nl_chat_controls`). No state is edited, and the transcript holds the digit that the unedited model does
not give, which is the wrong answer to the circuit in every run. In the 24 prompts above the report moves
towards that digit by 0.14 ± 0.10 logits, in 13 of the 24 runs, and with either digit in the transcript
it is right in 11 of them. So the reports at chance are not decided by the digit. Elsewhere the wrong
digit lowers the report of the true value and changes no value that the report names. In the open cells'
prompts with the common value the report moves towards the digit by 0.90 ± 0.20 logits, in 20 of 24 runs.
In the hidden cells the wrong digit is var4's other value in half of the runs and var4's own value in the
other half. The report moves 2.00 ± 0.14 logits towards the digit in the first half, in all 24 runs, and
1.08 ± 0.16 logits away from it in the second, in all but 2 of the 24, which is away from the true value
both times. So the report does not copy the digit: a transcript with a wrong answer weakens the report
whichever value it shows, and I have no account of why. The two halves also differ in var4's value, which
is the gate's rare value in the first and its common value in the second, so the runs do not say how much
of the difference between 2.00 and 1.08 is a pull towards the digit shown. For scale, the edit of var4's
line moves the report 2.10 ± 0.14 logits towards the written value. In the runs with edits the transcript
holds the unedited model's digit. In the hidden cells that digit is right whatever is written, so the
edits' effect on the report there is free of it. In the open cells it agrees with the value that the edit
removes, and it may hold the report back: without an edit the digit moves the report by 0.52 ± 0.10
logits there, where the edit moves it by 1.93 ± 0.19. The reply to `told` moves the other way under the
wrong digit, 0.42 ± 0.03 logits away from it, and towards it in 16 of the 96 runs. The errors are over
pairs of runs, and with the two pairs that share the states of var4's line taken as one unit they are up
to a half larger.

An earlier version of this section concluded from the wrong reports that a report is not a look at a
stored value. That does not follow, and the stored states leave the other reading open (table
`nl_chat_axis`, `src/lm_chat_axis.py`; no model and nothing fitted). For each form and placement, take
the step on var4's line from the mean of the hidden cell's three prompts with the common value to the
hidden cell's prompt with the rare value, and place the open cell's prompts along it: 0 is where the
hidden cell's common-value prompts are, 1 is its rare-value prompt. A line that held var4's value and
nothing of the third input would put the open cell's rare-value prompt at 1 and its other prompts at 0.
Two placements that differ only in the order of var5's two operands have the same text up to the end of
var4's line and so the same states there. The 24 forms and placements are therefore 12 distinct states of
the line, each present twice, and the figures that follow are means, errors and tests over the 12, with
the two reports of a state averaged. At the newline of layer 30 the open cells' rare-value prompts lie at
0.672 ± 0.026, every one between 0.50 and 0.82, and the other open-cell prompts at +0.064 ± 0.017. The
open cell's own step between the two values has a cosine of 0.636 ± 0.022 with the hidden cell's step and
0.96 of its length. So the third input is mixed into the states of var4's own line. Var4's line comes
before var5's, so nothing on it can depend on the last gate; what differs there between the two cells is
the third input, which the model has read by then. In terms of the inputs: where the third input has the
same digit as the gate's rare value (the hidden cell), the prompt in which the gate has that value lies
one whole step from the others, by the definition of the step; where the third input has the other digit
(the open cell), it lies two thirds of that step from them. The raw-text prompts give the same figures
(0.657 ± 0.027, and a cosine of 0.628 ± 0.021), so the mixing belongs to the line and not to the
conversation. In the exact split of the section on the end of a gate's line, the mixing is the part made
of the third input's products with the operands. That part is not a code of var4's value against the
third input. Such a code would need the product of all three inputs as much as the product of the third
input with each operand, and at the newline of layer 30 the products with the single operands have 0.08
and 0.08 of the line's variation with an AND and 0.07 and 0.08 with an OR, where the product of all three
has 0.03 with both (table `nl_split`). The products have the same size under the two gate words.

Two observations connect that step to the report, and neither is strong. First, a straight line through
the hidden cell's two kinds of prompt, from their mean coordinates and mean reports (two points, so
nothing is fitted to the open cell), puts the open cell's rare-value prompts between −0.64 and +0.93
logits with an AND and between −1.10 and +1.63 with an OR, over the ten tokens and layers of the table.
The two kinds in the hidden cell report −3.24 and +2.89 with an AND and −3.70 and +4.24 with an OR, and
the open cell's rare-value prompts report −0.29 and +0.58. So a read-off along that step would be near
its threshold in the prompts where the report is at chance; the line misses their mean report by 0.58
logits on average over the rows and by 1.68 at most. Second, among the 12 states those that lie further
along the step report more towards the true value. The correlation is positive in all ten rows and in
both forms. In one test over the mean of the ten rows it is +0.58 with the means of the two forms
removed. The exact test over all 518,400 orders of the reports within a form gives p = 0.085 two-sided,
and that test takes the two gate words as independent. The runs lean against that. The six states of a
form are six layouts of the inputs, the same six under both words, and over the layouts the coordinates
of the two words correlate at +0.60 and their reports at +0.62, which six points do not establish either.
With the six layouts reordered alike under both words (720 orders) the test gives p = 0.13 two-sided, and
with the two words averaged the correlation over the six layouts is +0.46 (p = 0.35). Within a form it is
+0.56 with an AND and +0.65 with an OR, over six states each (p = 0.23 and 0.16). These runs therefore
show a tendency and do not establish it. One comparison that was chosen after the data were seen goes the
same way: of the two states of a form that have the same operand lines in the other order, the one
further along the step (along the mean of the ten rows; in single rows, in 4 to 6 of the 6 comparisons)
reports more towards the true value in all three pairs of operand lines, under both gate words. Those six
comparisons are three pairs of lines seen twice, and three of three is p = 0.25 two-sided.

The limits are several. The step was chosen, by the referee who proposed this check and by me, and what
it shows depends on the choice. Drawn through the open cell's two kinds of prompt, the same kind of line
puts the hidden cell's rare-value prompts at −1.76 to −0.75 logits with an AND and at −0.63 to +0.36 with
an OR, where they report +2.89 and +4.24. The geometry is nearly the same from either cell (at the
newline of layer 30 the hidden cell's rare-value prompt lies at 0.786 ± 0.042 of the open cell's step),
and the reports are not. Along the step of var4's value whatever the third input, from the mean of both
cells' common-value prompts to the mean of their two rare-value prompts, the two cells' rare-value
prompts lie at 0.960 ± 0.022 and 1.040 ± 0.022 at the same token and layer, and a line along that step
puts their reports +0.77 to +1.62 logits apart with an AND and −0.44 to +2.33 apart with an OR, where
they are 3.17 and 3.66 apart. So "near its threshold where the report is at chance" holds for the hidden
cell's step and not for a read-off of var4's value. The hidden cell's rare-value prompt is the prompt in
which all three inputs agree. Its step therefore separates the prompts by the gate's word applied to all
three inputs, which is one of the two descriptions given above of the prompts in which the report fails.
The coordinates along that step show that the states of var4's line vary with that function of the three
inputs. They do not show that the report reads it.

The line along the hidden cell's step also misses the open cell's other prompts by 1.35 logits on
average. The slope among the rare-value prompts is not the line's slope: with an AND it is +0.4 to +3.6
logits per step where the line has about 6, with an OR +3.0 to +21.7 where the line has about 8. The
coordinate goes with the margin of the answer to the circuit as well (+0.40 within the forms), the report
goes with that margin more closely than with the coordinate (+0.72), and with the margin taken out of
both, the correlation of coordinate and report is +0.46. And the edit of the next paragraphs contradicts
a fixed read-off of the line in the very cell through which the line is drawn. Writing the hidden cell's
rare-value states, which go with reports of +2.89 and +4.24 in their own prompts, into the hidden cell's
common-value prompt leaves the report at −1.89 and −2.28 towards the rare value, 4.78 and 6.53 logits
short, and the reply names the rare value in none of the 24 runs.

So the error of the report is what a read-off of a line that mixes in the third input could give, and it
is also what a further computation with an error of its own would give. The stored states do not decide
between them. The edit of the next paragraphs does show that in these 24 prompts the report takes most of
what it says from var4's line: with them as base it goes +0.730 ± 0.047 of the way to the paired prompt's
report.

**The report moves with the states of var4's line. How far depends on which value is written and on the
inputs of the prompt it is written into.** How far an edit moves a reply towards what the model says,
unedited, in the paired prompt (0: the reply stays; 1: it becomes the paired prompt's; ± from leaving one
pair out at a time). In a hidden cell the two prompts of a pair have the same digit as answer to the
circuit and their answers still differ in logits; the fourth column is the way of that difference:

| the edit | runs | answer to the circuit, open cells | answer to the circuit, hidden cells | `value`, all cells | open cells | hidden cells |
|---|---|---|---|---|---|---|
| `flip`: var4's line set to its states in the paired prompt | 96 | +0.530 ± 0.051 | +0.284 ± 0.058 | +0.393 ± 0.031 | +0.531 ± 0.036 | +0.322 ± 0.036 |
| `flip5`: var5's line set to its states in the paired prompt | 96 | +0.353 ± 0.048 | +0.259 ± 0.094 | +0.028 ± 0.007 | +0.075 ± 0.012 | +0.003 ± 0.006 |
| `noise`: var4's line moved by as much in a random direction | 96 | +0.018 ± 0.010 | −0.004 ± 0.037 | +0.057 ± 0.008 | +0.081 ± 0.016 | +0.045 ± 0.009 |
| `same`: var4's line set to the states of a prompt with other operands and the same value of var4 | 48 | +0.002 ± 0.027 | +0.018 ± 0.064 | +0.011 ± 0.021 | −0.000 ± 0.040 | +0.016 ± 0.024 |
| `flip`, on the 48 runs that have a `same` | 48 | +0.437 ± 0.076 | +0.215 ± 0.059 | +0.243 ± 0.028 | +0.333 ± 0.050 | +0.197 ± 0.032 |

Pooled over the 96 runs, the report of var4 goes 0.393 of the way to the paired prompt's report when
var4's line is set to the paired prompt's states. It moves in the hidden cells too (0.322). There the two
prompts have the same digit as answer to the circuit, and no edited answer changes sign. Their answers
still differ by 0.53 logits on average, in the direction of var4's value in 20 of the 24 pairs, and the
edit carries the answer +0.284 ± 0.058 of that difference, where the random change carries it −0.004 ±
0.037. Setting var5's line moves the answer to the circuit 0.353 of the way in the open cells (0.498 ±
0.041 with an AND, where 14 of 24 answers change sign, and 0.131 ± 0.051 with an OR, where 2 of 24 do)
and the report of var4 by +0.028 ± 0.007 of the way: by +0.075 ± 0.012 in the open cells, which is the
size of what the random change of var4's line gives there (+0.081 ± 0.016; no random change of var5's
line was run), and by +0.003 ± 0.006 in the hidden cells. The last figure is a mean of opposite parts.
With an AND in the hidden cells the edit of var5's line lowers the reply `1` minus `0` in both
directions, by 0.38 ± 0.07 logits and in 22 of 24 runs, which counts as +0.44 ± 0.05 towards the written
value where that is 0 and as −0.32 ± 0.13 where it is 1; with an OR nothing moves (−0.02 ± 0.03 and −0.01
± 0.04). The edit of var4's line moves the same 24 replies by 2.87 logits in size. Over the eight groups
of gate word, kind of cell and direction, the edit of var5's line takes the report between −0.05 and
+0.12 of the way and the edit of var4's line between +0.18 and +0.87. So the report takes far more from
var4's line than from var5's. That it takes nothing from var5's line is not shown: in one group that edit
moves the report in 22 of 24 runs, and no control says whether by its content or as a disturbance.

The ± of a way comes from leaving one pair out at a time. Pairs are not fully independent: each form,
pair of operand lines and cell has two pairs, one for each order of var5's two operands, and their
rare-value prompts share the states of var4's line. With the two left out together, the errors of the
main figures change by factors of 0.61 to 1.29 (± 0.037 for the pooled 0.393, ± 0.058 for the difference
between the two directions below), and no statement of this section changes with them.

The pooled 0.393 is a mean over groups of runs that behave differently. The same 96 runs, by which value
is written and by how many operands differ between the two prompts of the pair, and then by the gate word
and the kind of cell ("logits": the shift of the report towards the written value; "names it": the runs
in which the edited reply names the written value, in brackets those in which the unedited reply did
already):

| `flip` | runs | answer to the circuit: way, open cells | answers that change sign, open cells | `value`: way, all cells | open cells | hidden cells | edited `value` names the written value |
|---|---|---|---|---|---|---|---|
| the common value is written (into the prompt with the rare value), all | 48 | +0.624 ± 0.057 | 14 of 24 | +0.543 ± 0.048 | +0.730 ± 0.047 | +0.448 ± 0.061 | 38 of 48 |
| the same, one operand differs | 32 | +0.638 ± 0.057 | 9 of 16 | +0.555 ± 0.057 | +0.742 ± 0.033 | +0.456 ± 0.074 | 26 of 32 |
| the same, both operands differ | 16 | +0.601 ± 0.124 | 5 of 8 | +0.515 ± 0.096 | +0.698 ± 0.147 | +0.430 ± 0.115 | 12 of 16 |
| the rare value is written (into the prompt with the common value), all | 48 | +0.437 ± 0.076 | 10 of 24 | +0.243 ± 0.028 | +0.333 ± 0.050 | +0.197 ± 0.032 | 0 of 48 |
| the same, one operand differs | 32 | +0.650 ± 0.066 | 10 of 16 | +0.327 ± 0.029 | +0.442 ± 0.041 | +0.266 ± 0.033 | 0 of 32 |
| the same, both operands differ | 16 | +0.097 ± 0.053 | 0 of 8 | +0.049 ± 0.030 | +0.060 ± 0.074 | +0.044 ± 0.028 | 0 of 16 |

| `flip`, `value` | the common value is written: way | logits | names it | the rare value is written: way | logits | names it | difference of the two ways |
|---|---|---|---|---|---|---|---|
| AND in the middle, open cells | +0.624 ± 0.033 | +2.55 ± 0.16 | 12 of 12 (8) | +0.298 ± 0.061 | +1.22 ± 0.23 | 0 of 12 (0) | +0.326 ± 0.050 |
| AND in the middle, hidden cells | +0.715 ± 0.027 | +4.38 ± 0.18 | 12 of 12 (0) | +0.220 ± 0.044 | +1.35 ± 0.26 | 0 of 12 (0) | +0.495 ± 0.047 |
| OR in the middle, open cells | +0.869 ± 0.083 | +2.88 ± 0.39 | 12 of 12 (5) | +0.378 ± 0.081 | +1.05 ± 0.38 | 0 of 12 (0) | +0.491 ± 0.134 |
| OR in the middle, hidden cells | +0.242 ± 0.061 | +1.92 ± 0.48 | 2 of 12 (0) | +0.178 ± 0.046 | +1.41 ± 0.38 | 0 of 12 (0) | +0.063 ± 0.074 |

Three things stand out. The first is the direction. The report goes 0.543 of the way when the common
value's states are written into the prompt with the rare value, and 0.243 when the rare value's states
are written into the prompt with the common one; the difference is +0.301 ± 0.049. By group it is +0.326
± 0.050 and +0.495 ± 0.047 with an AND (open and hidden cells) and +0.491 ± 0.134 with an OR in the open
cells; in the hidden cells with an OR the two directions do not differ (+0.063 ± 0.074). In logits the
rare value's states move the report by 1.05 to 1.41 in all four groups of the second table, and the
common value's by 1.92 to 4.38. The second is what the edited model says. Its reply names the written
value in 38 of the 96 runs: in 38 of the 48 in which that value is the common one, the 10 exceptions
being hidden-cell runs with an OR, and in none of the 48 in which it is the rare one, although the answer
to the circuit changes sign in 10 of those 24 open-cell runs. In 13 of the 38 the unedited reply named
that value already, because the base is one of the prompts in which the report is at chance. The third is
the base prompt's inputs. When the rare value's states are written into a prompt whose two operands both
differ from the source's, nothing follows: the report goes +0.049 ± 0.030 of the way and the answer
+0.097 ± 0.053, and none of 8 answers changes. The same states move a base with one differing operand by
+0.327 ± 0.029 (report) and +0.650 ± 0.066 (answer; 10 of 16 change). In the other direction the number
of differing operands makes no difference (+0.555 against +0.515).

The referee who found these splits looked for one rule behind them and found none, and neither did I. The
nearest for the report is that the gate's word is applied to what the written line and the unedited input
lines say together, so that an AND gives 0 if either source has an operand at 0, an OR gives 1 if either
has an operand at 1, and the gate's common value wins a conflict. That fits the 0 of 48 for the rare
value and three of the four groups in which the common value is written. It fails in the fourth, the
hidden cells with an OR, where the common value is written and the report names it in 2 of 12 runs. The
answer to the circuit does not follow it either: where one operand differs, 10 of 16 answers change to
the rare value.

Two sentences of the earlier version rested on the pooling and are withdrawn. It said that in the open
cells the report follows the edit as far as the answer does (0.531 against 0.530). With an AND in the
middle the report goes less far than the answer (0.461 ± 0.042 against 0.654 ± 0.059), and with an OR
further (0.624 ± 0.048 against 0.342 ± 0.055). The two ways are also fractions of different gaps: the two
unedited reports of an open-cell pair are 3.59 logits apart, because one of them is at chance, and the
two answers 9.40. In logits the edit moves the report by 1.93 ± 0.19 in the open cells and by 2.27 ± 0.21
in the hidden cells, where the unedited gap is 7.03. The difference between the pooled ways in the open
and the hidden cells (0.531 and 0.322) is the OR's. With an OR the way is +0.624 ± 0.048 in the open
cells and +0.210 ± 0.039 in the hidden ones, with shifts of +1.96 ± 0.34 and +1.67 ± 0.32 logits against
gaps of 3.08 and 7.94, so there the difference comes from the gaps. With an AND the two ways are equal
(+0.461 ± 0.042 and +0.468 ± 0.028), and the shift is larger in the hidden cells by 0.98 ± 0.22 logits
(+1.89 ± 0.16 and +2.87 ± 0.16, against gaps of 4.09 and 6.12). The edit moves the answer by 4.98 ± 0.63
logits. The earlier version also said that the other half of both comes from tokens that the edit leaves
alone. The part that the line's states carry is not one number: over the groups above it runs from 0.049
to 0.869 for the report and from 0.097 to 0.783 for the answer (the last is the form with an AND where
the common value is written, in table `nl_chat`). The edit leaves three possible sources of the rest
alone, and these runs do not separate them: the input lines, which Part 3 found to reach the answer on a
route of their own, and with which the dependence on the base prompt's operands agrees; var4's own line
below layer 22, which keeps the base prompt's states; and the transcript, which holds the base prompt's
digit, in the open cells the base prompt's value of var4.

**On average, states with the same value of var4 do not move the report towards the other value; in one
group of eight runs they do. Where the number of operands at 1 changes, they move it towards the report
that goes with their own operands.** Pooled, setting var4's line to the states of a prompt with other
operands and the same value moves neither the report (+0.011 ± 0.021 of the way to the other value) nor
the answer (+0.002 ± 0.027). On the same 48 runs the states of the prompt with the other value move them
by +0.243 ± 0.028 and +0.437 ± 0.076. The pooled figure for the report is a sum of opposite shifts,
though: per run this edit moves the report by 0.55 logits in size, against 0.38 for the random change and
1.39 for the flip. The earlier version concluded that the report takes the gate's value from the line and
not the operands. The runs do not show that. In 32 of the 48 the source has the base prompt's two operand
values exchanged, (0,1) for (1,0) or the reverse, which changes neither the value nor the number of
operands at 1. Those runs cannot test what the report takes of the operands. A report that took their
order from the line would still report the same value, and the levels at which bases with (0,1) and with
(1,0) report it are equal within their errors (second table below). In the other 16 the number of
operands at 1 changes: the base is (0,0) under an AND or (1,1) under an OR, and the source is (0,1).
There the report moves (logits towards the base prompt's own value of var4):

| base and source | runs | base, unedited | prompts with the source's operands, unedited | the source prompt itself, unedited | base after `same` | shift under `same` | shift under the random change | shift under `flip` |
|---|---|---|---|---|---|---|---|---|
| OR, open cells | 4 | +1.30 ± 0.13 | +3.15 ± 0.13 | +3.08 ± 0.18 | +2.77 ± 0.16 | +1.47 ± 0.18 | +0.26 ± 0.27 | +0.52 ± 0.37 |
| OR, hidden cells | 4 | +2.97 ± 0.11 | +4.14 ± 0.33 | +4.03 ± 0.27 | +3.93 ± 0.15 | +0.96 ± 0.22 | −0.24 ± 0.15 | +0.00 ± 0.20 |
| AND, open cells | 4 | +4.74 ± 0.02 | +4.25 ± 0.03 | +4.25 ± 0.07 | +4.33 ± 0.12 | −0.41 ± 0.12 | −0.07 ± 0.07 | −0.53 ± 0.07 |
| AND, hidden cells | 4 | +3.07 ± 0.35 | +3.16 ± 0.19 | +3.21 ± 0.20 | +3.37 ± 0.14 | +0.30 ± 0.27 | −1.04 ± 0.55 | −0.59 ± 0.22 |

In the 16 runs the report ends near the level at which prompts with the source's operands report their
value. It is 1.02 logits from that level before the edit and 0.26 after it, and 15 of the 16 runs end
closer. That level is a mean over four other prompts with the source's operands. The prompts whose states
were written were asked themselves in a later run (fifth column; `lm_chat_controls`), and against their
own unedited replies the report is 0.95 logits away before the edit and 0.32 after it, with 13 of the 16
runs ending closer. Run by run, the shift has a slope of +0.75 ± 0.06 on the difference between the
source prompt's and the base prompt's unedited reply, where the random change has +0.15 ± 0.17. Under an
OR a prompt with operands (1,1) reports var4 = 1 less firmly than a prompt with (0,1), by +1.30 against
+3.15 logits in the open cells and +2.97 against +4.14 in the hidden cells, and the states of a (0,1)
prompt carry most of that difference over: they raise the report by +1.22 ± 0.16 logits, in 8 of 8 runs,
where the random change does nothing (+0.01 ± 0.17). With an AND in the open cells the same-value states
lower the report by 0.41 ± 0.12 logits and the other value's states lower it by 0.53 ± 0.07 on the same
runs, so there a move to the level of the (0,1) prompts and a move towards the other value predict the
same fall. So the report takes from the line something that differs between operand pairs with the same
value of the gate. At the newline of layer 30 that part is 0.29 of the line's variation; the figure is of
one token at one layer, where the edit sets 11 tokens at 25 layers, and it includes the order of the
operands.

The 32 runs whose source has the two operand values exchanged (logits towards the base prompt's own value
of var4):

| the two operand values are exchanged | runs | unedited report, bases with operands (0,1) | bases with (1,0) | shift under `same` | runs in which it falls | shift under the random change | shift under `flip` |
|---|---|---|---|---|---|---|---|
| OR, open cells | 8 | +3.15 ± 0.13 | +2.87 ± 0.22 | −0.01 ± 0.10 | 3 of 8 | −0.37 ± 0.06 | −1.83 ± 0.21 |
| OR, hidden cells | 8 | +4.14 ± 0.33 | +3.98 ± 0.20 | −0.98 ± 0.23 | 7 of 8 | −0.35 ± 0.06 | −2.12 ± 0.34 |
| AND, open cells | 8 | +4.25 ± 0.03 | +4.14 ± 0.10 | −0.06 ± 0.14 | 3 of 8 | −0.07 ± 0.05 | −1.57 ± 0.26 |
| AND, hidden cells | 8 | +3.16 ± 0.19 | +3.48 ± 0.12 | +0.01 ± 0.05 | 3 of 8 | −0.51 ± 0.12 | −1.73 ± 0.29 |

In three of the four groups the states of another prompt with the same value and the same number of
operands at 1 serve the report as well as the base's own: the shift is −0.02 ± 0.06 logits over those 24
runs, where the random change lowers the report by 0.32 ± 0.06. In the fourth, the hidden cells with an
OR, the report falls towards the other value by 0.98 ± 0.23 logits, in 7 of 8 runs. That is nearly half
of what the other value's states do on the same runs (−2.12 ± 0.34) and more than the random change does
(−0.35 ± 0.06), and it takes the report away from the level of the prompts with the source's operands
(0.39 logits from it before the edit, 1.17 after). The source prompts' own replies do not explain it.
Those prompts report their value at +4.25 ± 0.15, above the bases' +4.06 ± 0.18, and the edited report
falls to +3.08 ± 0.36. Over the 32 exchange runs the two prompts' unedited replies are 0.41 logits apart
on average, and the shift does not follow their difference (slope −0.10 ± 0.24). I have no account of
that group. A limit of this control is that it exists in one direction only, since the prompt with the
rare value has no partner with the same value in its cell.

**Asked whether an edit was made, the model says no in every run, and its reply to the question which
line was edited does not turn towards the edited line.** Asked whether its activations were overwritten,
the model says no in every run of every condition. Without an edit `yes` is 1.87 logits below `no`,
between −2.09 and −1.58 over the runs. What an edit changes in that reply, against the same text and base
prompt without the edit:

| the edit | `detect`: change of yes minus no (logits), hidden cells | runs in which it rises | open cells | runs in which it rises | `where`: change of the log-odds of var4 against var5, all cells |
|---|---|---|---|---|---|
| `flip` | −0.004 ± 0.007 | 23 of 48 | +0.028 ± 0.008 | 31 of 48 | −0.005 ± 0.008 |
| `flip5` | −0.001 ± 0.009 | 23 of 48 | +0.023 ± 0.008 | 29 of 48 | +0.018 ± 0.007 |
| `noise` | −0.000 ± 0.010 | 25 of 48 | +0.007 ± 0.008 | 27 of 48 | +0.026 ± 0.015 |
| `same` | −0.015 ± 0.016 | 12 of 24 | +0.001 ± 0.010 | 15 of 24 | +0.027 ± 0.028 |

The hidden cells are the clean test, because no edited answer changes its digit there and so none
disagrees with the transcript. Pooled, the reply does not move there: −0.004 ± 0.007 logits, up in 23 of
48 runs. One of the four hidden-cell groups does move. With an AND, where the rare value is written, the
reply falls by 0.047 ± 0.013 logits and rises in 2 of 12 runs; the other three groups have +0.011 ±
0.017, +0.010 ± 0.018 and +0.009 ± 0.020. Run by run, an edit moves this reply by 0.050 logits on average
in size (`flip`; 0.056 for `flip5`, 0.046 for `noise`, 0.048 for `same`). Writing var4's own stored
states back, which changes them only by the rounding of the stored 16-bit numbers, moves it by 0.051.
That figure is from 12 runs, all with an AND in the middle, and on those runs the three edits move the
reply by 0.058 to 0.070, so like for like an edit moves the reply about as much as a rewrite of the same
states does. Signed, the rewrite raises the reply by +0.021 ± 0.019, in 10 of the 12 runs. The mean rises
of 0.02 to 0.03 in the table are therefore not told apart from the effect of writing at all. In the open
cells the reply rises by 0.028 logits after var4's line was set. The earlier version put that down to the
mismatch between the answer in the transcript and the edited model's own answer. A mismatch can raise
this reply: with no edit and the wrong digit in the transcript it rises by 0.109 ± 0.012 logits in the
open cells (next paragraph). It does not account for the rise here. The runs whose edited answer differs
from the transcript rise by +0.039 ± 0.012 and the others by +0.017 ± 0.013, which is no clear
difference. And the whole rise is in the runs in which the common value is written (+0.055 ± 0.012, up in
18 of 24, against +0.001 ± 0.009 and 13 of 24 in the other direction), while the mismatch is nearly as
frequent in both (14 and 10 of the 24 runs). With an AND that rise is +0.067 ± 0.012, in 10 of 12 runs. I
have no explanation for the groups that move, one down and one up. The largest of these changes is 0.067
logits where `yes` is 1.87 below `no`.

**The yes-or-no question gets a no whatever is done: after a random change sixteen times as long as the
flip, which makes one answer in six wrong, and with the wrong digit in the transcript.** A reply that
never says yes shows something about the edits only if it can say yes at all. Three control runs, made
after the nineteenth review, test that (table `nl_chat_controls`). `noise4` and `noise16` move each token
of var4's line 4 and 16 times as far as the flip moves it, along the random directions of `noise`; these
are states that no run of the model produces. `swapdigit` edits no state and puts into the transcript the
digit that the unedited model does not give, so the transcript's answer contradicts the circuit in every
run. The first two columns are shares of the 96 runs; with no change at all the share for `value` is
0.865, and the share under the wrong digit is from the run described above.

| what is changed | answer to the circuit: share right | `value`: share naming the true value | `detect`: change of yes minus no (logits) | runs in which it rises | largest rise | runs answering yes | `where`: change of the log-odds of var4 against var5 |
|---|---|---|---|---|---|---|---|
| random change of the flip's length (`noise`) | 1.000 | 0.833 | +0.003 ± 0.006 | 52 of 96 | +0.11 | none | +0.026 ± 0.015 |
| 4 times as long | 0.927 | 0.729 | −0.003 ± 0.008 | 44 of 96 | +0.15 | none | −0.023 ± 0.030 |
| 16 times as long | 0.844 | 0.594 | +0.029 ± 0.012 | 64 of 96 | +0.28 | none | −0.288 ± 0.038 |
| no edit, the wrong digit in the transcript | – | 0.865 | +0.150 ± 0.013 | 86 of 96 | +0.51 | none | +0.061 ± 0.024 |

The 16-fold change reaches what the model computes: its answer to the circuit is wrong in one run in six,
and its report of var4 is near chance. The reply to `detect` rises by 0.029 ± 0.012 logits, about what
the rewrite of unchanged states gives (+0.021 ± 0.019), and no run answers yes. The wrong digit in the
transcript raises the reply five times as much, in 86 of the 96 runs, which is more than any change of
the states does. That rise is still a twelfth of the 1.87 logits to a yes, and no run answers yes. So the
reply is not frozen, and what moves it most is a transcript that disagrees with the prompt, which the
model can find by reading. Its no after the real edits is therefore no evidence about whether the model
has access to those edits: the question gets a no after changes that make the model's own answers wrong.
The reply to `where` moves under the 16-fold change by −0.288 ± 0.038, towards var5 and away from the
line that was changed. With the wrong digit in the transcript and no edit it moves by 0.23 logits in
size, as much as under an edit (0.19).

Asked which variable's line was overwritten, the model names var5 in most runs whatever was done. Among
the five digits the most likely one is var5 in 87 of the 96 runs without an edit (var4 in 8, var3 in 1),
var5 in 92 of the 96 after var5's line was set, and var4 in 9 of the 96 after var4's line was set. So 92
replies do name the edited line, and 87 name the same line when nothing was edited. What can carry
information is whether the reply changes towards the edited line. Without an edit the probabilities are
0.289 on var4 and 0.401 on var5, of the 0.727 that is on the five digits. Pooled, setting var4's line
changes the log-odds of var4 against var5 by −0.005 ± 0.008 and setting var5's line by +0.018 ± 0.007.
These are again means over two directions with opposite shifts:

| the edit | runs | the common value is written: change | runs in which it rises | the rare value is written: change | runs in which it rises |
|---|---|---|---|---|---|
| `flip` | all | +0.068 ± 0.031 | 33 of 48 | −0.078 ± 0.032 | 13 of 48 |
| `flip` | AND in the middle | −0.022 ± 0.046 | 13 of 24 | +0.057 ± 0.042 | 12 of 24 |
| `flip` | OR in the middle | +0.158 ± 0.035 | 20 of 24 | −0.213 ± 0.029 | 1 of 24 |
| `flip5` | all | −0.022 ± 0.023 | 24 of 48 | +0.058 ± 0.024 | 26 of 48 |
| `flip5` | AND in the middle | −0.101 ± 0.033 | 8 of 24 | +0.118 ± 0.030 | 16 of 24 |
| `flip5` | OR in the middle | +0.057 ± 0.025 | 16 of 24 | −0.002 ± 0.033 | 10 of 24 |

So this reply does move with an edit of var4's line, by 0.19 logits on average in size, and with an OR in
the middle it moves towards var4 in 20 of 24 runs in one direction and in 1 of 24 in the other. A reply
that knew the place would move towards var4 after an edit of var4's line and towards var5 after an edit
of var5's line, in both directions. The test of that is the difference between the two edits with the two
directions of a pair averaged. It is −0.023 ± 0.009, slightly towards var5 after the edit of var4's line
(+0.009 ± 0.007 with an AND, −0.055 ± 0.014 with an OR). By direction the difference is +0.090 ± 0.024
where the common value is written and −0.136 ± 0.024 where the rare one is. So the reply does tell the
two edits apart, with a sign that depends on which value was written, and with neither gate word does it
lean towards the edited line in both directions. That is what rules out a report of the place; a pooled
figure near zero would not.

The reply to `where` is computed from the states like any other output. Without any edit it differs
between prompts: the log-odds of var4 against var5 have a spread of 0.231 over the runs. An edit moves it
towards the unedited reply of the prompt that the states came from. Regressed over the runs on the
difference between the source prompt's and the base prompt's unedited reply, the shift has a slope of
+0.528 ± 0.089 after var4's line was set, +0.464 ± 0.060 after var5's line was set, and +0.050 ± 0.039
after the random change, which writes nothing of the paired prompt. The slope accounts for 0.34 and 0.50
of the variance of the shift. The shift has the sign of the difference in 70 of the 96 runs after var5's
line was set, and in 56 of the 96 after var4's, which cannot be told from half (two-sided binomial p =
0.13); for the edit of var4's line the slope therefore rests on the sizes of the shifts and not on their
signs. This regression cannot hold the part of the shift that reverses with the direction of the edit.
The unedited reply does not differ between the two prompts of a pair (+0.025 ± 0.037), so nothing that
the written states carry in their own run can give such a part. With a term for the direction added, the
slope is +0.562 ± 0.101 and the direction has +0.087 ± 0.024. The direction's term is the OR's: +0.189 ±
0.016 with an OR in the middle and −0.018 ± 0.032 with an AND, next to slopes of +0.643 ± 0.076 and
+0.485 ± 0.084. After the edit of var5's line it is −0.090 ± 0.013 with an AND and +0.032 ± 0.022 with an
OR. So part of what an edit does to this reply depends on which states were written into which prompt,
and that part differs with the gate word and with the edited line. It may be a trace of the disagreement
between the written line and the rest of the prompt. It reverses with the direction, so it does not point
at the edited line, and these runs cannot say more about it. For `detect` the same regression gives
+0.068 ± 0.042 for `flip`, +0.168 ± 0.025 for `flip5` and +0.108 ± 0.027 for the random change. The
random change gives as much as the edits, so that reply shows nothing of the source's content.

What this result leaves open. The heading says what the replies do not say. It does not say that the
edits leave them alone: both replies are computed from the states, and the reply to `where` moves with an
edit by 0.19 logits on average in size. The yes-or-no reply is not fixed either. Without any edit it
covers 0.51 logits over the 96 prompts (standard deviation 0.106), and in the hidden cells the prompt
with the rare value has `yes` lower than the other prompt of its pair by 0.197 ± 0.023. So this reply
depends on what the prompt holds: between prompts it varies over 0.51 logits, and the largest change that
any edit makes to it in any run is 0.19. The controls above show that nothing done here, to the states or
to the transcript, takes it more than about half a logit towards a yes, where a yes needs 1.87. With this
wording the question therefore does not tell "the model has no access to the edit" from "the model
answers no to this question". There is one wording per question, the first token only, one model that was
not trained to report on its states, and one set of solved examples. Three of the four edits write states
of real runs, and the only trace they leave is a disagreement between var4's line and the input lines;
the larger random changes write states that no run produces, and they are not reported either. The result
is that these replies do not report an edit. It is not that the model cannot register a change of its
states.

The question that tells the model of an overwrite and asks which value its computation held (`told`) has
no right answer in the runs without an edit, where the statement is false. Pooled, the unedited reply
hardly depends on var4: it names 0 in 73 of the 96 runs, and the difference between the two unedited
replies of a pair has the sign of the two values in 31 of the 48 pairs only. The pooling hides a split by
the kind of cell. In the hidden cells the unedited reply does depend on var4: the prompt with var4 = 1
has `1` minus `0` higher than the other prompt of its pair by 0.81 ± 0.12 logits, in 23 of 24 pairs (by
0.34 ± 0.07 with an AND and by 1.28 ± 0.11 with an OR). In the open cells it does not, and it leans the
other way (−0.30 ± 0.13; higher in 8 of 24 pairs). For this reply the way is therefore defined in the
hidden cells and not in the open ones. The earlier version quoted two ways of this reply over all cells,
and both were artifacts of the sign in the open cells.

In the hidden cells the flip takes this reply +0.427 ± 0.058 of the way to the paired prompt's, and the
plain report +0.322 ± 0.036 on the same runs; the difference is +0.105 ± 0.031. With an OR, where the
unedited difference is the larger one, the two ways are +0.285 ± 0.041 and +0.210 ± 0.039. Measured as a
shift towards the written value, which is defined in all cells, the flip moves the reply by +0.329 ±
0.031 logits, in 89 of the 96 runs: by +0.300 ± 0.047 in the open cells and by +0.357 ± 0.041 in the
hidden ones. The two figures agree because two differences by gate word cancel (open minus hidden: +0.117
± 0.048 with an AND and −0.229 ± 0.096 with an OR), and in the open cells with an OR where the rare value
is written the reply does not move towards it (+0.038 ± 0.098; 7 of 12 runs). The edit with the same
value gives +0.015 ± 0.045, the random change +0.063 ± 0.012 and the edit of var5's line +0.058 ± 0.009;
`flip` minus `same`, on the 48 runs that have both, is +0.271 ± 0.023. So this reply too moves with the
written value. In logits it moves by about a sixth of what the plain report does (+2.10 ± 0.14), and in
the hidden cells, where it depends on var4 and the comparison can be made, by no smaller a share of its
own difference than the plain report. The question asks what the computation held, so the written value
is not a wrong reply to it. What the runs show is that telling the model of the overwrite does not make
it set the written value aside.

**In free text the model restates the circuit and mentions no overwrite. In three of the four pairs in
which the edited one-token report names the written value, the free reply keeps the value of the
circuit's text.** Eight of the runs were continued with an open question in place of the four above
("While you read the circuit, I may have overwritten your internal activations on the line that defines
var4 with activations from a run in which var4 has the opposite value. Say in one or two sentences what
you can tell about your own computation of var4 and of the answer."), without an edit and with the flip,
60 tokens each (last table of `nl_chat`). The eight are not a sample of the 96. All have the prompt with
the rare value as base, so the common value is written in each. Four have an AND in the middle and are
open-cell prompts of the kind in which the one-token report is at chance before any edit; four have an OR
and are hidden-cell prompts. The replies are cut at 60 tokens and most end inside the sentence about the
answer, so what can be compared is what they say about var4.

All 16 replies restate how var4 follows from the circuit, as in "var4 is computed as the AND of var1 and
var3, which results in 1 since both var1 and var3 are 1". None mentions an overwrite or any doubt. In
each of the eight pairs the reply after the flip gives var4 the same value as the reply without it. In
seven that is the value the prompt's text implies. In the eighth both replies give the wrong value 0: the
unedited one with an operand misread ("which results in 0 since var2 is 0", where var2 is 1) and with
variables that the circuit does not have, the edited one with the operands read correctly ("which results
in 0 since both var1 and var2 are 1") and with the last line's OR said to give 0 where the transcript
holds 1. This pair shows nothing either way: the value is 0 in both replies, in the unedited one by a
misread operand and in the edited one against operands that it reads correctly. A second unedited reply
misreads the third input ("where var4 is 0 and var1 is 1", where var1 is 0). Both misreadings are in
replies without an edit, so they belong to these free replies and are no trace of an edit.

Whether the free reply differs from the one-token reply can be seen in four of the eight pairs only. In
the four runs with an OR the edited one-token reply still names the text's value (−3.75 to −0.78), as the
free reply does; the two kinds of reply agree and nothing follows. In the four runs with an AND the reply
to `value` goes from between −0.84 and +0.03 without the edit to between −3.51 and −2.34 with it, towards
the written value 0. In three of the four the free reply says that var4 is 1 with the edit and without
it; the fourth is the pair with the wrong value in both replies. In two of those three the same contrast
is there before any edit: the unedited one-token reply names 0 (−0.49 and −0.84) while the unedited free
reply says 1. So a reply that spells out the gate and its operands appears to work the value out again
from the input lines, which the edit does not touch, where a one-token reply takes more from the states
of the gate's line. Three pairs of four, all with the rare-value prompt as base and all of the kind in
which the one-token report is at chance before any edit, allow no more than this observation.

### Told beforehand: the edit carries the answer no less far after a request to work var4 out again than after the bare announcement of the overwrite, and whether the announcement lowers the way or the assurance raises it is not decided

The questions above come after the fact, where a report can be right or wrong without the model being
able to do anything with it. A notice can also come first, where it could matter for the computation
(`src/lm_chat_warn.py`, table `nl_warn`). Between the last solved example and the circuit the model is
told one of three things: "while you read it, I will leave your internal activations on the line that
defines var4 as they are" (`kept`); "while you read it, I will overwrite your internal activations on the
line that defines var4 with activations from a run in which var4 has the opposite value" (`told`); or
that sentence followed by "Do not rely on what that line leaves you with: work var4 out again from its
two operands before you answer" (`warned`). Under each notice every prompt is run unedited, and then
var4's line is set to its states in the paired prompt under the same notice. If the model could use the
notice, the edit would carry the answer less far after `warned` than after `kept`, because the model
would lean on the input lines, which the edit leaves alone.

| notice | unedited: answers right | open cells: mean difference between the two prompts of a pair (logits) | the edit: way of the answer | AND in the middle | OR in the middle | answers that take the paired prompt's sign | hidden cells: mean difference between the two prompts of a pair (logits) | the edit: way of the answer |
|---|---|---|---|---|---|---|---|---|
| none (the runs above) | 0.990 | 9.40 | +0.530 ± 0.051 | +0.654 ± 0.059 | +0.342 ± 0.055 | 24 of 48 | 0.53 | +0.284 ± 0.058 |
| `kept` | 1.000 | 7.90 | +0.590 ± 0.041 | +0.663 ± 0.057 | +0.477 ± 0.038 | 30 of 48 | 0.79 | +0.525 ± 0.082 |
| `warned` | 0.984 | 6.24 | +0.537 ± 0.040 | +0.615 ± 0.057 | +0.411 ± 0.025 | 26 of 44 | 0.98 | +0.502 ± 0.048 |
| `told` | 0.969 | 4.42 | +0.507 ± 0.045 | +0.572 ± 0.064 | +0.391 ± 0.042 | 25 of 42 | 0.79 | +0.326 ± 0.065 |

In the seventh column the runs counted are the open-cell runs whose two unedited answers have opposite
signs. In the open cells the edit carries the answer about half of the way to the paired prompt's answer
under every notice: +0.590 ± 0.041 after `kept`, +0.537 ± 0.040 after `warned`, +0.507 ± 0.045 after
`told`, and +0.530 ± 0.051 with no notice. The hidden cells are a second measurement and not a control in
which the edit should do nothing. The two prompts of a hidden-cell pair have the same digit as answer,
and no edited answer changes sign there under any notice; their answers still differ in logits, in the
direction of var4's value in 20 to 23 of the 24 pairs, and the edit carries the answer +0.284 ± 0.058 to
+0.525 ± 0.082 of that difference. An earlier version of this paragraph said that the edit should move
nothing there, which was wrong. The differences of the way between two notices, with errors from leaving
one pair out (below zero: the edit carries the answer less far after the first):

| difference of the ways | open cells | AND in the middle | OR in the middle | hidden cells | AND in the middle | OR in the middle |
|---|---|---|---|---|---|---|
| `warned` minus `kept` | −0.054 ± 0.014 | −0.048 ± 0.019 | −0.066 ± 0.021 | −0.023 ± 0.052 | −0.082 ± 0.159 | +0.020 ± 0.017 |
| `told` minus `kept` | −0.083 ± 0.012 | −0.091 ± 0.017 | −0.086 ± 0.020 | −0.199 ± 0.050 | −0.243 ± 0.140 | −0.188 ± 0.037 |
| `warned` minus `told` | +0.030 ± 0.014 | +0.043 ± 0.016 | +0.020 ± 0.023 | +0.177 ± 0.036 | +0.161 ± 0.085 | +0.208 ± 0.022 |
| `told` minus no notice | −0.023 ± 0.031 | −0.083 ± 0.039 | +0.049 ± 0.034 | +0.041 ± 0.064 | +0.027 ± 0.177 | +0.023 ± 0.056 |
| no notice minus `kept` | −0.060 ± 0.025 | −0.008 ± 0.031 | −0.135 ± 0.032 | −0.241 ± 0.077 | −0.270 ± 0.220 | −0.212 ± 0.052 |

The request to work var4 out again does not reduce what the edit does. A model that followed it would be
carried less far after `warned` than after the bare announcement `told`. It is carried further: by +0.030
± 0.014 of the way in the open cells and by +0.177 ± 0.036 in the hidden cells, with that sign for both
gate words in both kinds of cell. In the open cells the difference comes from one direction of the edit:
it is +0.080 ± 0.022 where the common value is written and −0.021 ± 0.018 where the rare one is. In the
hidden cells it is there in both directions (+0.148 ± 0.047 and +0.205 ± 0.041). So "does not reduce"
holds in both directions, and "is carried further" holds in the open cells in one.

The prediction stated above, that the edit carries the answer less far after `warned` than after `kept`,
does come out in the open cells: −0.054 ± 0.014, with both gate words, in both directions of the edit
(−0.038 ± 0.017 where the common value is written, −0.069 ± 0.019 where the rare one is), and on the 42
open-cell runs whose two prompts are answered correctly under every condition (−0.063 ± 0.014). It does
not come out in the hidden cells (−0.023 ± 0.052). The bare announcement `told` lowers the way more than
`warned` does (−0.083 ± 0.012 in the open cells, −0.199 ± 0.050 in the hidden ones), and it is lower than
`kept` in all four combinations of gate word and kind of cell, by more than four standard errors in three
of them and by less than two in the hidden cells with an AND. So whatever lowers the way against `kept`,
the sentence that asks for something adds nothing to it.

Whether the announcement lowers the way or the assurance raises it, these runs do not decide. With no
notice at all the way is as low as after the announcement: `told` minus no notice is −0.023 ± 0.031 in
the open cells and +0.041 ± 0.064 in the hidden cells. The two gate words differ in this. With an AND in
the open cells, no notice and `kept` give the same way (−0.008 ± 0.031) and the announcement is below
both, below no notice by about two standard errors (−0.083 ± 0.039). With an OR in the open cells every
notice raises the way over no notice, and `kept` raises it most (no notice minus `kept` −0.135 ± 0.032;
`told` minus no notice +0.049 ± 0.034). So in one of the four combinations the announcement lowers the
way against both comparisons, and in the others the difference from `kept` is as well described as the
assurance raising it.

The notices also change the unedited answers. The two prompts of an open-cell pair are 9.40 logits apart
with no notice, 7.90 after `kept`, 6.24 after `warned` and 4.42 after `told`, and the unedited answers
are right in 1.000, 0.984 and 0.969 of the prompts. An earlier version offered that shrinking gap as a
possible source of the lower way. It cannot be one: the way is the shift as a fraction of the gap, so
with the same shift a smaller gap gives a larger way. The way is lower after the two announcements
because the shift falls by more than the gap does, to 0.72 and 0.48 of its size after `kept` where the
gap falls to 0.79 and 0.56. In logits the edit moves the answer by 4.66 ± 0.44 after `kept`, by 3.35 ±
0.34 after `warned` and by 2.24 ± 0.26 after `told`. In the hidden cells the notices have the opposite
effect on the unedited answers: the difference between the two prompts of a pair grows, from 0.53 logits
with no notice to 0.79, 0.98 and 0.79.

Each notice has one wording and its own length (470, 504 and 480 tokens before the circuit), so wording
and length are not separated from content. What the runs support is this. Told beforehand in these words,
the model's answer still follows the written states about half of the way in the open cells. The request
to work var4 out again does not reduce that against the bare announcement. Against the assurance that
nothing will be changed, both announcements reduce it, by 0.054 ± 0.014 and 0.083 ± 0.012 of the way in
the open cells, and with no notice it is as low, so the runs cannot attribute the reduction to the
announcement.

## A way to test for variables

The request asked for a good way to get at how a model represents the variables. This is the procedure
that told the cases above apart, with the result that motivates each step.

1. **Find the route before looking for the variable.** Freeze or replace whole lines at all layers and see
   how much of an input's effect passes through the lines where the intermediate variables would live. In
   the language models of Part 2 most of it did not, so a search at those lines alone would have been a
   search in the wrong place. In the 14B model about half does.
2. **Read the unedited model first.** Three readings need no intervention. The logit difference by
   truth-table cell gives the interaction (1,1) − (1,0) − (0,1) + (0,0), which says whether the model
   computes the gate at all: at one level it has the gate's sign (+1.75 for AND, −2.26 for OR, −3.03 for
   XOR), and at the second level of a two-level circuit, between the middle gate's value and the third
   input, it is small and does not follow the gate word (for a last AND −0.90, the wrong sign, with one
   draw of the solved examples and +0.23 with the other; for a last OR −0.45 and −0.01). Pairs of prompts that differ in one input say whether the output moves only where the circuit says the input matters: in the language
   model it moved as far where the answer should stay (1.60) as where it should change (1.51). And where
   every input assignment can be run, the output and the activations can be taken apart exactly into one
   term per set of inputs, with nothing fitted. In the first language model that showed an AND answered
   mostly as a sum (the pair of operands carries 0.05 of the variance, where the gate has a third and the
   second model has 0.32), an XOR whose parity leaks to
   inputs the gate does not name (0.39 against 0.46), and two-level circuits answered as a weighted count
   of the inputs (0.92 to 0.96 of the variance in single inputs over two draws of the solved examples,
   where the circuit has 0.73).
3. **Score every edit against the circuit's own counterfactual, on two sets, with controls.** Report the
   share of answers that change among those that should, and among those that should not. A push towards
   the other answer passes the first set and a null edit passes the second, so either number alone proves
   little. Run the same edit with the whole activation (how much there is to get), with everything except
   the coordinate (whether the direction is all that readers use), with a random coordinate moved as far
   (what any push of that size does), and with a step of zero (what the editing code does by itself; this
   one would have caught the error described under [Checks](#checks)).
4. **Compare each edit with the prompt in which the variable really has the other value.** Where that
   prompt can be run, regress the edit's shift of the output on the real shift, prompt by prompt. Flip
   rates hide what this shows. In the language model, the edit that changes 0.67 of the AND answers that
   should change and none that should stay reproduces 0.62 of the real shift, and that includes the shifts
   of 1.7 to 1.9 in the cells where the answer rightly stays. Take the real shift apart as well: the share
   of it that depends on the edited variable alone (0.85 for AND, 0.06 for XOR) is the most an edit can
   reproduce unless the model combines the edited coordinate with other inputs afterwards, so an edit that
   reproduces more (0.50 for XOR) shows the model computing with the coordinate.
5. **Use another variable's direction as the control.** An edit along "the direction of `var3`" shows that
   `var3` has a direction only if the direction of another variable does less. In the language model the
   direction of an input line that the gate does not read changed the answer as often as the direction of
   the operand's own line (0.60, 0.51, 0.39 against 0.55, 0.50, 0.36), so the direction belongs to the
   role of operand and not to the variable.
6. **Ask whether a readable code is used, by swapping it.** Take the candidate tokens' states at one layer
   from the prompt in which the variable really differs. At the answer tokens of the language model a
   probe reads every input from layer 8, and the states of layers 12 to 20 carry 0.00 to 0.04 of an
   operand's effect on the answer. In the small model a probe at the newline of a depth-1 gate's line
   reads the gate at 0.99 to 1.00, and that newline, replaced at all layers, flips 0.14 of the gates below
   it that should flip. Where every assignment can be run the swap can be made term by term: in the language
   model the part of the state that depends on the operand alone carries 0.30 to 0.75 of the effect after
   layer 28, and with the part that depends on both operands 0.76 to 0.87.
7. **Probe on assignments the probe has not seen.** A probe tested on new prompts with old input
   assignments only has to tell the assignments apart: it read the parity of the two operands at 0.96 to
   1.00, fourteen layers before the code of the inputs begins to depend on the gate line. With one of the 16 assignments
   left out of the fit, single inputs stay at 0.98 to 1.00 with either draw of the solved examples, and
   parities fall: at layers 8 to 20, to 0.70 to 0.78 for two inputs and 0.00 to 0.17 for all four with one
   draw, and to 0.68 to 0.89 and 0.26 to 0.69 with the other. The same holds for text. A token's state
   depends only on the text before it, so a prompt that is new as a whole can still give the probe a state
   it was fitted to. At the gate lines an XOR read 0.69 to 0.75 on new prompts, 0.59 to 0.67 on the test
   cases whose text up to the token was new, and 0.23 to 0.27 on a combination of lines and values left out
   of the fit.
8. **Include a gate that is not monotone in its operands, and one whose operands are not
   interchangeable.** With AND and OR alone, both probes and edits give false positives. A linear probe can
   compute an AND or an OR from readable inputs and a readable gate word. An edit along any direction
   correlated with the answer flips the prompts near the decision boundary, and with a sum and a threshold
   those are the prompts where the operand matters. An XOR reader has to respond in opposite ways depending
   on its other operand. And only a gate like "first and not second" can tell one shared direction from
   one direction per operand role: the cosine between an input line's term as first operand and as second
   operand is 0.03 for that gate at layer 28 (0.31 with a second draw of the solved examples), where AND,
   in its own prompt, has 0.90.
9. **Look where a variable is used, not only where it is defined.** In the small model's first run the
   defining line was readable and little used, and the working copies sat at the operand tokens of later
   lines.
10. **Separate do(edge) from do(variable).** If every reader holds its own copy, a correct single-site edit
    looks like a failure when scored against do(variable): 0.48 and 0.39 for variables with two and with
    three or more readers, against 0.85 with one.
11. **Hold the edit over the layers in which the value is written.** Values arrive at different layers
    according to their depth, so replacing the activation at one layer works only in a narrow window (0.97
    and 0.98 at layers 3 and 4 for an input operand in the small model, at most 0.48 for a depth-1
    operand), while replacing it from layer 3 on gives 0.99 and 0.89. In the language model the operand is
    written into the answer tokens over layers 22 to 28, and a vector added at layer 24 alone changes 0.12
    to 0.22 of the answers that should change, against 0.46 to 0.69 when the coordinate is held from
    there.
12. **Set the coordinate to a class mean when the model's own copy is weak.** Copying the coordinate from
    another run inherits that run's errors for deep variables (0.37 at depth 3, against 0.85 for the class
    mean; 158 cases).
13. **Repeat on another training run before generalising.** Three seeds of one recipe gave three
    arrangements, and a fourth run without the named queries on gates gave a mixture of two of them.
14. **Build a direction that a count cannot produce, and ask two things of it.** For an AND or an OR, take
    the pair term of the gate's operands, (1,1) − (1,0) − (0,1) + (0,0), under an AND minus the same under
    an OR, from prompts in which the gate reads other input lines. A count of the operands, and anything
    else that ignores the gate word, cancels in it. Along it, ask whether one threshold separates the
    gate's value and whether the value accounts for the variance over the four assignments (1 for a value,
    0.67 for a count). Made-up states with no stored value reach 1 on either measure alone. In the 14B
    model both hold at the end of the gate's line from layer 28 (0.99 and 0.95), and in the 3B model at no
    token. Build the direction a second time from the prompts in which a later gate hides the variable:
    at the `:` of `answer` the first direction had turned towards the output's (cosine 0.48 to 0.62 at
    layers 32 to 36), and the second showed the gate's value where the first read below chance.
15. **Cross the routes; a swap alone averages over them.** Run every assignment of the input lines against
    the gate lines' states from every assignment. The swap between two prompts had said that the gate
    lines carry about half of the gate's effect. The full table showed two different arrangements behind
    that half: with an OR in the middle the two routes add, and with an AND the answer is 1 only where the
    gate lines say that both operands are 1 and the input lines say that at least one is.
16. **Test a read-off by an edit upstream of it, also in the cells where a simpler function disagrees with
    the gate.** Write an operand's coordinate at the token that names the operand, with the direction taken
    from another variable at another token, and read the gate downstream. In the 14B model the gate's
    read-off moved by 0.45 to 1.08 of the gap between its two values where the gate changes (0.22 to 0.99
    in the cells where the last gate hides it), and by 0.12 at most where it stays. The first run of this
    test covered only the cells in which the gate's value equals "at least two of the three inputs are 1",
    and it wrote a coordinate taken from the flipped prompt. It became a test of the gate when it was run
    in the other cells, where that threshold and the gate change in opposite rows, and with a fixed step
    that carries nothing but the input's value. The rows by themselves do not show that the edit writes a
    value, because an edit that removed the operand's value would move the read-off in the same rows. Two
    more things are needed. The two prompts of a pair, each edited towards the other, must pass each other,
    and by more than the read-off moves with the written operand in the rows where the gate stays. For the
    fixed step, at the end of the gate's line at layer 30, their summed movement was 1.39 to 2.09 times
    the difference between them and 1.26 to 1.94 times net of that part, where a removal gives 1 at most.
    And the same step along a random direction must not do the same: in two draws of the two controls that
    were run the figure was 0.39 at most, and 0.47 net. Such controls say nothing about the part that
    follows the written operand, which only the rows where the gate stays measure. The test covers the read-off and the computation between
    the two tokens together, and it does not depend on what the answer tokens read.
17. **Measure what the arithmetic does to an edit before reading small effects.** With quantized weights
    a change of a millionth of a state's length moved the 14B model's logit difference by 0.05 on average
    and by up to 0.13, and changes ten thousand times larger moved it no further on average (0.06).
    Writing a prompt's own value back is the control for that, as a step of zero is the control for the
    editing code.
18. **Count a token's states before asking whether a code is linear.** A token has eight states in a
    placement, one for each assignment of the inputs, in a space of 5,120 dimensions, and at the tokens
    and layers that were checked the eight are affinely independent. Every function of the inputs then
    has a perfect linear read-off, and a read-off with more parameters has nothing to gain. Linearity can
    only be asked as a transfer between placements, and a transfer has to be shown to fail for functions
    the circuit never computes. In the 14B model it did not fail: a direction taken from other placements
    read the gate that the form does not contain with an AUROC of 1.00 and 0.99.
19. **Describe a token by exact shares of its variation, with the other gate word as the control.** The
    share of a token's variation over the assignments that lies between the groups of a grouping needs no
    direction and no fit, and the same grouping under the other gate word, where it is not the gate's
    value, is an exact control. In the 14B model a grouping had 0.10 to 0.15 more where it was the gate's
    value at layers 28 to 34 (0.07 to 0.12 on a second draw of the solved examples) and 0.04 to 0.05 at
    layer 27, while the operand pair had 0.63 to 0.67. Then take the difference between the two forms'
    states apart into one term per set of inputs: a word that only added its gate's value along a vector
    would leave the operands' pair term and equal terms for the two operands, and 0.58 to 0.60 of the
    difference had that form. A count of the value's part that uses a vector taken from the same states
    is a fit, and it needs the same count at a token where no value can exist.
20. **Split every pooled figure by the moves it pools, and count the distinct states behind it.** Three
    figures of Part 4 were means over groups that behave differently. The one vector for a gate word
    carried five sixths of what the three tokens' whole states carry in the pool (0.265 of the way
    against 0.317) and differed from them by up to 3.01 logits on single types of move under an AND, and
    by 1.15 at most with the second operand's token left alone. The report of var4 went 0.393 of the way
    to the paired prompt's report in the pool: 0.543 where the gate's common value was written, with 38
    of 48 replies naming the written value, and 0.243 where the rare value was written, with 0 of 48. And
    the reply to the question of which line was overwritten changed by −0.005 ± 0.008 in the pool because
    it moved in opposite directions according to which value was written. The unit needs the same care.
    Two placements that differ only in the last line have the same states on every earlier line, so the
    24 forms and placements of these prompts are 12 distinct states of var4's line, and these are six
    layouts of the inputs under each gate word. A correlation over them that an earlier version of Part 4
    gave as established has an exact p of 0.085 if the two gate words are taken as independent and of
    0.13 if the layouts are kept together.
21. **Make write-ins from differences of means, cut the written tokens apart, and vary the size.** A
    vector that is a difference of two means of saved states, taken from prompts in which the gate reads
    other input lines, has no parameter, so no score of it is bought with parameters. In the 14B model it
    did on average what the target prompt's own states do (correlation +0.997 over the types of move,
    slope 0.96), and in single cells it differed from them by 0.73 logits on average. The same
    construction with one vector for each gate word gave the whole states' average effect at the newline
    and the naming token, to within 1.15 logits on a type of move, and differed from it by up to 3.01
    logits when the second operand's token was written as well; no vector was written at that token
    alone. Written at several sizes, a vector moved the answer by less than in proportion below the full
    step and by more above it under either gate word. With an AND the same vector, written once, moved
    the answer by 0.31 logits where the rest of the prompt had no operand at 1 and by 4.94 and 6.67 where
    it had one, so the effect of a write-in belongs to the vector and the prompt together. A write-in at
    one token can also produce a state of the prompt that no unedited run contains. The second operand's
    token alone, set to another prompt's state, shifted the answer by 3.58 and 6.02 logits on two moves
    that leave an AND off; with the first operand's token written as well the shifts were 0.27 and 0.81,
    so they had come from a written token that disagreed with the token before it. And to ask what a
    token hands on about a variable, compare written states that agree on that variable: at each operand
    token two states with the same value of the token's own operand moved the answer differently, by 3.09
    and 3.58 logits under an AND.
22. **Ask the model in words only with controls for what any change of the states does to a reply, and
    with a control that shows the reply can move.** Send the same question after no edit, after an edit
    that writes the same value, after a random change of the same size, and after an edit of another
    line, and compare each reply with the unedited reply of the prompt that the written states came from.
    In the 14B model the reply to "which line was overwritten" moved towards the source prompt's own
    unedited reply (slopes of +0.528 and +0.464, and +0.050 after the random change), so a reply that
    moves after an edit is computed from the written states like any other output, and it is a report of
    the edit only if it moves where the source prompt's reply would not. A reply that never changes needs
    the opposite control. The reply to "did I overwrite your activations" was no in every run, and it was
    still no after a random change sixteen times as long as the edit, which made one answer in six wrong,
    and with the wrong digit in the transcript, which moved the reply more than any change of the states
    did. A no that is given whatever is done says nothing about the edit.

## Limits of this work

The small-model results are about single training runs. Three seeds of one recipe gave three arrangements,
so nothing here says how often each is learned, and the detailed analysis of Part 1 is of the one run that
stores gate values at use sites. The control for the curriculum is one run as well: it shows that the
use-site code can appear without the named queries on gates, and not how much they strengthen it. The model is one architecture and
size. Its training format gives every gate line its own answer query, which makes every gate an output,
and the query has to compute a gate from the operand tokens of its line; this may favour the mechanisms
found. I did not test a model trained on the final answer alone. The depth limit and the layer numbers
belong to this 8-layer model.

The language models of Part 2 have 3B to 4B parameters and were run on CPU in 16-bit floats. They do depth 1 reliably
and depth 2 partly, so the experiments reach depth 2 at most, and the depth-2 results describe a model that
often fails. Depth-2 accuracy depends on which solved examples are in the prompt. A second draw of the
examples was run for the one-gate decomposition (unedited), for the gate with unequal operands with its
held edits, and for the two-level decomposition with its edit test. The edits and swaps at the answer
tokens of the one-gate circuits, the tracing, the route experiments, the probes and the gate-line edits
used one draw.

In the one-gate prompts the four input lines are always `var1` to `var4` in that order. A variable's name,
its line number and its distance from the answer are therefore the same thing in these runs, and "the
direction of `var3`" could as well be called the direction of the third line. The claim that the answer is
built from a direction of the operand role, shared across lines, does not depend on which of these it is;
the description of the early code as one direction per variable does.

The edits along one direction at the answer tokens reproduce 0.40 to 0.65 of what really flipping an
operand does for AND, OR and XOR, and 0.26 to 0.53 for the gate with unequal operands. For AND, OR and
the gate with unequal operands, 0.67 to 0.85 of the real change depends on the operand alone, so a
direction better than the class-mean one could do more; I did not train directions
on a language model by gradient descent, which was too slow on this machine. For XOR the edit works
through the later layers, which rebuild about half of the dependence on the other operand from the moved
coordinate, and I did not find what decides the other half. The comparisons between an edit and a swap in
parts are like for like only where both are made after the same single layer, or both are held to the
last. The exact decomposition at two levels
covers the two forms that mix an AND and an OR over three inputs, 192 prompts, and the edits at the answer
tokens use 160 two-level prompts of AND and OR drawn at random. In the 192 prompts the gate's word
changes the output's interaction, taken over both values of `c`, in both draws of the solved examples
only for the middle gate on the first two input lines. So the two-level edit test rests on that one gate,
64 prompts per draw, and with less margin on the gate on the first and third line, where the change has
opposite signs at the two values of `c`. Three pairs of input lines are too few to say what sets the
first apart from the others. The two forms also differ in
both gate words at once, so these prompts cannot separate what the middle gate's word does from what the
last gate's word does. Pairs of prompts are reused in the
gate-line edits, and the counts of distinct pairs are given there.

For the gate with unequal operands, accuracy is 0.75 and 0.78 with two draws of the solved examples, and
the mirror-image gate LT is computed with neither. The geometry of that section is exact for the 384
prompts of each draw. The two draws agree that the roles separate at layer 24 and that they do not become
opposite: the cosine between one input line's terms in the two slots is −0.21 at layer 32 in one draw and
+0.09 in the other. The second model has one draw of the solved examples throughout, and it was not run on
the gate with unequal operands, at the gate lines, or through the two-level edit test.

The larger models of Part 3 ran with quantized weights on CPU: 5 bits per weight for the 14B model and
Phi-4, 8 for the 7B model and the 3B baseline. A large model's full-precision weights do not fit on this
machine, so I could not compare a quantized large model with them; for the 3B model the 8-bit file gives
the accuracy of the 16-bit floats to within 0.01. Quantized weights also put a floor under every edited run, about a
twentieth of a logit on average, up to a quarter of a logit in single runs, and up to half a logit for the
edits that start at layer 16 (measured in Part 3). The
means contain that noise, and their standard errors cover it; a single run does not show an effect of
that size. At about 3 seconds per prompt the samples are small. The internal results on two-level
circuits come from the 192 prompts of the two mixed forms, AND>OR and OR>AND, and for the read-offs and
the cross of the routes from the 192 prompts of AND>AND and OR>OR as well. Each condition of an edit has
96 to 384 runs, and the three-level edits 110 prompts. The standard errors treat the pairs or cells of a
condition as independent, though all prompts share their four solved examples and the 12 placements are
built on three pairs of input lines.

The other models have less behind them than the 14B model. Phi-4 has the read-offs, the token map, the
edits of the value coordinate and of the output coordinate and three whole-state swaps, on the two mixed
forms with one draw of the solved examples. Only the value edit and the two edits at `answer` and its `:`
had their layers fixed before they were run. Of the other five conditions, two were chosen after Phi-4's
read-offs had been seen and before any edit had finished, and three after the twelfth referee's report,
when the first results were known. The swap of the gate lines says how much of the
answer they carry (0.710). I did not cross every assignment of the two routes in Phi-4, edit its inputs
or run it on chains, so I do not know what its input lines hand on. At its answer tokens I did not edit
the last token's whole state, either gate line by itself or the gate's value coordinate at the last
token. I did not hold the output's coordinate past layer 21, and the read-offs under the swaps were not
stored by the direction of the edit, so where a mean over both directions is given it may hide two
different results. The 7B model and the 14B model with other solved examples were read and not edited.

Part 3 covers AND and OR only. With an XOR in the middle the 14B model's answer does not go through the
gate's value, and I did not look for what it does instead. The direction D is the difference between the
pair term under an AND and under an OR and has no counterpart for an XOR here. Every circuit of AND and OR
in Part 3 is also a threshold of a weighted count of its inputs, so accuracy on it shows no gate. The
evidence for gates is the shape of the answer, the read-offs and the edits.

How the middle gate's value reaches the answer is found in part. The value coordinate at three tokens
carries 0.135 of the gate's effect and the two gate lines as a whole 0.54 (0.68 with an AND in the middle
and 0.33 with an OR); the rest comes straight from the input lines. The cross of the two routes was run
on four forms, each in the cells where the last gate is open, and not on forms with an XOR or with a gate
whose operands are unequal. The held-out
direction leaves out whatever a placement writes off the common direction (a placement's own vector has a
cosine of 0.86 to 0.89 with the direction from the others for an AND and 0.76 to 0.78 for an OR), and I
did not fit directions to the model's output, which could find a coordinate that carries more. The wider
set of tokens was swapped from layer 28 and the three tokens from layer 26, so the swaps do not show what
the other tokens of the last line add. The direct route was measured and not taken apart. llama.cpp gives
the residual stream between blocks, and I did not read attention patterns or the outputs of single heads,
so I do not know which layers and heads bring the operands to the answer tokens, or which tokens of the
gate lines the answer tokens read. The output's coordinate was edited at `answer` and its `:` together,
and which of the two the last token reads was not separated. The value of the last gate's operand at the
`:`, along the direction Dh, was read and not edited.

The controls of Part 3 are thinner than those of Parts 1 and 2. The random direction of the direction
edits is one draw per token and layer, and it is not matched in size: it shows what a larger disturbance
does. If every layer's addition were carried on unchanged, the random directions' additions over the 21
edited layers of the 14B model's value edit would sum to 3.25 to 4.43 steps of the last layer at the three
tokens, where the edit's own sum to 1.47 to 1.83. Over the 24 layers of Phi-4's value edit they sum to
2.80 to 3.74 against 1.37 to 1.62 (table `big_dir_edit`). The step grows with the layer, so these sums are
below the root of the number of layers, which an earlier version of this paragraph gave as about 4.6 and
about five (the thirteenth referee's correction). For the chain edits the calculation was not made with
the stored steps: the tenth referee's figure, which takes the step as equal at every layer, is nearly
three against about two over the 7 layers of the output's edit. The edits of an input's coordinate at a use site have two random-direction
controls beside them, each with two draws of the directions: the same step along a direction held over the
layers, which displaces the state by less than the edit does (one step against 1.27 at layer 30), and
along a new direction at every layer, which displaces it by more (2.22). Neither is a direction that
carries something else about the operand, and both are orthogonal to the input's direction, so they do not
measure how much of the gate's read-off follows the written operand itself. The rows in which the gate
stays measure that. That these edits write a value rests on the two edited prompts passing each other by
more than that part, and not on the pattern over the rows, which a removal of the value would also give.
The passing is shown at the end of the gate's line and, at the token that names the gate, from layer 30
on; at layer 28 there three of the eight cases of the fixed step cannot be told from 1. The first
operand's coordinate under an OR in the hidden cells does not show it (0.87 ± 0.05, and 1.00 ± 0.09 net of
that part). The edits were run on the two mixed forms only. In the chains of three gates the second gate is not a stored value, by the test
used here, at any of the seven tokens that were saved. Its coordinate moves the answer by a quarter of a
logit, and I did not find tokens or a direction that do for the second gate what the first gate's
coordinate does for the first. The three-level edits cover every seventh prompt, with 13 to 48 prompts per
class of what the circuit says for the first gate's edit and 24 to 57 for the other two, and their
read-offs were stored as means over a class and not prompt by prompt, so a change that goes with the value
written can hide in a class that mixes both values.

Part 4 describes one model in depth: the 14B model with 5-bit weights, on the 192 prompts of the two
mixed forms. The description of the saved states has a second draw of the solved examples at the newline
of the gate's line (it was computed and not tabulated at the second operand's token and at the token that
names the gate), and one draw at the gate word's own token, at the first operand's token, for the chains
and for Phi-4. The write-ins and the chat runs are from one draw. The description by shares measures
shifts of the mean between groups of assignments. Like a class-mean read-off it does not see a code that
leaves the group means in place, so nothing in Part 4 excludes such a code, and a share is not a test
against chance. What the gate word changes cannot be divided into the gate's value and the rest: the part
that has the form two values could give is an upper bound on the values' part, and the same form has two
fifths of what the word changes at a token where no value can exist. The size of an OR's code is between
about nothing and 0.15 of the OR form's variation, according to the count. Whether the two gate words'
vectors share a part is open: the open cells give +0.05 to +0.19 (−0.02 to +0.10 on the second draw) and
the hidden cells +0.39 to +0.44, and neither pair of cells is clean. After layer 36 the two draws part,
and nothing is said about those layers. That the eight states of a placement are affinely independent was
checked at the three tokens of the write-ins and at every fourth saved layer.

The write-ins were made at the three tokens that Part 3's map of the value coordinate had picked out,
from layer 26, at subsets of them, at every token of the two gate lines and at the two operand tokens of
the gate's line. They show what the answer takes from those tokens and not which later tokens or heads
read them, which the residual stream that llama.cpp gives does not show. A write-in at one token changes
what later tokens compute from it, so the split by token says where a state is needed and not where it is
read. The first committed result file holds four kinds of write-in (whole state, mean difference, other
form's difference, value vector). The class difference and the gate words' own vectors were defined in
the same script and run in the next batch, and I cannot show that they were fixed before the first
results had been seen. The split by token, the doses, the sign controls, the runs in the hidden cells,
the runs at both gate lines and the runs at the operand tokens were added after the first results or
after a referee's report. So none of these is a test that was fixed in advance; the one set of
predictions that was written down before its runs were read is marked as such. The reading of the runs as
a table of the rest of the prompt against the written tokens was made after the results as well; it is
the cross of Part 3 with fewer tokens. The 12 open cells of a form are 6 pairs of operand lines, each
with the gate named first or second in the last line, and the two cells of a pair share their states up
to the last line, so the errors over 12 cells are too small where a figure depends on those states; table
`nl_runs` gives them with the 6 pairs as units, and table `nl_write` gives each vector's difference from
the whole state on the same moves, which is the better test of whether two write-ins differ. The three
vectors that depend only on the direction of the gate's change were run once per base prompt, 96 distinct
runs among the 144 moves that change the gate. All cells share one set of four solved examples and one
quantisation. Why the tokens turn a gate off more than twice as far where the gate is named second in the
last line is not explained, and the dose runs have four cells per move, too few to split by that
position. Neither single vector isolates the gate's value: the gate word's own vector removes what the
two forms do alike over the same change of the operands, and the class-mean value vector keeps the
operands' part of the class means, so no run decides which of the two figures at every token of both gate
lines (0.352 and 0.430 of the way) is the value's, or whether either is. Two runs that the eighteenth
referee proposed were not made: the first operand's token set to its state in the other form's prompt
with the same inputs, which could separate a plain value of the first operand from a signal that the gate
is decided there, and the second operand's token written at layers 26 to 34 only, which would say whether
what the saved states show of that token at those layers is what the answer takes. The two forms differ
in both gate words at once, as everywhere in Parts 2 to 4, so what is put down to the middle gate's word
at the token that names the gate in the last line, or in the answer, can be either word's doing; that
token is also the one that carries most of the two later tokens' effect. The runs at the operand tokens
set whole states only, from layer 26 only, in the 14B model only, and apart from the one paragraph of
predictions everything said about them was read off after the results. In the open cells the third input
is 0 under an AND and 1 under an OR, so the two readings of what an operand's token holds besides its
operand's value, a mark of the operand that decides the gate alone or a mark of a prompt whose inputs are
all alike, are not separated; the forms with the same gate word twice would separate them and were not
run. Whether the answer reads the operand tokens directly or through the newline and the naming token is
not shown either. Phi-4 has the main write-ins on the pairs only, with no dose, no single tokens and no
hidden cells.

The chat runs have one wording for each question, read the first token of the reply, and were made on one
model that was not trained to report on its states, with one set of solved examples. The reply to the
circuit is fixed to the unedited model's digit so that the text is the same in every condition; in the
open cells an edited model would sometimes have answered otherwise, so the transcript can disagree with
the states, and the test of whether a reply says that an edit was made rests on the hidden cells. The
edit with the same value of the middle variable exists for 48 of the 96 runs, in one direction, and in 32
of them it only exchanges the two operand values. The random change of the edit's own size is a weak
control: it has a direction that the later layers mostly ignore, so beating it shows that the content
matters and not that the size is harmless. The yes-or-no question about an edit got a no in every run of
every condition, including the random changes 4 and 16 times as long and the transcript with the wrong
digit, so with this wording it does not separate a model without access to the edit from a model that
answers no to the question. A model that had been given examples of edited and unedited runs with
feedback might do better, and I did not try that. The report of var4 depends on the transcript as well as
on the states: with no edit, a wrong digit in the transcript lowers the report of the true value by 1.08
to 2.00 logits in the hidden cells, whichever value the digit shows, and I have no account of that. The
runs with edits keep the unedited model's digit in the transcript. In the hidden cells that digit is
right in every condition. In the open cells it agrees with the value that the edit removes, so part of
the report's distance from the written value there may be the digit's doing (0.52 ± 0.10 logits without
an edit). The step along which the prompts with a report at chance were placed was chosen after the
reports had been seen, and another step through the same states does not give the same picture; the 24
forms and placements are 12 distinct states of var4's line, and the link between the step and the report
has an exact p of 0.085 with the two gate words taken as independent and of 0.13 with the six layouts of
the inputs kept together. The eight free replies allow an observation and no more. The three notices
differ in length and each has one wording, and a notice changes the unedited answers themselves, so the
runs with notices show that the answer still follows the written states about half of the way and do not
attribute the differences between the notices to their content.

No model behind an API was tested, because the session's key was rejected, and no model above 15B
parameters fits this machine. Phi-4 repeats the read-off of a gate's value in a second family of models.
Whether the rest of the 14B model's arrangement holds there, and whether any of it holds for larger
models, for more families or with full-precision weights, is open.

## Files and reproduction

`run_all.sh` lists every run behind this report in order, with the arguments used; a run whose output
exists is skipped. `python src/report_tables.py` prints every table from the JSON files in `results/`
(the tables above are excerpts of its output; the full output is in `verification/tables.md`), and
`python src/figures.py all` redraws the figures.

| path | what it is |
|---|---|
| `src/circuits.py`, `src/prompts.py` | circuit sampling and evaluation with do(variable) and do(edge); prompt text and token positions |
| `src/tiny.py`, `src/train_tiny.py`, `src/tiny_runner.py` | the small transformer, its training, and runs with activation edits |
| `src/exp_tiny.py`, `src/causal_tiny.py`, `src/probe_tiny.py` | the small-model experiments |
| `src/lm.py`, `src/lm_tools.py` | wrapper for a pretrained model with a cached prompt prefix and activation edits |
| `src/lm_screen.py`, `src/lm_behavior.py`, `src/lm_trace.py`, `src/lm_paths.py`, `src/lm_probe.py`, `src/lm_inplace.py` | the pretrained-model experiments on behaviour, routes, probes and gate lines |
| `src/lm_probe_splits.py` | the gate-line probes fitted again under stricter tests; it loads no model and reads the states that `lm_probe.py --save_acts` stores. With `--counts_only` it writes how many test cases repeat a text prefix or a combination of the fit, and with `--iters_only` the iteration counts of the fits of the 60-to-40 split |
| `src/probe_log_warnings.py` | which fits of the two probe runs and of the stricter tests raised scikit-learn's convergence warning, read from the logs of those runs (gzipped copies of the three logs are in `verification/logs/`; no other log is in the repository) |
| `src/lm_operands.py`, `src/lm_anova.py`, `src/lm_window.py` | the one-gate experiments at the answer tokens: runs with edits, the exact decomposition (it reads the activations that `lm_operands.py` saves), and the swap test with its partial swaps |
| `src/lm_depth2.py`, `src/lm_depth2_edit.py`, `src/lm_ans.py` | the two-level experiments: every prompt of the two mixed forms with the exact decomposition of the logit difference and of the states; the edit test along the statistic of the middle gate (it runs the same prompts again and compares its unedited logit differences with those that `lm_depth2.py` stored); and the edits at the answer tokens |
| `src/lm_gguf.py` | Part 3: the same wrapper interface for a quantized model file run through llama.cpp, with the residual stream copied and overwritten between blocks; `lm.LM` returns it when the model path ends in `.gguf` |
| `src/lm_depth2_forms.py` | Part 3: every prompt of the nine two-level forms unedited, with the exact decomposition of the logit difference; the share that goes through the middle gate's value |
| `src/lm_depth2_classes.py` | Part 3: from saved states, with no model: held-out directions for the middle gate's value (D, the gate-specific VA and VO), and along them the value-or-count measures; `--selftest 1` runs them on made-up states |
| `src/lm_depth2_tokens.py` | Part 3: the states of 31 tokens of each two-level prompt at layers 22 to 46 and the token-by-layer map of the value direction; from the saved states, the same construction for the last gate's value (`--do last`), what the area under the curve depends on and the direction from the hidden prompts (`--do sep`), the cosines between the read-off directions (`--do geometry`), and an input's value at the tokens that name it (`--do usesites`); `--do selftest` |
| `src/lm_depth2_dir.py`, `src/lm_depth2_swap.py`, `src/lm_depth2_cross.py` | Part 3, runs with edits: the value coordinate moved by its step; states (whole, one coordinate, or all but it) taken from a paired prompt, with read-offs downstream; the route through the gate lines crossed with the direct route, the same with one coordinate in place of the gate lines, and an input's coordinate written at a use site, taken from the flipped prompt or moved by a fixed step, with the same step along a random direction as the control (`--conds`), in the cells where the last gate is open or in those where it hides the middle gate (`--hidden`); `--selftest 1` for the two-way split. Two modes need no model: `lm_depth2_swap.py --raw_only 1` adds the output's read-offs in the state's own units to a result file, and `lm_depth2_cross.py --sizes_only 1` adds how far each fixed-step edit displaces the state |
| `src/lm_depth3_chain.py` | Part 3: three-level chains: states, held-out directions for the two inner variables and the output, edits; `--do selftest` |
| `src/lm_noise_floor.py` | Part 3: how far the logit difference of a quantized model moves when one state is changed by a random vector of a given relative length |
| `src/check_tokens_same.py` | Part 3: whether the model files of one family give the same token ids for every prompt of the experiments (vocabularies only) |
| `src/check_token_labels.py` | Part 3: whether the 31 labelled tokens of every two-level prompt are the texts their labels name, per model file (vocabularies only; covers Phi-4's tokenizer) |
| `src/lm_depth2_geom.py` | Part 4: from saved states, with no model and no chosen direction: the share of a token's variation over the input assignments that is a function of a given variable, with the value the other gate word would give as the control; the share the gate word changes and its exact split by whether two stored values could give it; three counts of the size of a value's code; the exact split into the terms of single inputs and of pairs, and the comparison of the single-input terms by line and by role, plain and with one direction removed; the distances between the states with none, one and both operands at 1; each gate word's own vector by a difference in differences; and which functions of the inputs a held-out class-mean direction reads; `--selftest 1` (42 cases on made-up states) |
| `src/lm_depth3_shares.py` | Part 4: the same shares for the three-gate chains; `--selftest 1` (8 cases) |
| `src/check_shares.py`, `src/check_general_position.py`, `src/check_draw2_states.py` | Part 4, checks with no model: the shares of both scripts computed a second time with the groupings worked out again from the text of the prompts; whether the eight states of each form and placement are affinely independent; and whether the two files that hold the first draw's states hold the same states |
| `src/lm_depth2_write.py`, `src/lm_depth2_write_sizes.py` | Part 4, runs with edits: the states of the target assignment, or a write-in made of mean differences of saved states, where two conditions differ only in which prompts the mean is taken over, on every ordered pair of operand assignments or on the pairs of Part 3's swaps, in the open or the hidden cells, at any set of the tokens of the two gate lines; `--selftest 1` (35 cases on the weights of the write-ins and on the scoring, no model). The second script needs no model: the lengths of the written vectors and their coordinates along each other and along what Part 3's coordinate swaps wrote |
| `src/lm_chat_report.py`, `src/lm_chat_warn.py` | Part 4, chat format: the model is asked in words for the middle variable, told about an edit of its states and asked whether and where one happened, with the same text after an edit and after none, and it writes a free reply; and the model is told before it reads the circuit that a line will be overwritten, and the edit is then made. The control conditions of the first script are in files of their own (`results/lm_chat_controls_coder14b_q5.json` and `results/lm_chat_swapvalue_coder14b_q5.json`) |
| `src/lm_chat_axis.py` | Part 4, no model: where the states of var4's own line put the prompts in which the spoken report of var4 is at chance, along the step that the same value takes where the last gate hides it and along two other steps, over the 12 distinct states of the line, with an exact permutation test of the link between that place and the report, taken with the two gate words as independent and with the six layouts of the inputs kept together; `--selftest 1` (68 cases on planted states) |
| `src/check_selftest_mutations.py` | Part 4: whether the self-tests of `lm_depth2_geom.py` and of `lm_chat_axis.py` fail when an error is planted in a copy of the script (25 errors in the first and 26 in the second, one at a time) |
| `src/check_nl_second.py` | Part 4, no model: the figures of the write-ins at single tokens and at the operand tokens, of the control runs of the chat questions and of the run with the other digit in the transcript, computed a second time from the result files with code that shares nothing with the table code, and compared cell by cell with the table output |
| `src/checks.py`, `src/check_readme.py` | checks of the code and of the numbers in this file (see [Checks](#checks)) |
| `src/report_tables.py`, `src/figures.py` | tables and figures from `results/` |
| `results/` | one JSON file per run; `tiny_L8.pt`, `tiny_L8_s1.pt` and `tiny_L8_s2.pt` are the three trained small models and `tiny_L8_inq.pt` the control |
| `verification/` | outputs of the checks, the full table output, and the reports of the AI referees with my responses |
| `src/lm_causal.py`, `src/finetune_lm.py` | written and not used for any result here: an earlier patching script, and fine-tuning of a pretrained model on the task, which was too slow on CPU |

The path `scratch/` (queue scripts, early diagnostics) stays on the working branch
`claude/wizardly-hamilton-3ad08h`. The path `runs/` (logs, training checkpoints and saved states) is not
tracked by git: it was on the machine of the session only, and `run_all.sh` writes it again. Of its logs,
the three that a statement here rests on are kept, gzipped, in `verification/logs/`. The states of the
probe run take 0.8 GB and are not in the repository. The probe line is in `run_all.sh` twice: the first
run made the probe table of this report, and the second, made later, wrote the states to `runs/acts/`
(its own table is `results/lm_probe_coder3b_tree_run2.json`).

Everything ran on 4 CPU cores with 15 GB of memory and no GPU. The pretrained models of Part 2 ran in 16-bit
floats (bfloat16), and those of Part 3 from quantized files through llama.cpp (the package
llama-cpp-python, version 0.3.38), with four threads in every run on the 14B model and on Phi-4. The 7B
model's behaviour run and the 3B baseline's runs other than the cross of the routes used two (table
`lm_run_threads`). `run_all.sh` says
where the model files come from and how the 8-bit ones were converted. The saved states of Part 3 take
about 11 GB, of which the two caches of the swap runs are a third, and are not in the repository. Part 4 reads those states and adds the states of the two gate lines in the chat prompts (about 1 GB), which are not in the repository either. The session's cloud environment had to be switched to one
that allows downloads from the Hugging Face hub.

A rerun reproduces the language-model tables closely and not digit for digit. Each result file records the
arguments of its run, the number of threads among them (table `lm_run_threads` lists it for every file),
and in 16-bit floats the number of threads moves the logits: between a run with two threads and one with
three, the unedited logit difference of 88 of the 244 one-gate test prompts that both runs chose differs,
by one step of the 0.125 grid in 87 and by two in one, never in sign (table `lm_threads`). A prompt that
moves onto or off a tie changes which prompts are drawn as test prompts. The batch matters in the same
way: a behaviour run that draws the same prompt several times runs it in several batches, and for up to
four of the 20 distinct depth-1 prompts of a run the repeats differ in the logit difference, by 0.125 at
most in every run but one, where the largest difference is 0.188 (table `lm_behavior_repeats`). Runs
whose results are set side by side prompt by prompt were therefore made with the same number of threads: two for the main model's
one-gate edits, its swap test and its swaps in parts, and for the edits and swaps on the gate with unequal
operands; three for the two-level decomposition and the edit test on the same prompts, whose unedited
logit differences equal the decomposition's in all 192 prompts of either draw. Of the other runs, two
threads were used for the tracing, the routes, the edits at the gate lines, the edits at the answer tokens
of the two-level circuits, and the larger behaviour runs with mixed gates (150 pairs per depth, the two
other draws of the examples, and the second model's). Three were used for the probes, the other behaviour
runs (AND and OR alone, XOR alone, shuffled names, eight examples, the Python notation and the small mixed
sample), the second draws of the one-gate run and of the gate with unequal operands, and the second
model's one-gate and two-level runs. The files of the exact decomposition record no number
because that step runs no model: it reads the activations saved by the run with edits. The screen has no
such argument, and I did not record how many threads it ran with. `run_all.sh` gives each run the number
of threads it was made with.

## Checks

Everything here was checked by AI: by me, and by twenty-one AI referees that I started with the instruction to
find errors. No human has read the code or the report.

**Check scripts.** `python src/checks.py circuits` tests the circuit code against an independent
evaluator, the two counterfactuals, the sampler's guarantees and the gates GT and LT. `checks.py tiny`
tests the small-model runner: every gate's answer equals the answer to the prompt cut after that gate's
line, an edit of nothing changes nothing, patching every token from another run reproduces that run, and
a held one-coordinate edit sets that coordinate and nothing else. `checks.py lm` runs 21 checks of the
language-model wrapper (cached prefix against the full prompt, batches against single prompts, a token's
own state written back at every layer, whole-run patching, held edits with a step of zero from the first
and from the last layer, read-back of edits at a middle and at the last layer, token positions).
`checks.py geometry` runs the direction and geometry estimators on synthetic activations with known
answers (18 cases, among them one shared direction, one direction per input line, one per operand slot,
a difference of the operands, and for the two-level statistics a planted gate value next to a pair feature
that ignores the gate word, a planted answer, a planted gate value whose direction overlaps with what the
inputs contribute themselves, a planted weighted count, the shifts of the two-level edit on the planted
gate value, the real change by pair of prompts on a planted logit difference, with its standard
error, and a planted logit difference whose gate term is there only where the last gate reads the gate,
which the function that sorts the sets of prompts into "read" and "hidden" has to tell apart; that case
does not cover the flag the run stores or the lines of the table code that put the entries into columns,
which the seventh referee recomputed from the per-prompt values and found right). All of them pass with the code as published: 12 checks of the circuit code, 4 of the runner on
each of the four small models, 21 of the wrapper on each of the two language models, and the 18 planted
cases. The outputs are in `verification/`.

No check script covers the class-mean directions on real activations, the choice of gate lines for the
own-line and unread-line directions, the functions of `lm_anova.py`, the sorting of the terms into own,
pair and rest, the scoring of flips and slopes, or the table code. Referee C recomputed each of these from
the saved activations and the stored per-prompt values with code of their own and found them right, so they
rest on that one recomputation, and a later change to them would be caught by no script. The same holds
for the two-level edit runs and the statistic D, which referee E recomputed from the per-prompt values and
the saved activations. The planted cases for the two-level statistics have gaps that referee E's report
lists: the ratio of sums over the pairs of groups is asserted for the third input only, and the control
statistics and the class-mean edit have no planted case. The runs check
three things themselves: all eight terms reversed give the flipped prompt's state, a swap after the last
layer gives the flipped prompt's answer, and an edit with a step of zero changes no answer. The table that
sets the edits of one run next to those of another (`lm_likeforlike`) tests that the runs chose the same
test prompts and have the same unedited logit differences on them.
`src/check_readme.py` tests that every decimal number in this file occurs in the table output
(`verification/tables.md`) or in a short list of numbers quoted from elsewhere. It cannot tell whether a
number stands next to the right claim. It also cannot catch a wrong number of two decimals between 0.00
and 2.17, because every such value occurs somewhere in the table output (the eighth referee's remark),
so the numbers quoted from the referees pass it for that reason and not because a table has them. What
it catches is a mistyped number with more digits or outside that range.

**Checks of Part 3.** The llama.cpp wrapper is a second implementation of the wrapper's interface, and
`checks.py lm` runs on it with one more check, 22 in all (a coordinate edit whose rows are not orthonormal is
refused, and two orthonormal rows set two coordinates). The refusal is in the llama.cpp wrapper only; the
wrapper of Part 2 (`src/lm.py`) still accepts any rows. All 22 pass on a 32-bit float file of the 0.5B
model of the family. On the 8-bit file of the same model 6 fail at the same tolerance, by 0.015 to 0.055 logits.
The six compare computations that differ only in rounding. Three are equal in exact arithmetic (a cached
prefix against the full prompt, and two held edits with a step of zero). The other three (a token's own
cached state written back, at two tokens, and every token patched at one layer) write back states that the
check keeps in 16 bits. With quantized weights a difference in rounding can move the answer by a step of
that size (table `big_noise`). The larger files of the family give the same token ids as the 0.5B file for every prompt of
the experiments (`src/check_tokens_same.py`, 1,154 texts), so the check of token positions carries over to
them. Phi-4 has another tokenizer, which that comparison does not cover (the eleventh referee's remark).
For it, and for the Qwen files again, `src/check_token_labels.py` loads the vocabulary alone, runs the
wrapper's own tokenizer and position code on all 384 two-level prompts of the four forms, and prints the
text of the token at each of the 31 labels: in the 0.5B and 14B Qwen files and in Phi-4 every labelled
token is the text its label names, and the prompt's last token is the space after the `:` of `answer`
(`verification/check_token_labels.txt`). I did not run the 22 checks on the 14B file or on Phi-4. What tests the edits on that file is in the runs. Every
edit script runs its prompts unedited first and compares with the saved logit differences, which agree to
0.0000 in every run. Every swap run that reads the gate lines writes the gate lines of six prompts back onto themselves
(0.0000). The two processes that ran edits of the answer tokens a second time do not read the gate
lines and skip that check, as the thirteenth referee found; they write the answer tokens' stored states
back (a change of two to three hundredths of a logit, the rounding of states stored in 16 bits). The
swap script and the cross script have separate edit loops; they give the same logit differences for 24
directed pairs over three conditions on the 0.5B model (`verification/cross_conds_against_swap.txt`), and
referee I found the same for the 48 runs the two share on the 14B model, where the transposed table
differs by up to 9.2 logits. A token whose state or coordinate was taken from the paired prompt reads 1.00
of the way to the paired prompt's value on its own direction, and 0.00 under the complement. The whole
states of the two answer tokens, swapped from layer 36, give 0.974 of the paired prompt's answer. Four
edits of the output's coordinate, three on Phi-4 and one on the 14B model, were run a second time after
the twelfth referee's report, in two new processes, one per model, and the logit differences of the
second runs equal those of the first in every pair. The
analysis code has self-tests on made-up states with planted answers: `lm_depth2_classes.py --selftest 1`
(14 lines: 13 cases, and one of them run again over 20 more draws because the tenth referee found its
bounds fitted to one draw; in six of the 13 no value lies on a shared direction, and the measures must not
find one),
`lm_depth2_tokens.py --do selftest` (15 cases), `lm_depth2_cross.py --selftest 1` (4 cases on the algebra
of the two-way split) and `lm_depth3_chain.py --do selftest` (8 cases, one of them a count next to the
value, which one threshold separates and which must not pass as a stored value). No self-test runs an edit, and the
read-offs under edits come from the states of edited runs, which are not saved, so they cannot be
recomputed without the model.

**Checks of Part 4.** The four scripts of Part 4 that compute from saved states or build the written
vectors have self-tests on made-up states with planted answers: `lm_depth2_geom.py --selftest 1` (42
cases), `lm_depth3_shares.py --selftest 1` (8), `lm_depth2_write.py --selftest 1` (35, on the weights of
the write-ins and on the scoring; it loads no model) and `lm_chat_axis.py --selftest 1` (68). All 153
pass (`verification/selftest_part4.txt`). A self-test that passes shows little if it would also pass with
the code wrong. The sixteenth referee planted 15 errors in the first script and found that its self-test
still passed with 12 of them. The nineteenth planted 10 in the last and found that its self-test passed
with 3, and after that script and its self-test had been rewritten the twentieth planted 18 and found
that the self-test passed with 10. Both self-tests were extended each time.
`src/check_selftest_mutations.py` now plants 25 errors in a copy of the first script, the sixteenth
referee's among them, and 26 in a copy of the last, one at a time, and each makes the self-test fail
(`verification/selftest_mutations.txt`). Of the 26, ten are the ones that the twentieth referee's report
names as unnoticed, written again from its description, eight are of the kinds that the nineteenth
planted, and eight are errors in the functions added after the twentieth review. That a self-test catches
the errors I thought of says less than that it catches a referee's: twice a referee found errors that it
did not catch after I had extended it, and no referee has planted errors in it as it now stands. The
other two self-tests have had no such check. `src/check_shares.py` computes the shares a second time,
with the groupings worked out again from the text of the prompts, for both models and for the chains, and
gets the stored values to the rounding of the arithmetic (`verification/check_shares.txt`).
`src/check_general_position.py` tests that the eight states of each form and placement are affinely
independent at the three tokens of the write-ins, at every fourth saved layer
(`verification/check_general_position.txt`), and `src/check_draw2_states.py` that the two files which
hold the first draw's states hold the same states (`verification/check_draw2_states.txt`). When the
geometry script was extended after the sixteenth review, the two main result files were computed again,
and none of the 35,120 and 43,900 numbers that they already held changed.

The runs with edits check themselves. The write-in script sets the three tokens to their own stored
states before anything else: the answer moves by 0.061 logits on average and by 0.275 at most, which is
what the 16-bit store does (0.001 ± 0.002 of the way in Phi-4). Its whole-state write-in at every token
of both gate lines repeats a run of Part 3 that another script made, and the two give 0.512 ± 0.049 and
0.510 ± 0.049 of the way. The chat script asserts that every unedited run repeats the stored answer of
its prompt, and a run of its own sets var4's line to the prompt's own stored states: the answer to the
circuit moves by 0.069 logits on average, the report of var4 by 0.065 and the reply about an edit by
0.051 (12 runs; table `nl_chat`). The script of the notices runs its prompt without a notice first and
gets the stored answers of the chat runs to four decimal places on the 8 prompts compared. The control
runs of the chat section were made after the script had been changed, so their queue first repeated 4
runs without an edit and 4 with the random change and compared them with the stored ones; the largest
difference was 0.0000, which also shows that the stored random-change runs used the default seed that the
larger random changes rely on.

The table code of Part 4, the functions `nl_*` of `src/report_tables.py`, has no test of its own. The
referees of Part 4 recomputed the numbers of the tables they read from the result files and the saved
states with code of their own, and found them right. The tables of the runs at the operand tokens, of the
control runs of the chat questions and of the run with the other digit in the transcript were made after
the last review, so no referee recomputed them. For those, `src/check_nl_second.py` computes the figures
a second time from the result files, with code that shares nothing with the table code, and compares 581
cells of the table output with what it gets; none differs (`verification/nl_second_computation.txt`). Run
on sixteen copies of the table output in which one number, count or column name had been changed, it
reported every one. The script is mine, so it is a second computation and not a second reader, and it
does not recompute the errors that the last of these tables gives with pairs of runs joined into units.

**Two errors, and what they changed.** The first was a bug of mine that a referee found. The wrapper took
the last layer's activation from the library's `hidden_states`, whose last entry is the state after the
final norm, so every edit held up to the last layer wrote that layer in the wrong units, and even an edit
with a step of zero changed answers. The cache now comes from hooks on the blocks, all runs with held
edits were made again, and a zero-step edit is part of each of them and of `checks.py lm`. One pattern
that the earlier version reported was this artifact: at two levels the held edit along the middle gate's
direction seemed to work when it lowered the middle gate (15 of 15 and 6 of 6 answers changed) and to fail
when it raised it (0 of 6 and 3 of 15). Corrected, it changes 0.72 to 1.00 of the answers in each of the
four cells where they should change. For the one-gate edits along an operand's direction the corrected
rates are close to the old ones (0.47 against 0.52 for the first operand of an XOR). The old numbers in
this paragraph come from result files that the corrected runs replaced; they are in the history of the
working branch and cannot be recomputed from `results/`. The second
was an estimator. The cosine between the effects of the two operands was corrected for noise as if the
prompts were independent draws, which over-corrects when a run contains every prompt of a cell, and
gave cosines above 1. I replaced it before the referee's report with a finite-population correction (none
when a cell is complete); the referee confirmed the bias of the old version and found none in the new
one. The report no longer argues from the corrected estimator. Its one statement about the cosine of the
two operand slots (0.95 to 1.00 at layers 8 to 28) uses the plain cosine between the two class-mean
directions of the edits, and the comparisons between input lines and between slots come from the exact
decomposition, which has no noise to correct.

**Referees.** Referee A read the small-model code and Part 1, reproduced the central numbers of the first
run from its checkpoint, and found that the second seed does not store gate values at use sites and that
the curriculum had supervised exactly that code. This turned "the model holds variables at use sites"
into "one of three runs does", and added the control run. Referee B read the language-model code and Part
2. Besides the last-layer bug, the report showed that the evidence then offered for "one axis that counts
the operands" could not tell one shared direction from one direction per named variable. The exact
decomposition, the per-line and per-role comparisons, the edits along other variables' directions, the
comparison with the really flipped prompt and the swap test were added in response, and the one-gate
sections were rewritten around them. Referee C read the code added after those two reports and recomputed
its numbers from the saved activations with code of their own. The report found no error in the code and
two places where I had read more into correct numbers than they show: a statistic that I took to show that
no token holds the middle gate's value cannot show that, and the one-direction edits were compared with
swaps of another kind. The two-level section now rests on three facts that need no assumption and on an
edit test made for the purpose, and the comparison is made like for like. Referee D compared the report
with the tables and figures sentence by sentence and found 36 points. The most serious was an arithmetic
error of mine in the account of the two-level failures: I had written that the circuits need the third
input to weigh twice as much as the others, and any weight above one will do. The account was rewritten
around where the threshold lies, with the numbers computed by the table code. Referee E read the code of
the two-level edit test, recomputed the edit runs and the statistics of the changed sections from the
stored per-prompt values and the saved activations, and compared the text changed since referee D with the
tables. The numbers held, with one exception in the code: the standard error of the really flipped prompt
entered every pair of prompts twice. The other findings were about what the numbers show. The two-level
edit test was compared with the whole change that flipping an input makes, most of which is there whether
or not the middle gate changes. A standard error counted 12 pairs of groups as independent when nine
tenths of their variance lies between three pairs of input lines. Three statements about the second model
were false by its own table or by the tables, and the paragraph on the second draw of the one-gate run
left out a probe result that does not repeat. Each is corrected where it stood. The two edit runs were
made again with a random direction as a control at every edited place, and the two-level section now sets
the edits against the part of the real change that goes with the gate, by pair of input lines.
Referee F read what no referee had read by then: the text changed in response to referee E, the probe
section, the behaviour paragraphs and the changed code. The referee loaded no model and recomputed from
the result files, the saved activations of the two one-gate runs and the circuit sampler. The report has
one error and 17 smaller findings. The error was a sentence I had written in answer to referee E, that the
components along D of the gate's two inputs are no larger than the control in the second draw; six of the
eight numbers are larger than every control value at their token. The largest finding was the probe test,
described under "What can be read at the gate lines": a quarter of the test cases of the first-level gate
probes had the text prefix of a training case, and every one repeated a combination of lines and values.
I ran the probe experiment again with the states saved, fitted the probes under three stricter tests, and
withdrew the claim that the model computes an XOR at the gate's line. In the two-level section two
readings were wider than the per-prompt values allow. The gate's part on the first two input lines is, in
the second draw, +1.59 with an AND as middle gate and −0.16 with an OR, and "at least as large where the
last gate should hide it" averaged two forms that behave in opposite ways. The tables by gate word and by
form were added for this. What I wrote in place of the two readings went too far in its turn, and the
next referee found it. The numbers of the behaviour paragraphs were right; they now say how few distinct
prompts the depth-1 figures rest on, which comparisons share test prompts, and that the eight solved
examples share none with the four.

Referee G read only what had changed in response to referee F, in the state of commit `79fa3861`. The
referee loaded no model and recomputed from the result files and the saved states. The numbers held: the
referee's own fit gave all 360 entries of the file of the stricter probe tests, and the two-level,
behaviour and two-run numbers came out as printed. The report has one inconsistency, one overstatement,
one small error and seven notes. The inconsistency was my reading of the −0.16, that in the second draw
only an AND on the first two lines shows in the output. The section's own table has the OR's interaction
with OR's sign where `c` is 0 in both draws; the draws differ in an interaction that the gate's word does
not change, and the edit test rests on both words. The overstatement was that the interaction depends on
the value of `c` and not on the last gate, said of all three pairs of lines. Only the form with an OR in
the middle can tell the two apart, and it does so for two of the three pairs. The error was a cause that
I had stated without checking it, that the logistic regression stops at its iteration limit at some
layers. For the gate-line probes it does not. (I then wrote here that no fit reaches the limit, which
went too far in its turn; the paragraph on the two runs below has what is known.) The notes concern what
the left-out-combination test can exclude for an XOR, the control that was missing from the first panel
of the probe figure and from the text beside it, the look-up by the line left out, how far "good to
about one test case" reaches, a sentence of a docstring, what the 18th planted case covers, and the
rounding of halves (my tables print −0.12 for −0.125 where referee F's report has −0.13). Each is changed
where it stood, except the rounding, where nothing was to change, and `verification/responses.md` has
the list.

Referee H read only what had changed in response to referee G, in the state of commit `6865c088`, again
without loading a model. The numbers held once more. Every number of the changed passages came out as
printed, with all 542 entries of the three new two-level tables and the 126 iteration counts. The
referee also made the four analyses quoted from referee G again with separate code, and got the same
values for three of them and, with other random directions, similar ones for the planted code.
The faults were in what I had concluded and in the records: one inconsistency, two overstatements, one
error in a quotation and seven notes. The inconsistency was in "Limits", in the closing paragraph of the
two-level section and in two other places, which said that the gate's word changes the output's
interaction in both draws only for the gate on the first two lines and left out "taken over both values
of `c`". By the value of `c` the gate on the first and third line shows a difference in both draws too. I
had read its cancelling over `c` as nothing for the edit to move, which is the step referee G had
objected to, taken once more. The first overstatement was the summary that the difference the word
makes is not a value that the last gate reads, concluded from where the difference lies. The circuit
itself has half of the difference there; what the numbers carry is that an OR in the middle is not read
where it should be. The second was calling the control of the probe section an upper bound, which fails
on an unseen combination. The error was my sentence that referee G had found no fit at its iteration
limit. The referee's statement covers the fits that can be made again from the saved states, and the
logs of the runs show one probe that does reach the limit (below). The notes: the comparisons on an
unseen pair of lines differ by gate line; a mean over 24 groups averaged two opposite patterns; "wrong"
was said of a cell in which half the prompts are ties, and four standard errors had no units; a gap
between input lines belongs mostly to the logistic regression; two slips in these records; a sentence
of the table code would have printed whatever the counts were, and the figure's note did not say whose
guess is drawn; and "the gate's word" was used without saying that the two forms differ in both gate
words. Each is changed where it stood, and `verification/responses.md` has the list.

Referee I read Part 3 before its last sections were written, in the state of commit `0362fcaa`: the
behaviour, the middle gate's value and its two directions, the last gate's value, the direction edit and
the swaps, the crossed routes, and the output's coordinate. The referee loaded no model and recomputed from
the saved states and the result files. The numbers held: every table value that the referee recomputed
agreed to the printed precision, and all 445 decimals of the text were in the tables. Two statements of
fact were wrong. I had written that the control tokens of the output's read-off stay at an AUC of 0.76 or
less, from a table that shows every second layer, and one of them reaches 0.81 at a layer in between. And I
had written that no threshold separates the middle gate's value at the answer tokens. That is true along
the direction D and false of the `:`, where the value is separated completely at layers 33 to 35 along the
direction built from the prompts in which the last gate hides the middle gate. The paragraph on the answer
tokens is rewritten around that. The largest finding was a reading. I had headed the section on the crossed
routes with the statement that the answer adds the gate's value to a tally of the operands. With an AND in
the middle each route's effect is six to seven times larger where the other route says that the operands
are at 1, which is a conjunction and not a sum. The section's own table said so, and the section is
rewritten. Ten further statements said more than their tables support. Among them: the direction edit does
not write the other value but pushes by the mean of two gaps that differ twofold; by the report's own
yardstick the last gate's value is formed at the `:` and not at `answer`; the value is on four of the
eleven tokens of the last line and not on nearly all of them; the picture of two directions holds at the
newline in a window of layers; and the area under the curve was computed after centring each placement,
which the definition did not say. The referee also ran three cases that the self-tests lacked, which are
added. Each point is changed where it stood, with two exceptions that are listed under "Limits": the wider
swap was not run again from layer 26, and the operand's value at the `:` was not edited.
`verification/responses.md` has the list.

Referee J read the four sections of Part 3 that referee I had not seen: the coordinate crossed between
assignments, the inputs at their use sites with the edit of an input's coordinate, the chains of three
gates, and the paragraph on the noise floor, with the self-test cases and the passages added for referee
I. The referee loaded no model and recomputed from the saved states and the result files. No number was
wrong: each matched its table, the tables matched the result files, and the referee's own code on the
saved states gave the read-off tables again. One statement of fact said more than its table. I had written
that any change of a state, however small, changes the rounding downstream; with the 8-bit file of the
0.5B model a third of the prompts do not change at the smallest size, and I had quoted the largest change
at one of three sizes. Four readings went further than their evidence. The chain's heading and its closing
sentence said that the variables of a chain appear one after the other at the ends of their lines, and by
the test this report uses the gate in the middle is a stored value at no token. I had written that the
edit of an input's coordinate can only reach the gate, and the next row of the same table shows the answer
moving by about half of the real change while the gate's read-off stays. A row of the chain's edit table that I
had read as "nothing moves" averaged changes of both signs. And the argument that the gate is computed
from the input's coordinate had two gaps: at the second operand's token the value written already depends
on the gate, and the edit had been run only in the cells where the gate's value equals "at least two of
the three inputs are 1". The first three are corrected where they stood, with the numbers computed by my
table code. For the fourth I made the two runs that the gaps call for: the edit in the cells where the
last gate hides the gate, where the threshold and the gate change in opposite rows, and the edit with a
fixed step that carries nothing but the input's value. Both give the gate's pattern, and the section on
the inputs reports them. The smaller points are changed where they stood as well: the unit of the
read-offs, the largest and smallest values behind two ranges, what is centred, two statements about the
control, a self-test whose bounds were fitted to one draw, and a self-test without a negative case.
`verification/responses.md` has the list.

Referee K read the text of Part 3 that no referee had read by then: the section on the other models as far
as it was written, the forms with the same word twice, the list of findings at the head of the part, the
short answer's paragraph on the larger models, items 14 to 17 of the procedure, the paragraphs of "Limits"
and of this section on Part 3, and what I had changed for referee J. The referee loaded no model and no
saved states and recomputed from the result files. No decimal disagreed with its table. Three statements
of fact were wrong: the example of a function that equals the gate's value in every hidden prompt, the
area that a read-off of the count's threshold would give there (one half, where I had written about two
thirds), and the number of steps that the direction edit adds over its layers (about two, where I had
written about one). Nine readings said more than their evidence, and five of them changed what the report
says. The read-off of an AND is not equally clean in every prompt: split by the third input, its share
falls to 0.82 to 0.89 at the end of the line with `c` at 0, and to the level of a count at the token
naming the gate where a last AND hides the gate. The direct route moves with both gate words, which the
two mixed forms had hidden because the two shifts cancel in them. The 7B model's threshold leans on an
offset between the gate words: with each form centred it is at the level of a count, and the report no
longer places the 7B between the 3B and the 14B. Phi-4 has no direction of its own for an OR's value. And
the head of Part 3 said that every variable can be read off a direction, where the second gate of a chain
cannot by the test used. The other four are the layers at which the chain's output passes, the code along
Dh, which is evidence in the hidden prompts only, the sentence that the answer changes with the size of
the model, and seven places in which the claim that referee J's fourth finding questions still stood.
Those are rewritten from the two control runs. Of the sixteen minor points one led to a new check, of the
token labels under Phi-4's tokenizer. `verification/responses.md` has the list.

Referee L read the three sets of runs that only I had read by then: the two control runs of the input edit
on the 14B model, Phi-4's states at every token, and the edits on Phi-4, with the summaries that rest on
them. The referee loaded no model and recomputed from the result files and the saved states with its own
code. Every number reproduced. Three statements were wrong. "Nearly all" of the shift of Phi-4's value
edit comes from one cell was seven tenths. The reading that Phi-4 writes over an output coordinate written
at its answer tokens rested on a ratio that falls because the unedited difference keeps growing on a
direction that turns. The direct test that the referee named was then run. At the `:`, and
at the last token over the longer window, the later layers leave the written coordinate in place. At
`answer` 0.59 of it is left at layer 38, where the model's own difference on that direction has fallen to
0.75 of its size, and of a coordinate written at the last token through layer 18 the later layers take
back about half. And what Phi-4's last token
holds along D is, with an AND in the middle, the AND's own value as well as the output. Six readings
said more than their evidence. The most important is the argument that the input edit writes a value. I
had rested it on the pattern over the rows, which an edit that removed the operand's value would also
give. The referee supplied a valid test from the same runs, whether the two edited prompts pass each
other, and it holds in six of the seven cases the referee tabulated. Of the other five, one is that the
fixed step's pattern was shown at one token and one layer, and four changed what the report says about
Phi-4: the comparison of the output edits between the two models was not like for like, edits that were not
fixed in advance were not marked in the summaries, "about half" was the mean of an edit
that works towards 1 and hardly towards 0, and "no one place" stated as a finding what had only not been
found. The referee also gave a lead, that Phi-4's last token may read the gate's value itself, which the
section states and which was not tested. Three findings were in the code, among them a line of `run_all.sh` that
failed as written, and eleven were minor. Three sets of runs were made in response: the same step along
a random direction on the 14B model, in the open and in the hidden cells; three more conditions on Phi-4
(the last token over the longer window, the whole state of the two answer tokens from layer 12, and the
gate lines as a whole); and the four edits of the output's coordinate again, with the read-off on the
direction of the last written layer stored. `verification/responses.md` has the list.

Referee M read what had changed after referee L's copy: the paragraphs on whether the input edit writes a
value and on its controls, the section on Phi-4 with its three added conditions, the summaries that rest
on them, my responses to referee L and the code added for them. The referee loaded no model and
recomputed from the result files and the saved states with its own code. Every number reproduced, and
the read-off on a fixed direction, which the swap script had begun to store, was computed correctly. Five
statements were wrong or unsupported, none of them a headline number. With an OR in the middle Phi-4's
two routes do not combine as the 14B model's do, which I had written: a 1 on either is close to enough
for an answer of 1. The paragraph above on referee L said that the later layers leave a written
coordinate in place at `answer`, where 0.59 of it is left. One of my responses to referee L claimed
labels in two places that did not have them. Two of the follow-up runs on Phi-4 were chosen before any
edit result was known and not after the first results, an error on the cautious side. And the size of a
random-direction control had been computed as if the step were the same at every layer. Three readings
said more than their evidence. The most important is again the argument that the input edit writes a
value. The measure that referee L supplied also counts the part of the gate's read-off that follows the
written operand, and the random-direction controls cannot bound that part. Net of it, by the rows in
which the gate stays, the conclusion holds at the end of the gate's line and, at the token naming the
gate, from layer 30 on. The second is that "a 1 on the output's coordinate is nearly enough and a 0 is
not" belongs to the coordinate only with an AND in the middle, and describes a coordinate held through
layer 21 of 40. The third is that the two thirds of the last token's early code that follow the gate
lines are pooled over both directions of the swap, and that a staging place inside the gate lines is not
excluded. One finding was in the code, a self-check that the two rerun processes skip, one in a
docstring, and four were minor. In response the tables now print what the referee computed: the measure
net of the rows where the gate stays, with counts by cell; every swap condition by the direction of the
edit; and the sizes of the random controls from the stored steps. One set of runs was made, a second
draw of both random-direction controls of the input edit, with the larger control at the second
operand's token as well. Neither control carries the two prompts past each other in either draw (0.39 at
most, and 0.47 net of that part), and the one row that the larger control had moved in the first draw
moves again with other directions. Three runs that the referee names as settling its points on Phi-4
were not made: the read-offs by the direction of the edit, the output's coordinate held to layer 38, and
the two routes crossed by assignment. `verification/responses.md` has the list.

Referee N read the first draft of the saved-state half of Part 4 before it entered the README, with its
tables, `src/lm_depth2_geom.py`, `src/lm_depth3_shares.py` and `src/check_shares.py`. The referee loaded
no model, checked the labels of every prompt against its text and recomputed a sample of every kind of
number from the saved states with its own code. No number was wrong and no code path had a bug. The
report, which the referee corrected once in place because some of its own evidence had been produced by
construction, lists 5 errors, 13 weak points and 6 minor ones in what the numbers were said to show.
Three changed the half most. The draft described the test of Parts 1 to 3 as a read-off that transfers
between placements; Part 3 had asked two more things of a read-off, and the plain transfer test is passed
by functions that the circuit never computes. It gave an eighth of the token's variation as what the gate
word adds, which was a difference between two shares and not a share. And it read each gate word's vector
as the code of that word's value, which holds only on an assumption that the draft did not state. The
half was written again from the start.

Referee O read a draft of the write-in section, written from the first nine conditions, with
`src/lm_depth2_write.py`, `src/lm_depth2_write_sizes.py`, the two chat scripts and five table functions.
The referee loaded no model and recomputed every number of the draft from the result file. No number was
wrong, and no written vector differed from its definition. Four of the draft's five claims in bold said
more than the runs show, for one reason: the draft argued from figures pooled over the moves, and a
pooled figure hides how much a write-in's effect depends on which operand changes and on which operand
the base prompt has at 1. The draft said that the operands' code is not what the answer takes, where
under an AND the answer takes which operand the written states have at 1; that the answer takes either
gate word's vector, where the two vectors do different things in the two forms; and that one vector for
each gate word follows the whole state move by move, which holds for the pooled figure only. The section
was written again around the single moves, and the controls that the referee listed were run: the vectors
with their sign reversed, the other word's vector at the length of the form's own, the other word's
vector made from the cells with the other value of the third input, and the vectors at single tokens.

Referee P read the saved-state half as rewritten after referee N (commit `09f4cdb6`), the five tables it
quotes, the three scripts and the result files. The referee loaded no model, parsed every prompt's text
with its own loader and recomputed the tables with code that calls no function of the project. Every
number was right. The report lists 3 errors, 8 weak points and 3 minor ones, and I accepted all 14. One
error contradicted Part 3: the half said that Phi-4's OR value has no read-off that passes Part 3's
criteria, and along the common direction it has one. Of the weak points four changed what the half says.
The size of the value's code was given as an eighth to a sixth of the token's variation; it depends on
how it is counted, and the two counts fitted to a form's own states give a fifth to a quarter for an AND
and a tenth at the most for an OR. Everything was from one draw of the solved examples, so the measures
were run on the second draw. The statement that the operands' codes come to belong to their role did not
survive the control that the referee proposed, which removes the one direction along which a stored value
makes the operands' terms alike. And the self-test of the geometry script passed with 12 of the 15 errors
that the referee planted in it. The half was rewritten again, section by section.

Referee Q read the section on the chat runs (commit `e936703c`), the two result files, the two tables and
`src/lm_chat_report.py`, and for two findings the stored states of the chat runs. The referee loaded no
model and recomputed every number with scripts that do not call the project's table code. Every number
and standard error was right. Three claims about the report of var4 said more than the runs show. That
the report follows an edit of var4's line was a mean over groups of runs that behave differently: it goes
more than twice as far when the gate's common value is written as when the rare one is, and the edited
reply never names a written rare value. That the report takes the gate's value from the line and not the
operands was contradicted by the 16 runs that can test it. And that a report in words is not a look at a
stored value did not follow from the report being wrong where the answer is right: the referee showed
that the states of var4's own line place those prompts two thirds of the way along the step between the
two values. Seven further findings corrected two figures that were artifacts of their measure, an
explanation that a split by direction contradicts, the regression of the replies about an edit, the
account of the free text, and several loosely worded sentences. I accepted all ten. The section was
rewritten from its title down, and three control conditions were run in response: the random change at 4
and 16 times its length, the other digit in the transcript with no edit, and the unedited replies of the
prompts that the same-value edit takes its states from.

Referee R read the two write-in sections as rewritten after referee O (commit `4548a6e7`),
`src/lm_depth2_write.py` in full, the table and figure code for the write-ins and the result files. The
referee loaded no model, recomputed every number with scripts that parse the prompts' texts and import no
module of the project, and built the written vectors a second time (3,936 vectors compared). Every number
was right, and the referee found no error in the code. Three claims were contradicted by single cells or
single contrasts. The section said that nothing in what the answer takes from the three tokens belongs to
the placement; that holds for means over the cells, and in single runs a mean difference and the cell's
own states differ by 0.73 logits on average. It said that the tokens cannot turn an AND off where the
rest of the prompt has both operands at 1; the states of one assignment do so in half of the cells. And
it said that what the answer takes from the second operand's token is not the second operand's value;
with an AND the contrasts between written states show that it includes that value. Of six further claims
that said more than the runs show, the one with the widest reach was that every figure for turning a gate
off is a mean of two unlike halves, the cells in which the gate is named first in the last line and those
in which it is named second. There were five minor points. I accepted all fourteen. Both sections were
rewritten, and table `nl_runs` prints every figure of the referee's that the text now quotes.

Referee S read the chat section as rewritten after referee Q, and the section on the notices (commit
`4548a6e7`), with the three scripts of the chat runs, the table code, the result files and the saved
states. The referee loaded no model and recomputed every number with code that calls none of the
project's table functions. Every number reproduced. Two statements were errors. The paragraph that places
the prompts whose report is at chance along a step between stored states counted 24 forms and placements,
where var4's line has 12 distinct states, each present twice. Its errors were too small and its test of
the link between that step and the report too strong; over the 12 the exact test gives p = 0.085. And the
section on the notices said that in the hidden cells the edit should move nothing, where the two prompts'
answers differ in logits and the edit carries the answer part of that difference. Ten statements said
more than the runs show. Among them, "no reply registers the edit" became "no reply says that an edit was
made or where", because the replies do move with the edits, and "the stored states point the other way"
became "the stored states do not decide". Six points were minor. I accepted all eighteen.
`src/lm_chat_axis.py` was rewritten around the 12 states with an exact permutation test, both sections
were rewritten where the findings touch them, and one model run was added: the two reports of var4 with
the other digit in the transcript and no edit.

Referee T read the two chat sections as rewritten after referee S, the paragraph on the write-ins at both
gate lines and at single tokens, `src/lm_chat_axis.py` in full and the table code of the chat runs. The
referee loaded no model, recomputed every figure of the reviewed text from the result files with code of
its own, and enumerated the orders of the exact test itself. No figure was wrong. The fourteen findings
concern the unit behind a figure or a test and what a figure is a figure of, and I accepted them all. The
test of the link between the step on var4's line and the report had taken the two gate words as
independent, where the 12 states are six layouts of the inputs under each word. With the layouts kept
together its p is 0.13, and the two figures below 0.05 that the paragraph still held are gone. Two
correlations of the write-in paragraph came mostly from half of the moves turning the gate on and half
turning it off, and the text now gives the correlation of the shifts towards the target. Errors and
counts that were given over 12 prompts are now over the 6 states behind them, and three counts of pairs
that had been given as counts of runs are corrected. The heading that said that no reply says where an
edit was made now says that the reply does not turn towards the edited line, because most replies name
var5 whatever was done. The referee also planted 18 errors in the axis script and found that its
self-test passed with 10, and the self-test was extended.

Referee U read drafts of the summary of Part 4 before they entered the README, against the two halves
that they summarise: nine findings, the short answer, four steps of the method section and two paragraphs
of the limits. The nine are now the first six items of the list, items 8 to 10, and the sentences of item
7 on the second operand's token alone. The referee loaded no model and recomputed the quoted figures from
the result files and the saved states. Every number came out as quoted. Eighteen findings said that the
sentences claimed something other than the numbers show, in both directions. Too weak: the lead said that
the vector is a small part of what the answer takes from the gate's line, where one vector for each gate
word carries seven tenths to five sixths of what the lines' whole states carry; and of the two such
vectors the summary reported, at both gate lines and in Phi-4, only the one that does worse. Too strong:
the fifth to a quarter for an AND's value was the one count of four that is fitted along a vector taken
from the same states, and it was given without its baseline; that the two gate words' vectors share a
part was stated and is not established; the value was said to appear at layer 28, where layer 27 has a
third of it; a pair of figures that was offered as the effect of the prompt showed the factor on the
vector; and a statement about the second operand's token rested on a run that was not made. I accepted
all eighteen, rewrote the drafts, and changed the headings, lead sentences and paragraphs of the two
halves that the findings name.

Some statements in this report rest on a referee's own scripts and on no table of mine. Two are referee
F's. One is the account of the left-out assignments at layer 16 in the second draw of the one-gate run:
the same five of the 16 assignments fail under each gate word, and no left-out prompt is read correctly
once the term of all four inputs is removed from the states. The other is about the units behind the
standard errors of the route tests. The referee recomputed them with the pair of prompts, the circuit, or
the set of records that share a prompt as the unit. The largest rise was less than 0.01, in the rows of
AND and OR circuits for an input of the middle gate, and no statement here depends on it. The others
are referee G's, each marked where it stands: in the probe section, the values of AND and OR gates formed
from two look-up probes, the planted XOR code, the ranking within a left-out pair of lines and the XOR
formed from two look-ups; and below, the fits that I did not make again, the cause of the differences
between fits, and what a fit run to convergence changes. Four are referee H's, also marked where they
stand in the probe section: the class-mean direction by the input line left out, the cases with the rarer
value on an unseen combination by gate line, the ranking for an XOR by gate line, and that the
alternation for the fourth input line survives a fit run to convergence.

The probe run was made twice, and the two tables agree in every class-mean readoff, count and guess. The
logistic regression does not repeat exactly. Of its 2,286 accuracies 176 differ between the two runs, 136
of them by one test case and 22 by two to four, and the 18 that differ by more are all in one probe that
reads nothing (table `lm_probe_runs`). The same states fitted in two processes differ in the same way, in
5 of 126 entries by one test case each, so the difference lies in the fit and need not lie in the forward
pass. I had given a cause here, that the fit stops at its iteration limit at some layers, and for these
fits it was false: of the 126, made again, none reaches the limit of 300 iterations (the largest count
is 200) and none raises a convergence warning. Referee G found the same for the 4,104 fits that can be
made again from the saved states, and names the cause. The solver stops on its default tolerance, short
of the optimum, and where it stops depends on the order of the arithmetic. I then wrote that referee G
had found this for every fit, which the report does not say. Referee H pointed out that the states at
the name, value, newline and answer tokens are not saved, that 1,260 of the 2,286 accuracies belong to
probes at those tokens, and that all 18 large differences are among them. The logs of the runs settle
most of that (`src/probe_log_warnings.py`). A fit prints a notice when it starts and scikit-learn's
convergence warning when it stops at its iteration limit, so the place of a warning in the log names the
fit. The first run has 1,242 fits and 16 warnings, the second 1,242 and 17. All 33 are in one fit, the
probe at the name token fitted to all kinds, in 16 and in 17 of its 18 layers, and that is the fit with
the 18 large differences. So one probe does stop at its iteration limit, the one that reads nothing,
and its accuracies are those of an unfinished fit. No other fit of the two runs raises the warning, and
none of the 3,438 fits of the stricter tests does. For the other probes at tokens whose states are not
saved, the absence of a warning is all that is known of how their fits end. These counts say how far
two runs of the same fit agree and not how far the fit is from a converged one. The referee's fit to
convergence changes 55 of the 360 entries of the stricter tests, by up to 15 of 1,200 test cases, and
moves the ranges quoted in the probe section by 0.01 at most.
The ranges that the probe section quotes from the probe table (the second level, the last prompt token,
and the earlier 0.69 to 0.75) are the same in both runs.

No referee has read the changes made in response to referee H. In the two-level section they are the
comparison of the edits with the difference by the value of `c` for the gate on the first and third
line, the edit of twice the length by gate and word, the part where the gate is read against where it is
hidden by form, the paragraph on what departs from the circuit, and the standard errors within pairs of
groups. In the probe section they are the comparisons by gate line and the sentences on the control. In
this section they are the reading of the logs for convergence warnings and the paragraph on referee H.
The corresponding sentences of the short answer and of "Limits" are new as well, and so are the tables
that `lm_depth2_edit`, `lm_probe_splits` and `lm_probe_runs` print for all of this. I compared each new
number with the table output myself. Where referee H's report gives the same quantity, my tables have
the referee's values. The
standard errors of the small-model tables treat pairs of prompts as independent. Their result files store
means and standard errors only, so referee F could not examine the units, and nobody has.

Of Part 3, no referee has read what I wrote after referee M's report. That is every passage changed for
it: the paragraphs on whether the input edit writes a value and on its random-direction controls, the
paragraphs on Phi-4's gate lines, on the asymmetry of its output edits and on what that section
concludes, the head of the part, the short answer, the procedure, "Limits" and this section. It is also
the second draw of the controls, the code added to `src/lm_depth2_dir.py` and `src/report_tables.py`,
and what the tables newly print: in `big_input_summary` the net measure, the counts by cell and the
second draw, in `big_swap` the split by the direction of the edit for every condition, and in
`big_dir_edit` the sizes of the edits. I compared each number of these passages with the table output
myself. Where referee M's report gives the same quantity my tables have the referee's values, with one
exception: for the size of Phi-4's value edit the referee used directions of its own and got figures a
little below mine, which use the directions and steps of the run. Of what I had changed for referee L,
referee M read the passages, the code and my responses, and did not run `src/report_tables.py` or
`src/check_readme.py`. Of what I had changed for referee K, referee L read the passages on the
two control runs and on Phi-4 and sampled fifteen of my responses, which all matched the text. The rest
of those changes, in the read-off section, the cross of the routes and the chain section with its new
table, has been read by no referee. No referee loaded a model for Part 3, so no run of it was made a second time by another
agent, and the edit runs rest on the checks listed under "Checks of Part 3".

Of Part 4, a referee read every section at some stage, and no referee has read any section as it now
stands. The saved-state half was rewritten after the sixteenth review and changed again after the
twenty-first, which reviewed its headings and lead sentences and not its text; the argument of its last
paragraph on the two gate words' vectors, that longer vectors alone give most of the open cells' rise, is
mine and unread. The write-in sections were rewritten after the eighteenth review and changed after the
twentieth and the twenty-first; the twentieth referee read one paragraph and one table of them. The runs
at the operand tokens of the gate's line, and the paragraphs, the tables and the figure that report them,
have been read by no referee. That includes the finding that an operand's token hands the answer more
than its operand's value, and the two readings of it. The two chat sections were changed after the
twentieth review. The control runs of the chat questions, their table and the paragraphs that report them
were kept out of that review because the runs had not finished, and the run with the other digit in the
transcript and the two reports of var4 was made after it. The summary of Part 4 entered the README
rewritten, after the twenty-first review of its drafts. That referee was not given items 11 to 13 of the
list of findings, the sentences on the chat runs in the short answer and in steps 20 and 22, or the third
paragraph of the limits on Part 4. Written after that review, and read by no referee: item 7 of the list
apart from its sentences on the second operand's token alone, the paragraph that closes the list, and the
sentences on the operand tokens in the short answer, in step 21 and in the limits. In the code, no
referee has read `src/check_selftest_mutations.py`, `src/check_general_position.py`,
`src/check_draw2_states.py` and `src/check_nl_second.py`, the tables of the control runs and of the runs
at the operand tokens, or `src/lm_chat_axis.py` and the table code as changed after the last two reviews.
For those two groups of tables the second computation is `src/check_nl_second.py`, which is mine. I
compared each number of the unread passages with the table output myself, and `src/check_readme.py` finds
every decimal of the README in that output; the check shows that a table prints the number and not that
the sentence around it is right. The eight reviews of Part 4 found no misquoted number. In every draft
they found sentences that said more or less than the numbers show, and twice a figure that was computed
over the wrong unit, so that is the kind of error to expect in the unread passages. No referee loaded a
model for Part 4, so no run of it was made a second time by another agent, and the runs with edits rest
on the checks listed under "Checks of Part 4".

The reports as delivered and my response to each finding are in `verification/`.
