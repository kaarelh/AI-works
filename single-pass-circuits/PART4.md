# Part 4, the evidence: the 14B model's gate lines without an assumed direction

**Status: checked by the AI that wrote it, not by a human.**

This file holds the evidence for Part 4 of the report in [README.md](README.md). The README has the
question, the findings of this part as a list of thirteen with a closing paragraph, the method, the
limits and the checks, among them the statement of which passages no referee has read. The sections below
were part of the README until that file passed the size up to which GitHub displays a README. Nothing in
them was changed in the move except the level of the headings.

The sections use the terms of Part 3 of the README. Apart from one table on Part 3's chains of three
gates, the prompts are the 192 two-level prompts of two forms: an AND in the middle with an OR last,
written AND>OR, and an OR in the middle with an AND last, written OR>AND. The middle gate is var4 and
takes two of the three inputs as its operands; the last gate is var5 and takes var4 and the third input.
A placement is a choice of the input lines that hold the two operands and of the place of var4 in the
last line. A form has 12 placements, and a placement has 8 assignments of the inputs. A cell is a form, a
placement and a value of the third input. It is open where that value lets the middle gate's value
through to the answer, which is 0 under AND>OR and 1 under OR>AND, and hidden otherwise. The answer is
the logit of `1` minus the logit of `0` at the last token. An edit carries the answer a given fraction of
the way when, over the moves that change the gate, the summed shifts of the answer are that fraction of
the summed differences between the unedited answers of the two prompts of each move. Table names in
backticks are those of `src/report_tables.py`, whose full output is `verification/tables.md`.

## A read-off that transfers between placements also reads functions the circuit never computes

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

## What the end of a gate's line is a function of: the operands, the gate's value (clearly with an AND, weakly with an OR), and more that the gate word changes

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

## The inputs' codes stay on their lines; from layer 28 the two operands share a component along the gate word's vector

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

## What the gate word changes where the gate's value changes: a vector for each gate word, and whether the two share a part is not settled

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

## Phi-4's saved states give the same shares, and its two gate words' vectors have no positive cosine where they share no state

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

## Write-ins made of mean differences: three tokens against the rest of the prompt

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

## One vector for each gate word gives the whole states' average effect at the newline and the naming token, and differs from it by up to 3 logits on single types of move when the second operand's token is written as well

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

## Asked in words: the report of var4 moves with the states of var4's line, far enough to name the written value only when that value is the gate's common one; asked whether an edit was made the model says no in every run, and its reply to the question which line was edited does not turn towards the edited line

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

## Told beforehand: the edit carries the answer no less far after a request to work var4 out again than after the bare announcement of the overwrite, and whether the announcement lowers the way or the assurance raises it is not decided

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
