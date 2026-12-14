# Referee P: the first half of Part 4 (the saved states, described without a chosen direction)

## What was reviewed

- The text: the frozen copy of the first half of Part 4 (329 lines). Line numbers below are its lines. Line 25
  is a placeholder and was ignored.
- The tables it quotes: the frozen output of `python src/report_tables.py nl_readable`, `nl_shares`,
  `nl_split`, `nl_shape`, `nl_contrast`.
- The code: `src/lm_depth2_geom.py` (`readable`, `word_share`, `line_codes`, `group_shares`, `contrast`, the
  self-test), `src/lm_depth3_shares.py`, `src/check_shares.py`; the five table functions through what they
  print.
- The result files `results/lm_depth2_geom_coder14b_q5.json`, `results/lm_depth2_geom_phi4_q5.json`,
  `results/lm_depth3_shares_coder14b_q5.json`, and the saved states they were computed from.
- `verification/referee_N_report.md` and the section "Referee N" of `verification/responses.md`. I read them
  after I had my own findings, and used them to check each response.

The state reviewed is commit 09f4cdb6. Line numbers of `src/lm_depth2_geom.py` and every "stored" value
below are those of that commit. The repository moved while I worked. At commit e936703c the README's Part 4
holds the frozen text unchanged, plus an interim note in place of line 25, a new paragraph after line 28
(the eight states of a placement are in general position) and a figure with its paragraph after line 109.
Every sentence quoted below is in the README at e936703c. By 09:40 UTC on 14 December the working tree also
held uncommitted work by others: changes to `README.md`, to `src/lm_depth2_geom.py` (its new comments cite
the first version of this report), to `src/report_tables.py` and to the two geometry result files, new
result files for the second draw and for every layer, four new check files, a rerun script, another
referee's report and a result file of the chat runs. None of it is mine and I did not review it. I read
numbers from the two new geometry result files for one purpose, a cross-check of my own numbers (finding 4).

How I worked. My own loader parses each prompt's text (gate words, operand lines, position of `var4` in the
last line, the three values) and asserts all of it against the stored arrays for the 192 prompts of each
model. My recomputations call no project function. I loaded no model. Every script ran with one thread, at
`nice -n 10`, with `python -B`. I edited, moved or deleted no existing file, stopped no process, and
committed nothing. This report is the only file I wrote in the repository. My scripts and outputs are in
`/tmp/claude-0/s/147155282820/scratchpad/refP/` (`rp_*.py`, `out_*.txt`); that folder is not permanent, so the
outputs that carry a finding are quoted here.

## Summary of the result

The numbers of this half are right; several statements built on them say more than the numbers show, and
two are false as written. Every number in the text agrees with the tables, and every table number I
recomputed from the saved states with my own code agrees with the stored results to rounding error (largest
difference 2.7e-15). I found no bug in a code path. The outline of the description holds: most of the
newline's variation is a function of the operands, the gate word changes about a quarter of it, the AND's
contrast vector is long and repeats, and the OR's is the weaker of the two.

There are 14 findings: 3 errors (two of substance, one small), 8 weak points and 3 minor items, the last of
them a list.

- Two statements are false as written. The Phi-4 paragraph says that an OR's value "has no read-off that
  passes Part 3's criteria"; Part 3 says it passes along D, and Part 3's stored results show it (finding 1).
  The column "that step, in the form's distance from none to both" is a component of the step, not the
  step, and the two sentences built on it contradict the text's own table `nl_shape` (finding 2).
- "The code of the value is between an eighth and a sixth of what the newline holds" is the solution of a
  model whose premise fails on the same states by two exact checks, and which the text itself rejects two
  paragraphs later. The one number also hides the difference between the two gate words: every share
  measured on a form's own states, Part 3's included, is two to five times larger for the AND than for the
  OR (finding 3).
- Everything is from one draw of the solved examples. The second draw's states at the newline are saved and
  were not used. On them the outline repeats, and several quoted ranges and three statements do not
  (finding 4).
- The section on lines and roles says the change "is not the gate's value". A stored value gives part of
  that pattern by construction, and the part that concerns the operands lies along one direction, the one
  where a value would put it (finding 5).
- The column "part of it that is the own form's step" takes values from 0.12 to 0.99 where no value exists,
  so it cannot carry "mostly what its name says" (finding 6).
- The self-test of `src/lm_depth2_geom.py` still passes with 12 of 15 planted errors (finding 9). One
  statement that the text attributes to the self-test is not in it (finding 10).

On the five questions of the brief. (1) Numbers: all right; a few rounded phrases are in finding 14.
(2) Reference values: section "Reference values" below; three hold only under assumptions that the text does
not state. (3) What the description says beyond the measurements: findings 1 to 8 and 11 to 13. (4)
Self-tests: findings 9 and 10. (5) Parts 1 to 3: nothing established there is presented as new; two
statements contradict or half-quote Part 3 (findings 1 and 8).

## Changes from the first version of this report

A first version of this file was written at 09:05 UTC. This version replaces it. No finding was added,
removed or renumbered, and no label changed; the order is that of the first version. What changed:

- Finding 1. The first version set this section's read-off against my own rebuild of Part 3's direction D,
  with the share averaged over cells where Part 3 pools it. This version quotes Part 3's stored shares,
  which my code now reproduces to three decimals, and adds Part 3's direction VO and the 14B model's second
  draw. The verdict is the same and the evidence is firmer. "A direction taken from one form, like VO" was
  wrong (VO is a difference between the forms) and is gone.
- Finding 3. The quotation from referee N's finding 7 was cut so that "its size cannot be read from them"
  seemed to be about the across-form columns; in that report "them" are four numbers of the first draft.
  Corrected. "Accounts for under half of that fall" was wrong for layer 28 and is now "0.04 of a fall of
  0.07 to 0.10". "Those are Part 3's 0.22 and 0.07" is replaced by Part 3's stored numbers, and the
  regression coefficient is explained. New: the text rejects the rule's premise itself (lines 129 to 136).
- Finding 4. The OR's share on the second draw is given at every layer from 28 to 40. New: the author's
  second-draw result file, written after the first version, agrees with my numbers.
- Finding 5. "A fifth of the rise is left in the OR form" is now "at most a fifth"; two rows were added to
  the table; point (c) is reworded.
- Finding 6. "1.01 to 1.09 at layer 24" was for the three single terms; all seven are 0.97 to 1.09. A
  version of the column without a held-out direction is added.
- Finding 7. The smallest value over the placements is added.
- Finding 11. The first version said that Phi-4's open cells "give no sign of a shared part". Against the
  baseline at the gate word's token they rise as the 14B model's do, by a little over half as much.
  Reworded, with the baselines in a table.
- Finding 14. Item a gives the layers at which the OR passes on the draw of the text; item d gives the
  difference in pooling from Part 3; item m is new.
- The table of responses quotes response 6 and referee N's finding 7 exactly.
- "Not checked" no longer says that my rebuild of D is approximate.

## Findings

### 1. Error. Phi-4: "the OR's value has no read-off that passes Part 3's criteria"

Where: lines 316 to 317, and the heading at line 301 ("its known difference for the OR").

What is wrong. The sentence says the difference from the 14B model "is the one Part 3 reported", gives a
number that Part 3 did not report, and draws from it the opposite of Part 3's conclusion. Part 3 (README at
09f4cdb6, lines 2967 to 2991; the same in item 7 of its summary):

> The middle gate's value lies on a held-out direction at the token that names the gate at layers 17 to 37
> of 40, and at the newline of the gate's line at layers 20 to 24 and 26 [...] At the best layers the shares
> are 0.96 / 0.96 and 0.95 / 0.93, one threshold separates the two values over both gate words (AUC 0.99 and
> 1.00 [...])

> And only an AND's value has a direction of its own. [...] Along VO, in the OR form, it reaches 0.86 at the
> newline [...] So in Phi-4 an OR's value passes the test along the common direction D and not along a
> direction of its own.

Three read-offs have to be kept apart: Part 3's common direction D, Part 3's direction of the OR's own (VO),
and this section's read-off, the difference of the OR's class means in the OR form. The 0.85 to 0.87 of the
table at line 307 belongs to the third. It does not show that no read-off passes: D is a read-off that
passes, by Part 3's own table. And the column the text cites does not separate Phi-4 from the 14B model. On
the 14B model's second draw of the solved examples the same column is 0.84 to 0.88 at every layer from 28 to
40 (finding 4).

Evidence. The share of the OR's value in the OR form, along each held-out read-off, at the newline of the
middle line:

| read-off | Phi-4, layers 18 / 20 / 21 / 22 / 24 / 26 | 14B, draw of the text, layers 28 / 30 / 32 / 34 / 36 | 14B, second draw, layers 28 / 30 / 32 / 34 / 36 |
|---|---|---|---|
| this section's: class-mean direction of the OR form | 0.853 / 0.874 / 0.886 / 0.885 / 0.868 / 0.862 | 0.895 / 0.917 / 0.925 / 0.918 / 0.892 | 0.848 / 0.874 / 0.879 / 0.876 / 0.862 |
| Part 3's direction of the OR's own, VO | 0.781 / 0.832 / 0.862 / 0.860 / 0.810 / 0.762 | 0.927 / 0.978 / 0.976 / 0.964 / 0.944 | 0.746 / 0.877 / 0.911 / 0.921 / 0.917 |
| Part 3's common direction D | 0.859 / 0.904 / 0.929 / 0.920 / 0.903 / 0.901 | 0.968 / 0.952 / 0.934 / 0.930 / 0.884 | 0.978 / 0.979 / 0.958 / 0.952 / 0.953 |
| for the second criterion: the AND form's share along D | 0.919 / 0.933 / 0.952 / 0.955 / 0.945 / 0.941 | 0.932 / 0.947 / 0.943 / 0.928 / 0.911 | 0.901 / 0.913 / 0.918 / 0.900 / 0.889 |

The rows for VO and D are Part 3's stored values (`results/lm_depth2_classes_*.json`, under
`direction.pos.mid_nl`); my own code reproduces each of them to three decimals (`rp_vo2.py`). The first row
is this section's `share4`, from the result file at the layers it holds and from my own code at the others;
that code reproduces every stored value. With each form and placement centred, as this section scores it,
one threshold along D gives an AUROC of 0.980, 0.993, 0.994, 0.988 and 0.984 at Phi-4's layers 20, 21, 22,
24 and 26, against 0.973, 0.977, 0.976, 0.967 and 0.958 for this section's read-off (`rp_readable.py`).

The table says three things. Along D the OR passes in Phi-4 at layers 20 to 24 and 26, as Part 3 states.
Part 3's difference between the models is in the VO row: at most 0.862 in Phi-4, above 0.9 in the 14B model
at layers 28 to 37 on the draw of the text (Part 3's statement; my values at layers 28 to 36 agree) and at
layers 32 to 36 on the second draw (0.911 to 0.923). This section's read-off shows no difference between
Phi-4 (0.85 to 0.89) and the 14B model's second draw (0.85 to 0.88 in the table).

The second half of the sentence, "the difference across the forms is smaller for the OR (+0.075 to +0.081)
than for the AND (+0.100 to +0.112)", is not a difference from the 14B model either. In the 14B model the
OR's column is the smaller one at five of the six pairs of layer and draw (layers 28 and 30 of the text's
draw, and layers 28, 30 and 34 of the second).

Referee N's fix for this paragraph was to name "Part 3's result that an OR's value has no direction of its
own in Phi-4", and that report notes that "Part 3's test passes at Phi-4's newline from layer 20 only" (its
finding 12). Response 12 says the difference is now named. It is named wrongly.

Fix. Say which read-off the 0.85 to 0.87 belongs to, and give Part 3's result as Part 3 has it: along the
common direction D the OR's value passes both criteria at the newline at layers 20 to 24 and 26; along a
direction of the OR's own it does not (VO: at most 0.86; the class-mean direction used here: 0.85 to 0.89).
Give the 14B model's two draws next to it.

### 2. Error. The column "that step, in the form's distance from none to both" is a component of the step

Where: the fifth column of the table at lines 238 to 249; lines 262 to 263 and 270 to 271; the caption of
`nl_contrast` ("'own form's step': that step in units of the form's distance between none and both");
response 6 to referee N ("that step in the form's own unit").

What is wrong. The stored field `own_step` is the mean over the placements of S·u, divided by the mean base
(`src/lm_depth2_geom.py`, line 380, with `ow` filled at line 366). S is the own form's step, u the unit
direction of the same contrast vector in the placements on another pair of lines, and the base the distance
between the states with none and with both operands at 1. So the column is the component of the step along
u. The caption and the text present it as the step:

- "that step is 0.48 to 0.59 of the AND form's distance between none and both" (lines 262 to 263);
- "The OR form's own step is 0.28 to 0.37 of its distance between none and both, about half the AND's" (lines
  270 to 271).

The steps themselves are 0.76 to 0.81 (AND) and 0.67 to 0.73 (OR) of that distance. The text's own table
`nl_shape` gives these numbers for the same steps in the same unit (lines 208 to 211: 0.78 and 0.81 for the
AND form's state with both at 1, 0.73 and 0.72 for the OR form's state with none at 1, at layer 30). Two
tables of the section give different numbers for what the prose calls by one name.

Evidence (`rp_contrast.py`; newline of the middle line; c = 0 / c = 1):

| layer | vector | `own_step` as stored | length of the same step over the same base | length of the step, state units | the other form's step over the same change of the operands, state units |
|---|---|---|---|---|---|
| 28 | v_AND | 0.51 / 0.57 | 0.76 / 0.80 | 69.9 / 82.6 | 43.6 / 53.0 |
| 28 | v_OR | 0.28 / 0.28 | 0.72 / 0.67 | 53.8 / 52.1 | 58.2 / 52.9 |
| 30 | v_AND | 0.53 / 0.59 | 0.78 / 0.81 | 76.0 / 87.0 | 44.8 / 54.7 |
| 30 | v_OR | 0.30 / 0.36 | 0.73 / 0.72 | 57.8 / 60.9 | 60.5 / 54.9 |
| 34 | v_AND | 0.48 / 0.56 | 0.76 / 0.81 | 70.1 / 79.8 | 43.6 / 52.3 |
| 34 | v_OR | 0.29 / 0.37 | 0.72 / 0.73 | 55.5 / 59.0 | 58.4 / 51.4 |

The stored field is right for what the code computes (difference from my recomputation 0.0). "About half the
AND's" holds for the components (0.49 to 0.66 of the AND's). In length the OR form's step is 0.63 to 0.79 of
the AND form's in state units, and 0.84 to 0.95 of it relative to each form's own distance. The comparison
with Part 3's separations (+28.9 to +31.1 against +49.9 to +56.9) is of projections with projections and is
right for those.

Fix. Name the column "the component of that step along the direction, in the form's distance from none to
both", and write both sentences for the component, with the step's length next to it (from `nl_shape`, or
print it in `nl_contrast`). The last column of the table above is used in findings 6 and 13.

### 3. Weak. "The code of the value is between an eighth and a sixth of what the newline holds"

Where: lines 113 to 121; the heading at line 75 ("a modest shift for the gate's value"); lines 129 to 132,
which build on the sixth.

What is wrong.

(a) The number is the solution of a model, and the conclusion drops the model. With b and b' the shares of
the two groupings in the part of the state that the gate word does not change, and with value codes that
have the shares v_AND and v_OR and are uncorrelated with that part, the two columns are

    by the AND = (1 - b) v_AND + (b - 1/9) v_OR,      by the OR = (1 - b') v_OR + (b' - 1/9) v_AND.

Each column mixes the two words' values. A column is eight ninths of "the value's share" only when the two
shares are equal, the gate word adds nothing else, and what it adds is uncorrelated with the rest. The text
gives the second condition as an "If" at line 116 and concludes with "So" at line 118 without it. Equal
shares are not stated, and "uncorrelated with the rest" appears only at line 130, in the next argument. The
text then rejects that "If" itself: lines 129 to 136 conclude that "most of what the gate word changes in
how the state depends on the inputs is something other than the value of the gate".

(b) The premise can be tested on the same states, exactly, and it fails twice.

- If the gate word did nothing but add a value, then D (the AND form's state minus the OR form's) would be
  AND(a, b)·x − OR(a, b)·y for two vectors x and y, at every assignment. In the exact split of D into terms
  of the inputs, such a difference has only the pair term of the operands and the symmetric part of their two
  single terms. At layers 28, 30 and 34 that part is 0.604, 0.601 and 0.579 of the variation of D; 0.40 to
  0.42 of what the gate word changes is outside it (finding 7 has the table).
- Under the premise the contrast vectors are the value vectors themselves (v_AND = x, v_OR = y). Then
  (3/16)·|v|² over the form's variance is the value's share, the fall of the form's variation when G(a, b)·v
  is taken out of its states is the same number, and for equal shares the column times 9/8 is that number
  too. The three are not equal (`rp_account.py`, `rp_draw2.py`; the vectors are each placement's own,
  averaged over c; layers 28 / 30 / 34):

| what would be the value's share under the premise | AND, draw of the text | AND, second draw | OR, draw of the text | OR, second draw |
|---|---|---|---|---|
| the column × 9/8 (the text's rule) | 0.151 / 0.165 / 0.136 | 0.103 / 0.134 / 0.128 | 0.117 / 0.153 / 0.150 | 0.078 / 0.114 / 0.120 |
| (3/16)·\|v\|² over the form's variance | 0.336 / 0.350 / 0.319 | 0.319 / 0.338 / 0.343 | 0.313 / 0.314 / 0.298 | 0.331 / 0.325 / 0.315 |
| variation removed by taking G(a, b)·v out of the form's states | 0.249 / 0.243 / 0.205 | 0.236 / 0.246 / 0.220 | 0.013 / 0.046 / 0.051 | −0.041 / −0.016 / +0.009 |

With the vector taken from the placements on other line pairs the third row is 0.210, 0.201 and 0.167 for
the AND and 0.024, 0.050 and 0.052 for the OR on the text's draw.

(c) The two columns come out alike for the two words (+0.134 and +0.104, +0.147 and +0.136, +0.121 and
+0.133), and the text reads one size from both. Every measure taken on a form's own states separates the
two words, Part 3's stored measures among them: the four shares below are two to five times larger for the
AND than for the OR, and the regression coefficient 1.4 to 2 times (layers 28 / 30 / 34):

| measure on the form's own states | AND form, draw of the text | AND form, second draw | OR form, draw of the text | OR form, second draw |
|---|---|---|---|---|
| own grouping's share against its level b at layer 24, (x − b)/(1 − b) | 0.214 / 0.206 / 0.152 | 0.154 / 0.163 / 0.141 | 0.050 / 0.076 / 0.058 | 0.029 / 0.056 / 0.046 |
| β: regression of the form's states on the gate's value along the contrast vector (1 for a stored value) | 0.87 / 0.85 / 0.82 | 0.87 / 0.86 / 0.82 | 0.52 / 0.57 / 0.59 | 0.44 / 0.48 / 0.51 |
| share of the form's variation between the gate's two classes along that vector, β² × (3/16)·\|v\|²/variance | 0.255 / 0.251 / 0.215 | 0.241 / 0.252 / 0.231 | 0.085 / 0.103 / 0.102 | 0.064 / 0.073 / 0.083 |
| Part 3, stored (`frac_var`): share of the state's variance over the assignments of (a, b) that lies along D | 0.216 / 0.214 / 0.181 | 0.201 / 0.210 / 0.199 | 0.073 / 0.085 / 0.075 | 0.051 / 0.060 / 0.057 |
| Part 3, stored: the same along the word's own direction (VA, VO) | 0.270 / 0.260 / 0.229 | 0.251 / 0.253 / 0.228 | 0.097 / 0.110 / 0.111 | 0.083 / 0.082 / 0.086 |

β follows from the table under (b): the variation removed is (2β − 1) times the second row there. The last
two rows are read from `results/lm_depth2_classes_coder14b_q5.json` and its `_shots8` twin; the first of
them holds the 0.22 and 0.07 that the text cites. "An eighth to a sixth" is near the mean of those two
numbers (0.145) and says nothing of the factor of three between them. So the text's "It is the mean shift
that Part 3 measured by projection" (lines 119 to 121) sets one number beside two that lie outside its range
on opposite sides.

(d) The OR's column is made mostly in the AND form. The shares by form (stored under `by_form`; means over
the placements):

| layer | AND form: by the AND | by the OR | OR form: by the AND | by the OR |
|---|---|---|---|---|
| 24 | 0.243 | 0.298 | 0.235 | 0.294 |
| 26 | 0.265 | 0.289 | 0.251 | 0.301 |
| 28 | 0.405 | 0.226 | 0.271 | 0.329 |
| 30 | 0.399 | 0.212 | 0.252 | 0.348 |
| 34 | 0.358 | 0.202 | 0.236 | 0.335 |
| 40 | 0.281 | 0.174 | 0.237 | 0.281 |

From layer 24 to layers 28, 30 and 34 the AND form's own grouping gains 0.162, 0.156 and 0.115. The OR
form's own grouping gains 0.035, 0.054 and 0.041, and the control grouping in the OR form gains 0.036, 0.017
and 0.001. Of the change of the column "by the OR", 67, 61 and 70 per cent is the fall of the by-OR share in
the AND form (0.298 to 0.226, 0.212, 0.202). An AND value of a fifth of the variation accounts for 0.04 of
that fall of 0.07 to 0.10 ((0.298 − 1/9) × 0.21). Referee N's finding 7 made the point for layer 28: "The
OR's number is made mostly by the fall of the OR grouping's share in the AND form (0.298 to 0.226 from layer
24 to 28); in the OR form the two groupings rise by the same 0.035." Response 7 adopted the columns. The
caveat is not in the text, and the text reads the size of an OR's value code from that column.

(e) The range moves with the draw. On the second draw the two columns are +0.092, +0.119, +0.114 and +0.069,
+0.101, +0.107, and the text's rule gives 0.08 to 0.13 (finding 4).

Simulation (`rp_refs.py`). Planted value codes with shares 0.22 (AND) and 0.07 (OR), on a base of three line
vectors whose share by either gate is 0.31, give the columns +0.160 and +0.091; the rule reads 0.18 and
0.10. With 0.25 and no OR value at all the columns are +0.172 and +0.050; the rule reads an OR value code of
0.06.

Fix. Print the four shares by form. Say what the columns show: each grouping has 0.10 to 0.15 more share in
the form where it is the gate's value (0.07 to 0.12 on the second draw), against at most 0.053 where no
value can exist (the gate word's token on the draw of the text, the largest of the seven layers I computed
from 24 to 46). Drop "an eighth to a sixth" as the size of the value's code. If a size is wanted, give it by
word with the measure named: by the four shares of the table under (c), 0.14 to 0.27 of the AND form's
variation and 0.03 to 0.11 of the OR form's. Lines 129 to 132 need the same change (finding 7), and "four to
five times the value's part" at line 127 goes with it.

### 4. Weak. Everything is from one draw of the solved examples; the second draw's newline is saved and was not used

Where: the whole half; in particular lines 64 to 65, 113 to 119, 190 to 191, 268 to 270, 291 to 299 and 316
to 317.

What is wrong. Part 3 ran the 14B model a second time on the same 192 circuits with another draw of the
four solved examples (seed 8 in place of 7) and used it as its replication. Its saved states
(`runs/acts/coder14b_q5_depth2_shots8.npz`) hold the newline of the middle line at every layer. None of this
half's measures were run on them, and the text does not say that its ranges are from one draw.

Evidence. I ran them (`rp_draw2.py`, `rp_draw2b.py`, `rp_draw2c.py`; own code; the first draw's file
reproduces every stored number, and its states equal the per-token file bit for bit at the six layers I
compared). Newline of the middle line, layers 28 / 30 / 34 unless a layer is named:

| quantity | draw of the text | second draw |
|---|---|---|
| same grouping, by the AND | +0.134 / +0.147 / +0.121 | +0.092 / +0.119 / +0.114 |
| same grouping, by the OR | +0.104 / +0.136 / +0.133 | +0.069 / +0.101 / +0.107 |
| by the AND, by the OR at layer 40 | +0.045, +0.107 | +0.095, +0.098 |
| share the gate word changes | 0.249 / 0.246 / 0.240 | 0.258 / 0.253 / 0.250 |
| the pair (a, b) | 0.67 / 0.66 / 0.63 | 0.68 / 0.68 / 0.66 |
| own gate: one threshold | 0.997 / 0.995 / 0.990 | 0.986 / 0.987 / 0.986 |
| own gate: share, AND form / OR form | 0.95 / 0.89, 0.96 / 0.92, 0.95 / 0.92 | 0.93 / 0.85, 0.94 / 0.87, 0.94 / 0.88 |
| v_AND: length | 69.9 / 76.2 / 70.3 | 72.4 / 80.4 / 76.1 |
| v_AND: own form's part, c = 0 / c = 1 | 0.84 / 0.91, 0.86 / 0.89, 0.83 / 0.88 | 0.81 / 0.89, 0.84 / 0.89, 0.81 / 0.87 |
| v_AND: other placements, open cell | +0.82 / +0.82 / +0.79 | +0.80 / +0.80 / +0.77 |
| v_OR: length | 55.0 / 59.6 / 57.0 | 58.0 / 62.7 / 60.5 |
| v_OR: own form's part, c = 0 / c = 1 | 0.45 / 0.64, 0.49 / 0.79, 0.47 / 0.84 | 0.33 / 0.48, 0.37 / 0.57, 0.39 / 0.65 |
| v_OR: other placements, open cell | +0.64 / +0.65 / +0.63 | +0.64 / +0.63 / +0.63 |
| between the words: open cells | +0.05 / +0.19 / +0.12 | −0.02 / +0.10 / +0.10 |
| between the words: hidden cells | +0.39 / +0.44 / +0.41 | +0.30 / +0.38 / +0.44 |
| open, hidden cells at layer 40 | −0.02, +0.14 | +0.11, +0.49 |
| line and role cells at layer 30, AND form | +0.87, +0.52, +0.50, +0.30 | +0.88, +0.46, +0.51, +0.24 |
| line and role cells at layer 30, OR form | +0.87, +0.55, +0.53, +0.31 | +0.90, +0.62, +0.53, +0.35 |

A cross-check that became possible after the first version of this report: the author's uncommitted
`results/lm_depth2_geom_coder14b_q5_shots8.json` (the project's script run on the second draw) holds the
same numbers as mine wherever I compared them (`rp_cross.py`): the two columns "same grouping", the shares
by form and the own gate's two criteria at the 15 layers I had computed (24, 27 to 36, 38, 40, 44, 46); the
word share and the pair at layers 24, 28, 30, 34 and 40; the lengths, own parts and open-cell cosines of
both vectors at layers 28, 30 and 34. So the second column does not rest on my code alone.

What repeats: the onset at layers 27 to 28, the share the word changes, the pair's share, the AND's vector
(length, own part, repetition), the OR's length and repetition, and the part of D that two values could
give (0.594, 0.600, 0.597).

What does not:

- "0.10 to 0.15 more where it is the gate's value" (line 115) is 0.07 to 0.12, and "an eighth to a sixth"
  is 0.08 to 0.13 by the text's own rule.
- "for the AND the difference is back to +0.045 by layer 40, the layer by which Part 3's common direction
  has dissolved" (lines 115 to 116) and "by layer 40 little of the shared part is left at the newline (−0.02
  and +0.14)" (line 299): on the second draw the column is +0.095 at layers 38 and 40 and +0.100 at layer 44,
  and the two cosines at layer 40 are +0.11 and +0.49.
- "Only the form's own gate passes both, at layers 28 to 34 [...] shares of [...] 0.89 to 0.92 with an OR"
  (lines 64 to 65): on the second draw the OR form's share is 0.848, 0.848, 0.874, 0.870, 0.879, 0.880, 0.876,
  0.873, 0.862, 0.857, 0.843, 0.850 and 0.846 at layers 28 to 40. It never reaches the 0.9 that the text
  sets, so on that draw the form's own gate does not pass the two criteria with this section's read-off.
  That level is the one the text reports for Phi-4 and calls its difference from the 14B model (finding 1).
  Part 3's read-offs do better on that draw: D passes at five layers from 28 (Part 3's table), and VO's
  share is above 0.9 at layers 32 to 36 (table in finding 1).
- "At c = 0 only 0.45 to 0.49 of it is the OR form's step [...] At c = 1 the OR form's part is 0.64 to 0.84"
  (lines 268 to 270): 0.33 to 0.39 and 0.48 to 0.65.
- "the same line in another role gives 0.52 to 0.55" (lines 190 to 191): 0.46 and 0.62. In the OR form of
  the second draw the line still counts for more than the role (0.62 against 0.53).

Fix. Run `src/lm_depth2_geom.py` on the second draw's file for the tokens it holds, give both draws or the
range over them, and keep only the statements that hold in both. The gate word's own token is not among the
six saved tokens of that file, so the baseline rows exist for one draw only; say so. The chains and Phi-4
have one draw each.

### 5. Weak. "The operands' codes belong [...] to their role in the gate from layer 28"; "re-codes the inputs"; "is not the gate's value"

Where: the heading at line 169; lines 187 to 196.

What is wrong.

(a) A stored value gives part of this pattern by construction, and the text has no control for it. A value
written on a vector g adds g/4 to the term of each operand and nothing to the term of the third input. So
the operands' terms become more alike wherever they sit, and less like the third input's. With three line
vectors (cosine 0.4 between lines) and a stored value on a vector two, three and four line-code lengths
long, the four cells and the two cosines inside a placement are (`rp_refs.py`):

| planted | same line, same role | same line, other role | other line, same role | other line, other role | the two operands' terms | an operand and the third input |
|---|---|---|---|---|---|---|
| line codes only | +1.00 | +1.00 | +0.40 | +0.40 | +0.40 | +0.40 |
| value 2 long | +1.00 | +0.91 | +0.47 | +0.42 | +0.51 | +0.35 |
| value 3 long | +1.00 | +0.84 | +0.52 | +0.44 | +0.61 | +0.31 |
| value 4 long | +1.00 | +0.76 | +0.58 | +0.45 | +0.69 | +0.27 |

(b) On the data the two halves of the pattern behave differently under that control. I made every
single-input term of a placement orthogonal to one direction: the mean, over the placements on other line
pairs, of the form's own contrast vector averaged over c (`rp_role2.py`). The table also splits the text's
cells by which roles are compared. 14B model, newline, layer 24 → layer 30:

| cosine of two single-input terms | AND form, as measured | AND form, that one direction removed | OR form, as measured | OR form, that one direction removed |
|---|---|---|---|---|
| same line, an operand in both placements, same role | 0.89 → 0.87 | 0.87 → 0.78 | 0.91 → 0.87 | 0.90 → 0.83 |
| same line, first operand in one placement and second in the other | 0.82 → 0.80 | 0.80 → 0.69 | 0.86 → 0.78 | 0.85 → 0.72 |
| same line, operand in one placement and third input in the other | 0.79 → 0.45 | 0.78 → 0.63 | 0.82 → 0.49 | 0.81 → 0.59 |
| other line, both operands, same role | 0.45 → 0.57 | 0.40 → 0.34 | 0.48 → 0.58 | 0.46 → 0.48 |
| other line, both operands, other role | 0.44 → 0.54 | 0.39 → 0.30 | 0.47 → 0.51 | 0.45 → 0.40 |
| other line, the third input in both placements | 0.33 → 0.39 | 0.32 → 0.39 | 0.38 → 0.45 | 0.38 → 0.44 |
| other line, an operand and the third input | 0.35 → 0.11 | 0.33 → 0.22 | 0.37 → 0.16 | 0.36 → 0.23 |
| one placement: the two operands' terms | 0.47 → 0.52 | 0.44 → 0.31 | 0.48 → 0.50 | 0.47 → 0.42 |
| one placement: first operand and third input | 0.39 → 0.17 | 0.37 → 0.26 | 0.43 → 0.20 | 0.42 → 0.26 |
| one placement: second operand and third input | 0.34 → 0.09 | 0.32 → 0.19 | 0.35 → 0.14 | 0.34 → 0.19 |

At layer 30, 0.28 and 0.34 of the squared length of the two operands' terms lies along that one direction
in the AND form (0.13 and 0.16 in the OR form), and 0.02 (0.01) of the third input's; at layer 24 the three
numbers are 0.04, 0.07 and 0.02. With the direction removed, operands on different lines are no more alike
at layer 30 than at layer 24 in the AND form, and at most a fifth of the rise is left in the OR form. So
"the two inputs it names as operands are coded alike" is the common component along the contrast vector,
which is where a stored value would put it. The data do not show that this half "is not the gate's value".
Of the third input's separation, about half is left in the AND form (0.44 to 0.52 of the fall in the four
rows that set an operand against the third input) and about two thirds in the OR form (0.62 to 0.71).

(c) The text's cell "same line, other role" pools two comparisons that behave differently. First against
second operand costs 0.07 at layer 24 and 0.07 at layer 30 (0.89 and 0.82, then 0.87 and 0.80, AND form):
that cost does not change. Operand against third input falls from 0.79 to 0.45. The operands' line codes
have not been replaced: the same line read as an operand in both placements keeps its cosine. So "belong to
their role from layer 28" and "re-codes the inputs" say more than the table does. The body's "the role
counts as much as the line" is nearer, and on the second draw it holds in the AND form only (finding 4).

(d) "the gate has not acted on them (the control of the last section is at zero)" at layer 24 (lines 189 to
190): the gate word already changes 0.086 of the variation there, by the text's own table. What is at zero
is the control for the value.

What stands. The third input's term turns away from the operands' by more than the contrast vector accounts
for, and no value of the middle gate can do that, because a function of a and b has no term in c. The gate
word changes the third input's term nearly as much as an operand's: at layer 30 the half difference between
the two forms' terms is 7.7 long for c against 16.8 for their half sum, and 10.7 and 11.2 against 20.6 and
21.0 for a and b (`rp_role.py`; at layer 24: 2.7 against 9.3, and 3.2 and 3.6 against 10.7 and 10.9). That
is direct support for "more that the gate word changes", and it belongs in the text.

Fix. Add the control and the finer cells. Reword the heading and the last two sentences: the operands' codes
stay on their lines; from layer 28 the two operands' terms share a component along the gate word's contrast
vector, as a stored value would give; the third input's term separates from them, about half of that beyond
what the vector accounts for.

### 6. Weak. "For an AND the vector is mostly what its name says": the own-part column does not carry it

Where: lines 251 to 254 and 260 to 265; for Phi-4, lines 322 to 326.

What is wrong. The text gives two references for the column ("A stored value gives 1 and unrelated states
give one half") and reads 0.83 to 0.91 against them. Where no value exists the column is nowhere near one
half in this model. All values are stored in the result file; c = 0 / c = 1:

| token, layer | v_AND: own form's part | v_OR: own form's part |
|---|---|---|
| gate word of the middle line, 26 | 0.31 / 0.89 | 0.36 / 0.97 |
| gate word of the middle line, 28 | 0.48 / 0.85 | 0.26 / 0.64 |
| gate word of the middle line, 30 | 0.57 / 0.88 | 0.19 / 0.52 |
| gate word of the middle line, 34 | 0.69 / 0.90 | 0.12 / 0.38 |
| newline of the middle line, 24 | 0.99 / 0.55 | 0.38 / 0.16 |
| newline of the middle line, 26 | 0.81 / 0.76 | 0.37 / 0.29 |
| newline of the middle line, 28 | 0.84 / 0.91 | 0.45 / 0.64 |
| newline of the middle line, 30 | 0.86 / 0.89 | 0.49 / 0.79 |
| newline of the middle line, 34 | 0.83 / 0.88 | 0.47 / 0.84 |

Without a value the column runs from 0.12 to 0.99. For the AND, 0.83 to 0.91 cannot be told from the newline
at layers 24 and 26 (0.99, 0.81, 0.76; 0.98 / 0.95 at layer 24 of the second draw), or, at c = 1, from the
gate word's own token (0.85 to 0.90). The text's table has two of these baseline rows; the prose gives
baselines for the length and the cosines and none for this column. A version that uses no direction from
other placements, the share of |v_AND|² that is S·v_AND, has less spread and reads the same way: it is
0.83 / 0.88, 0.85 / 0.87 and 0.82 / 0.84 at the newline at layers 28, 30 and 34, against 0.72 / 0.87 at the
gate word's token at layer 30 and 0.72 / 0.72 at the newline at layer 26. What does change at layer 28 is
the length (27 to 70), the repetition (+0.54 to +0.82) and the component of the own step (0.19 / 0.26 to
0.51 / 0.57).

Why the references do not apply. The column is S·u / (S·u − S'·u), with S' the other form's step over the
same change of the operands. It is 1 when S' has no component along u. For a stored value that needs the
part of the step that does not depend on the gate word to be orthogonal to the value's vector; the text
does not state this. And the column is not bounded by one half and 1: with no value anywhere and the AND
form's states 1.5 times the OR form's, it is 3.00 for v_AND and −2.00 for v_OR (`rp_refs.py`). In the data
every one of the seven terms of the split is 1.20 to 1.34 times longer in the AND form than in the OR form
at layer 30, the third input's included (20.1 against 16.7); at layer 24 the seven ratios are 0.97 to 1.09.
A difference of scale between the forms pushes the AND's number up and the OR's down.

What stands. For the OR at c = 0, "the other half is a step that the AND form takes" is right, and it does
not depend on the held-out direction: the share of |v_OR|² that is S·v_OR is 0.42, 0.45 and 0.45 at layers
28, 30 and 34. At c = 0 the OR form's own step is also no longer than the AND form's step over the same
change, where the AND stays at 0 (finding 2, last column: 57.8 against 60.5 at layer 30).

Phi-4. The text gives the own part without a baseline. At the gate word's token at layers 18, 20 and 24 it
is 0.56 / 0.43, 0.64 / 0.57, 0.60 / 0.48 for v_AND and 0.43 / 0.48, 0.52 / 0.41, 0.60 / 0.41 for v_OR. So
in Phi-4 the AND's 0.81 to 0.88 is above its baseline, and the OR's 0.46 to 0.49 at c = 0 is not.

Fix. Either drop the column as evidence or quote it with its baselines. Rest "mostly what its name says" on
the length, the repetition and the component of the own step, and say what those cannot show: that the step
is the value.

### 7. Weak. "Most of what the gate word changes [...] is something other than the value of the gate"

Where: lines 129 to 138.

What is wrong. The argument has three legs. The first uses the sixth of finding 3 and "at most a twelfth",
which holds only if the two words' vectors are not negatively correlated (the share is v(3 − cos)/6 for a
value share v in both forms: 0.056, 0.069, 0.083, 0.097 for a cosine of 1, 0.5, 0, −0.5 at v = 1/6). The
other two legs (0.086 and 0.171 at layers 24 and 26; 0.20 to 0.27 at the gate word's token) show that the
word changes much where no value exists. They do not say how much of the 0.25 at layers 28 to 34 is not the
value.

An exact statement is available and is not in the text. The part of D of the form AND(a, b)·x − OR(a, b)·y
is the pair term of the operands plus the symmetric part of their two single terms; the rest of D is
orthogonal to every difference of that form (`rp_account.py`; shares of the variation of D, summed over the
placements):

| token, layer | share the gate word changes | of it: of the form two values can give | cannot be either gate's value | = a against b + third input + a with c + b with c + all three |
|---|---|---|---|---|
| gate word of the middle line, 26 | 0.274 | 0.391 | 0.609 | 0.150 + 0.214 + 0.112 + 0.112 + 0.020 |
| gate word of the middle line, 30 | 0.204 | 0.391 | 0.609 | 0.143 + 0.211 + 0.112 + 0.112 + 0.030 |
| newline of the middle line, 24 | 0.086 | 0.435 | 0.565 | 0.171 + 0.155 + 0.096 + 0.108 + 0.035 |
| newline of the middle line, 26 | 0.171 | 0.460 | 0.540 | 0.155 + 0.158 + 0.087 + 0.102 + 0.039 |
| newline of the middle line, 28 | 0.249 | 0.604 | 0.396 | 0.133 + 0.107 + 0.057 + 0.066 + 0.032 |
| newline of the middle line, 30 | 0.246 | 0.601 | 0.399 | 0.136 + 0.105 + 0.058 + 0.065 + 0.035 |
| newline of the middle line, 34 | 0.240 | 0.579 | 0.421 | 0.141 + 0.112 + 0.062 + 0.069 + 0.038 |
| newline of the middle line, 40 | 0.237 | 0.548 | 0.452 | 0.158 + 0.120 + 0.064 + 0.070 + 0.040 |

So at layers 28 to 34 at least 0.40 to 0.42 of what the gate word changes cannot be either gate's value, in
both draws (0.40 on the second) and in every placement (at least 0.32). Up to 0.58 to 0.60 has the form that
two values give, and where no value exists 0.38 to 0.46 of what the word changes has that form too. The data
bound the share that is not the value between 0.40 and 1. "Most" may be true; an exact measure shows "at
least two fifths". In Phi-4 the part that cannot be a value is 0.41 to 0.43 at layers 18 to 24 (0.62 to 0.64
at the gate word's token).

Fix. Replace the first leg by the exact split, and say "at least two fifths".

### 8. Weak. Chains: "Each gate's line repeats the two-level picture"; "this agrees with Part 3"

Where: lines 157 to 161.

What is wrong. Part 3 put the three gates on two sides of its test. Its heading is "Three gates in a chain:
the first gate and the output are stored as values, the gate between them is not", and its text says
(README at 09f4cdb6, lines 2835 to 2836; item 6 of the summary):

> By the test used throughout, one threshold and a share above 0.9 under both gate words, v2 is not a stored
> value at any of the seven tokens it was saved at, at any layer from 24 to 46.

Its table has, at the newline of each line: v1 one threshold 1.00, shares 0.98 / 0.97; v2 0.98, 0.67 / 0.88;
the output at the newline of the last line 0.96, 0.66 / 0.83, and "The output passes it at the `:` of
`answer` only". The text of Part 4 quotes the 0.98 and renders the rest as "although the read-off also moved
with the line's fresh input". That is a fair paraphrase of one sentence of Part 3 and leaves out its
verdict. The measure of this section puts all three gates on one side: at layer 30 the own value is ahead of
its controls by 0.18 for v1 (0.374 against 0.191), by 0.11 to 0.13 for v2 (0.315 against 0.190 and 0.205)
and by 0.06 to 0.10 for the output (0.311 against 0.214 and 0.246). The leads are ordered as in Part 3, and
"ahead of its control" does not tell a stored value from a read-off that leans on the fresh input. "Repeats
the two-level picture" suggests more: in the two-level circuits the gate's value passes Part 3's test at the
newline of its line.

Also, the floors for unrelated vectors are 0.07 and 0.20 for the 16 states of a chain. The text gives 0.14
and 0.43, which are for 8 states; the chain's floors are in the table's caption only. They matter for
reading the table: the pair (a, b) has 0.16 at the last gate's newline at layer 30 and 0.10 at the `:` at
layer 46, below what unrelated vectors give, and v1 has 0.07 to 0.09 on the last line, at the floor.

Fix. Say that the lead of the own value over its control is 0.18, 0.11 to 0.13 and 0.06 to 0.10 on the
three lines, that Part 3's test passes for the first gate and fails for the second and for the output at
the last line's newline, and that the share cannot tell those cases apart. Give the floors for 16 states.

### 9. Weak. The self-test of `src/lm_depth2_geom.py` passes with 12 of 15 planted errors

Where: `src/lm_depth2_geom.py`, the self-test; response 17 to referee N.

What I did. For each planted error I applied one replacement to a copy of the script in my scratch folder
(the copy is the script at commit 09f4cdb6; each replaced string occurs exactly once), and ran `--selftest 1`
on the copy (`rp_mutate.py`). Unchanged, the copy gives 31 PASS.

| planted error | result |
|---|---|
| M1 `cos_single_open` and `cos_single_hidden` swapped | 31 PASS |
| M2 `own_step` from the whole vector's projection in place of the own form's step | 31 PASS |
| M2b `own_step` divided by the base at the other value of c | 31 PASS |
| M3 direction u for `own_part` and `own_step` taken from all placements, the left-out one included | 31 PASS |
| M3b that direction taken at the other value of c | 31 PASS |
| M4 one threshold over both forms: forms and placements not centred | 31 PASS |
| M5 `share4` over all 8 states in place of the 4 at one value of c | 31 PASS |
| M6 the pooled "other gate" scores the own gate | 31 PASS |
| M7 word share: sum of squares of D not taken about its mean | caught, 1 FAIL |
| M8 `within`: "a, c" and "b, c" swapped | 31 PASS |
| M9 `cos_other_placement_open` and `cos_other_placement_hidden` swapped | caught, 1 FAIL |
| M10 the OR form's own step taken from none to both | 31 PASS |
| M11 held-out read-off: direction taken from all placements | caught, 2 FAIL |
| M12 line codes: pairs of placements on the same pair of lines included | 31 PASS |
| M13 separation: spread of the whole read-off in place of the spread within the classes | 31 PASS |

No check reads `own_step`, `base_abs`, `along_abs`, `own_along_abs`, `cos_single_hidden`, the pooled values
for the other gate and for the XOR, or the separation. The only pooled check is a count on a line, which is
the same in both forms with and without centring and does not depend on c, so it cannot see M4 or M5. The
check of `own_part` uses states in which the direction is the same in every placement and at both values of
c, so it cannot see M3 or M3b. Response 6 says `own_part` and `own_step` came "with a self-test"; the check
at lines 683 to 686 covers `own_part` and `length_abs`.

I recomputed every one of these quantities independently and the stored values are right. The finding is
about what the self-test would catch if they were not.

Fix. One planted case for each, in which the wrong version gives another number. The table of unrelated
vectors by gate word and line values already separates the two kinds of cell: assert `cos_single_open` and
`cos_single_hidden` on it (about +0.17 and +0.84). Give one planted state a part that depends on c, for the
centring, for `share4` and for the direction at the other c. Assert `own_step` on a stored value on top of
line codes, where its value is known in closed form. Give `within` a case in which "a, c" and "b, c"
differ.

### 10. Error (small). "does not touch the hidden ones (self-test)"

Where: lines 294 to 296.

What is wrong. The first half of the sentence is exact and is in the self-test. With δ(n) the difference
between the two forms of a function of the number n of all inputs at 1, v_AND at c = 0 is δ(2) − δ(1) and
v_OR at c = 1 is δ(1) − δ(2), so the open cells are exact opposites whatever the function. The second half
is not in the self-test and does not hold in general. The self-test checks `cos_other_word_open` only
(lines 634 to 640) and prints nothing for the hidden cells. In the hidden cells the two vectors are
δ(3) − δ(2) and δ(0) − δ(1), and their cosine depends on the function (`rp_refs.py`):

| a function of the number of all inputs at 1 that depends on the gate word | open cells | hidden cells |
|---|---|---|
| an unrelated vector for each word and count (the self-test's case) | −1.000 | −0.010 |
| the count itself along a vector for each word | −1.000 | −1.000 |
| "all three at 1" under an AND, "any at 1" under an OR, on one vector | 0 (both vectors are zero) | +1.000 |

So the +0.23 and +0.13 of the hidden cells where no value exists are an observation, and "the hidden cells
may overstate it" does not follow from this argument: such a function can move the hidden cells either way.

Fix. "It gives exact opposites in the open cells (self-test); in the hidden cells it can give anything from
−1 to +1." Keep the baseline rows as the evidence for the level without a value.

### 11. Weak. Phi-4: "The two words' vectors behave as in the 14B model"

Where: lines 321 to 328.

What is wrong. For the 14B model the text sets each number next to its baseline at the gate word's token.
For Phi-4 it gives the cosines between the two words' vectors without a baseline and sums them up as "behave
as in the 14B model". With the baselines the two models agree in direction and differ in size and in level
(stored values; layers 18 / 20 / 24 for Phi-4 and 28 / 30 / 34 for the 14B model):

| cosine between the two words' vectors | Phi-4, gate word's token | Phi-4, newline | 14B, gate word's token | 14B, newline |
|---|---|---|---|---|
| open cells | −0.229 / −0.254 / −0.320 | −0.077 / −0.031 / −0.010 | −0.266 / −0.262 / −0.283 | +0.054 / +0.193 / +0.116 |
| hidden cells | +0.233 / +0.219 / +0.277 | +0.341 / +0.378 / +0.353 | +0.187 / +0.225 / +0.198 | +0.390 / +0.444 / +0.414 |

Both models' cells rise from the gate word's token to the newline. Phi-4's rise is 0.15 to 0.31 in the open
cells and 0.08 to 0.16 in the hidden cells; the 14B model's is 0.32 to 0.46 and 0.20 to 0.22. In the pair of
cells that shares no state, Phi-4's cosine is never above zero. So in Phi-4 "two directions that share a
part" rests on a rise from a negative baseline and on the hidden cells, where the rise is about half the 14B
model's.

Two more differences belong in the paragraph. The OR's own part at c = 0 is at its baseline in Phi-4
(finding 6). And the shares by form make the OR's evidence thin in Phi-4 as well (stored under `by_form`):
from layer 12 to layers 18, 20 and 24 the OR form's own grouping gains 0.055, 0.053 and 0.032, and the
control grouping in the OR form gains 0.038, 0.029 and 0.016. The AND form's own grouping gains 0.139, 0.141
and 0.124, and its control +0.006, −0.001 and −0.021.

Fix. Give Phi-4's baseline rows. Say that the lengths and the repetition behave as in the 14B model, that
the cosines between the words rise from their baselines by a little over half as much, and that the open
cells stay at or below zero.

### 12. Minor. The XOR's 0.84 and 0.97, and "Two of these need no more than the codes of the operands"

Where: lines 42 to 48.

(a) "[...] line codes alone leave it at one half, so its 0.84 and 0.97 show that the token holds the operand
pair in a way that is not a sum of two operand codes." True, and the gate's own value is such a way. A
stored value alone gives the held-out read-off of the XOR an AUROC of 0.750 in both forms, 0.750 with one
threshold and a share of 1/3. Line codes plus a stored value give 0.688 (AND form) and 0.854 (OR form),
0.743 and 0.33 (`rp_refs.py`). The measured 0.84 and 0.97, 0.903 and 0.64 / 0.71 are above all of these, so
the conclusion stands and can be made stronger: the token holds more of the pair than the gate's value
supplies. The text compares with line codes only. The terms say the same: the pair term is 22.9 long in the
AND form at layer 30, and its coefficient in the two operands' terms is 0.35 and 0.40 where a value alone
gives 1 (0.15 and 0.28 in the OR form; `rp_role.py`).

(b) "Two of these need no more than the codes of the operands." For `b AND c` this is shown: three line
vectors give 0.875 and a separation of 2.0, against 0.88 to 0.89 and 1.8 to 2.1. For the other gate it is
not: three line vectors give 0.83, as the text says, and the table has 1.00 and 0.99. A count of the
operands along a line gives 1 inside a placement, 0.875 with one threshold and a share of 2/3 (self-test),
which is close to what the other gate shows in both tables (1.00 and 0.99; 0.87 to 0.89; shares 0.64 to
0.80). And at layer 24, before the value, the other gate already reads 0.92 and 0.90. Either is the evidence
the sentence needs. Response 14 has the same gap ("both gates are read from line codes alone").

### 13. Minor. `nl_shape`: "has moved away" treats the OR like the AND

Where: lines 213 to 216.

"under an OR the state with none at 1 is 0.73 and 0.72 from it (0.67 and 0.65)" is a change of 0.06 and 0.07
in a unit that itself differs between the forms. In state units, from layer 24 to layer 30 (`rp_contrast.py`;
c = 0 / c = 1):

| step | layer 24 | layer 30 | factor |
|---|---|---|---|
| AND form, one operand at 1 to both (the AND changes) | 28.1 / 28.8 | 76.0 / 87.0 | 2.70 / 3.02 |
| OR form, the same change of the operands (the OR stays at 1) | 26.3 / 27.7 | 44.8 / 54.7 | 1.70 / 1.97 |
| OR form, none to one operand at 1 (the OR changes) | 32.0 / 27.2 | 57.8 / 60.9 | 1.81 / 2.24 |
| AND form, the same change of the operands (the AND stays at 0) | 33.6 / 28.7 | 60.5 / 54.9 | 1.80 / 1.91 |

The AND's step is 1.6 to 1.7 times as long under an AND as under an OR. The OR's step is no longer under an
OR than under an AND at c = 0, and 1.11 times as long at c = 1. The relative distance rises for the OR
because the AND form's unit grows more. The paragraph should say that the move is clear for the AND and
small or absent for the OR, as lines 267 to 273 then do.

### 14. Minor. Small points

a. Lines 64 to 65, "Only the form's own gate passes both, at layers 28 to 34": the OR form's share at layer
   28 is 0.8946, under the 0.9 that the text sets. The result file holds layers 28, 30 and 34 of that range.
   With every layer computed (`rp_draw2c.py`) the share on this draw is above 0.9 at layers 29 to 35 (0.9043
   at layer 29, 0.9116 at layer 35, 0.8915 at layer 36). For the second draw see finding 4.
b. Line 53, "second table of `nl_readable`": it is the third of three.
c. Line 50, "its lessons 8 and 14": the lessons are in the section "A way to test for variables", not in
   Part 3.
d. Lines 50 to 54: the two criteria are applied here to a class-mean direction of each form. Part 3 asked
   them of one direction, D, common to both gate words. The text says which directions it uses; it should
   say that this is not Part 3's read-off, because the two give different answers for the OR (findings 1
   and 4). The share also differs in how it is pooled: here the mean over placements and values of c of the
   share in each cell, in Part 3 a ratio of sums. On this section's read-off Part 3's pooling gives the OR
   0.888, 0.897, 0.913 and 0.876 at layers 28, 29, 30 and 36 where the mean gives 0.895, 0.904, 0.917 and
   0.892 (`rp_vo2.py`). Near the 0.9 line the layers that pass depend on the pooling: 30 to 35 with Part
   3's, 29 to 35 with this section's.
e. Line 119: by the text's own rule the range is 0.117 to 0.165; the lower end is under an eighth.
f. Line 131, "at most a twelfth": needs a cosine of at least 0 between the two words' vectors (finding 7).
g. Line 291, "a tenth to a third": the ratios are 0.08, 0.30 and 0.19; both ends are rounded up.
h. Line 293, "Where no value exists (the gate word's token, the newline at layer 26)": at the newline at
   layer 26 no value is detected by the control (+0.014 and +0.012), which is less than "none exists": the
   control moves by up to 0.053 where no value can exist, and the AND's vector is already 27 long there
   against 16 at layer 24.
i. Lines 133 to 134, "a fifth to a quarter of the variation at its own token": true of layers 26 to 30; at
   the seven layers I computed from 24 to 46 it is 0.14 to 0.27.
j. Line 127, "four to five times the value's part": a whole set against one of its parts, and the part is
   the number of finding 3.
k. Line 314, "At layer 12 a grouping has the same share": +0.027 for the OR, against at most 0.013 in
   absolute value at Phi-4's gate word token.
l. Lines 277 to 280, the reference "one shared vector would give about": it holds as stated (0.503 against
   0.504 on planted states). Taken from the cosines across c in place of those across placements it is 0.71,
   0.71 and 0.68 at layers 28 to 34 against the text's 0.64, 0.64 and 0.62; the conclusion does not change.
m. Line 251, "The third column": the sentence describes the column "part of it that is the own form's
   step", which is the fourth column of the table (the second after the two label columns).

## Reference values

Derived or simulated with my own code (`rp_refs.py`).

| lines | reference in the text | what I get | holds? |
|---|---|---|---|
| 82 to 83 | eight unrelated vectors: 0.14 and 0.43 | 1/7 and 3/7 in expectation; 0.143 and 0.429 simulated | yes |
| 89 | a stored value and nothing else: 1 against 1/9 | 1.0000 and 0.1111 | exact |
| 89 to 90 | a count of the operands along a line: 2/3 in both | 0.6667 and 0.6667 | exact |
| 94 to 96 | word share 0, 1/3, 1/2 | 0.0000, 0.3333, 0.5007 | yes; the general value is 1/2 − (1/3)·x·y/(\|x\|² + \|y\|²), so 1/2 needs orthogonal vectors (2/3 for opposite ones) |
| 116 to 118 | eight ninths of the value's share | exact only for equal shares of the two words, nothing else changed, no correlation | finding 3 |
| 130 to 132 | a third or half of its own share; at most a twelfth | v(3 − cos)/6: 0.056, 0.069, 0.083, 0.097 for cos 1, 0.5, 0, −0.5 at v = 1/6 | "at most" needs cos ≥ 0 |
| 254 | own part: a stored value gives 1, unrelated states one half | 1.000; 0.49 to 0.57 | under orthogonality; neither is a bound (3.00 and −2.00 for a difference of scale); finding 6 |
| 256 to 258 | +0.87 and +0.22 for unrelated states | +0.87 and +0.22 with the mean of the other placements; +0.84 and +0.17 with single placements | yes, and in the self-test |
| 277 to 280 | the geometric mean of the two words' cosines between single placements | 0.503 against 0.504 planted | yes, for one shared vector plus parts that differ by placement |
| 44 to 46 | three line vectors: `b AND c` 0.875 and nearly its separation; both gates five sixths; XOR one half | 0.875 (separation 1.99; 1.80 with orthogonal lines), 0.833, 0.833, 0.500 | yes, and in the self-test |
| 66 to 68 | a count along a line: 1, 0.875, 2/3 | 1.000, 0.875, 0.667 | exact, and in the self-test |
| 294 to 296 | a word-dependent function of the number of all inputs: opposites in the open cells, hidden cells untouched | open −1 always; hidden from −1 to +1 | finding 10 |

## The author's responses to referee N

"True" means that the text, table or code now does what the response says.

| response | verdict |
|---|---|
| 1 | True, with two slips in the text: "at layers 28 to 34" (0.8946 at layer 28) and "its lessons" (finding 14a, c). On the second draw the OR does not pass with this read-off (finding 4). |
| 2 | True as to what was added: `word_share()` is exact, self-tested and printed, and the text gives both numbers. "Under the stated assumption": the assumption is stated in part, it fails on the data, and the text rejects it later (finding 3). |
| 3 | True: the claim is gone; the two self-tests exist and print what is said; the column is gone; the references reproduce (0.64, 0.64, 0.62 and 0.80, 0.79, 0.79). The text adds "does not touch the hidden ones (self-test)", which is not in the self-test (finding 10). |
| 4 | True. On the second draw the statement about layer 40 does not hold (finding 4). |
| 5 | True. |
| 6 | True for the assumption, `length_abs`, `own_part` with its self-test, the baseline row and the numbers. Not true that `own_step` has a self-test (finding 9), and its description is wrong (finding 2). "the table of class distances (`nl_shape`) holds the step lengths": true, and those lengths contradict the prose (finding 2). |
| 7 | True: the columns are printed and used. The earlier referee's caveat (the OR's number is made mostly by the fall of the by-OR share in the AND form; in the OR form both groupings rise by the same 0.035) is not in the text, which reads the size of an OR's value code from that column (finding 3d). |
| 8 | True. |
| 9 | True: the claim is gone and `line_codes()` has its self-tests. What the cells show is overstated (finding 5). |
| 10 | True. |
| 11 | True for the AND; for the OR see finding 13. |
| 12 | The difference is named, and named wrongly (finding 1). |
| 13 | True. The sentence that cites Part 3 for the second gate leaves out Part 3's verdict (finding 8). |
| 14 | True as to what was removed and which self-tests exist; they print 0.875, 0.83, 0.83, 0.50 and 1.00 for the parity. "Both gates are read from line codes alone" gives 0.83, not the table's 1.00 and 0.99 (finding 12b). |
| 15 | True. |
| 16 | True for the citations. Two of them misstate or shorten Part 3: Phi-4 (finding 1) and the chain's 0.98 (finding 8). The 0.22 and 0.07 are cited next to a number they do not agree with (finding 3c). |
| 17 | True: the chain self-test has 8 checks and passes (I ran it; identical to the stored log); `check_shares.txt` has the stated numbers (read, not rerun); the geometry self-test has 31 checks (ran it; identical to the stored log). What they would catch: finding 9. |
| 18 | True: the caption says so and the self-test prints "+0.34 (1/3)". |
| 19 | True. |
| 20 | "At most 0.03 ahead": true (0.032 at most). "the baselines for unrelated vectors are given in the two-level section": those are for 8 states; the chains have 16 (finding 8). |
| 21, 22, 23 | True. |
| 24 | True: the cells are given apart, the table prints both, the text quotes the open cell with its baseline, the self-test prints +0.22, +0.87, +0.20, 0 and 1/3, and the captions of `nl_split` and `nl_shape` carry the caution. |
| closing claim | True in substance. I compared the three result files with those of commit b203eacc: 30400, 38000 and 2100 values under `by_token` that exist in both, 0 differ. The response's counts (34160, 42700, 23912) are of comparisons I did not reproduce. |

## Recomputed and found correct

- Labels: gate words, operand lines, position of `var4` and input values of all 192 prompts of both models,
  parsed from the prompt texts and equal to the stored arrays. The 48 groups of 16 of the chains, from my
  own parser of the chain texts.
- Text against tables: every number of the seven tables and of the prose, Phi-4 included. The exceptions
  are the rounded phrases of finding 14.
- `group_shares`: `mid`, `mid*`, the two columns "same grouping", the pair (a, b), c, and the shares by form,
  14B model at the gate word, the newline and the token naming the gate, layers 24 to 46; Phi-4 at the gate
  word and the newline, layers 12, 18, 20, 24. Largest difference from the result files 1.1e-16.
- `word_share`: the same tokens and layers, 1.1e-16.
- `contrast`: `length_abs`, `length`, `own_part`, `own_step`, `cos_other_placement_open`,
  `cos_other_placement_hidden`, `cos_single_open`, `cos_single_hidden`, `cos_other_c`, the three cosines
  between the words and `asym`; 14B gate word and newline at layers 24 to 40, Phi-4 at layers 18, 20, 24.
  Difference 0.0 (5.6e-17 for `asym`). The references of the table at lines 282 to 289 follow from them
  (0.30, 0.37, 0.64, 0.64, 0.62, 0.58 and 0.89, 0.64, 0.80, 0.79, 0.79, 0.76).
- `readable`: AUROC, separation, `share4` and the pooled one-threshold AUROC for the own gate, the other
  gate, the XOR and `b AND c`; 14B newline at layers 24 to 40, Phi-4 newline at layers 12 to 26. Largest
  difference 2.7e-15.
- `line_codes`: the four cells and the three cosines inside a placement, 14B at layers 24 to 34 and Phi-4 at
  layers 12 to 24: exact. The distances of `nl_shape`: exact. The single inputs' share of the variance agrees
  with my term lengths (0.63 at layer 24; 0.63 and 0.65 in the two forms at layer 30).
- Chains: all 15 columns of the 8 rows of the table at lines 146 to 155, largest difference 2.2e-16. Columns
  that must be equal by construction are equal (v2 and v2*, and the three output columns, at the first
  gate's newline; the output and out* at the second gate's). "At most 0.03 ahead" at layer 26 is 0.032,
  0.011 and 0.032.
- The first draw's file `runs/acts/coder14b_q5_depth2.npz` holds, for the newline of the middle line, the
  same states as the per-token file that the results were computed from, bit for bit at layers 24, 26, 28,
  30, 34 and 40.
- "Averaged over the two values of c these are twice the vectors VA and VO of Part 3": the algebra holds
  (checked numerically against the terms of D).
- Part 3's stored shares along D, VA, VO and its class-mean direction at the newline
  (`results/lm_depth2_classes_*.json`): my code reproduces them to three decimals at 11 layers from 28 to 40
  on both draws of the 14B model and at 7 layers from 18 to 26 of Phi-4 (`rp_vo2.py`). Part 3's numbers
  cited in the text (0.135, 0.319, 0.114; 0.22 and 0.07; the separations; the 0.98) are in Part 3 as cited.
- Both self-tests as the brief names them: `python src/lm_depth2_geom.py --selftest 1` prints 31 PASS and
  `python src/lm_depth3_shares.py --selftest 1` prints 8 PASS; both outputs are identical to
  `verification/selftest_part4.txt`. Of what the text attributes to the self-test, the three line vectors
  (0.875, separation 2.0, 0.83, 0.83, 0.50), the count along a line (1.000, 0.875, 0.667), +0.22 and +0.87,
  and the −1.000 of the open cells are printed. "Does not touch the hidden ones" is not (finding 10).
  "Unrelated states give one half" is not attributed to the self-test and is not in it; it is true (0.49 to
  0.57 simulated).
- The reference values of the table above.
- My numbers for the second draw and for the layers between those of the result file agree with the
  author's two new result files, `results/lm_depth2_geom_coder14b_q5_shots8.json` and
  `results/lm_depth2_geom_coder14b_q5_dense.json`, at every value I compared (the list for the first file
  is in finding 4; for the second, the two columns "same grouping" and the shares by form at layers 27 to
  36, 38 and 40, and the own gate's two criteria at layers 27 to 40 to four decimals). This checks my
  numbers; it is not a review of those files.

## Not checked

- The second half of Part 4 (the write-ins and the chat runs), its scripts and its tables.
- The additions to the README made after the frozen copy: the paragraph on general position with
  `src/check_general_position.py`, and the figure `nl_code_coder14b_q5.png` with its paragraph.
- The uncommitted work that appeared in the working tree after the first version of this report: the
  changed scripts and result files, the new result files beyond the values named above, the new check
  files, and the other referee's report.
- Anything that needs a model run.
- Tokens other than the gate word of the middle line, the newline of the middle line and, for the shares,
  the token naming the gate. Layers other than those listed. For the second draw, tokens other than the
  newline; its file has no state for the gate word's token.
- The columns of `nl_split` on axes and on what repeats, and the "repeating" columns of `nl_shape`. The text
  does not use them.
- `src/check_shares.py` was read with its stored output and not rerun. I did not plant errors in it or in
  the chain script.
- Part 3's read-offs at tokens other than the newline, and its one-threshold AUROC as Part 3 pools it.
- On the second draw: the control of finding 5 (one direction removed), and the two criteria for functions
  other than the form's own gate.
- Parts 1 and 2, beyond the places that this half cites.
- The table functions' code; I compared their printed output with the result files and with my own numbers.
