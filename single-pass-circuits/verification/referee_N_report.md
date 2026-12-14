# Referee N: first half of Part 4 (the gate lines without an assumed direction)

Reviewed on 2026-12-14: the draft `part4_draft.md` (lines 1 to 207, written 05:41), the printed tables
`tables_geom_new.md` (05:54), `src/lm_depth2_geom.py`, `src/lm_depth3_shares.py`, `src/check_shares.py`, the
functions `nl_readable`, `nl_shares`, `nl_split`, `nl_shape`, `nl_contrast` of `src/report_tables.py`, and the three
result files `results/lm_depth2_geom_coder14b_q5.json`, `results/lm_depth2_geom_phi4_q5.json`,
`results/lm_depth3_shares_coder14b_q5.json`. "Draft line" means a line of `part4_draft.md`, "row" a line of
`tables_geom_new.md`, "README" a line of `README.md`.

Versions. The line numbers of the source files are those of commit b203eacc (07:17), which holds the versions I
reviewed. `src/lm_depth2_geom.py`, `src/report_tables.py`, `src/check_shares.py`, `src/lm_depth3_shares.py` and the
two two-level result files were changed after that commit (from 07:20 on). I have not reviewed those changes, except
for the one point noted under "Not checked".

## Corrections to the first version of this report

The first version of this file was written at 07:14 and is the one in commit b203eacc. While checking it against my
outputs I found that I had used numbers as evidence that are produced by construction, and that some sentences said
more than the numbers do. This version (07:37) corrects them in place. What changed:

1. Finding 3, third evidence bullet and the paragraph before the fix. I had quoted cosines between the two words'
   vectors "with one vector taken from the other placements" (−0.85 and −0.82 at the gate word's token, −0.61 to
   −0.68 at the newline at layers 24 and 26, +0.19 and +0.18 for the part added by layers 27 to 30). In the open
   cells that cosine is −0.87 by construction for any state that is the same function of the three lines' values in
   every placement. Those numbers are withdrawn. The cosines inside one placement, which the table prints, have no
   such term in the open and hidden cells and are the ones to use. I also withdraw the advice to print
   `cos_other_word_other_placement`: at the same c it is +0.19 by construction for such a state. The paragraph now
   sets the cosines between the two words against what one shared vector would give (a new table). The result is
   less one-sided than the first version: in the open cells the two words' vectors have a tenth to four tenths of
   the cosine of one shared vector, in the hidden cells at least half.
2. Finding 6(b). I had compared the column "other placements" at the gate word's token (+0.69 and +0.60) with the
   newline (+0.85 and +0.74) and written that the length and the repetition of v_OR at the newline are hardly above
   those at a token that cannot hold the value. For the repetition that was wrong: the column is high by
   construction at the gate word's token, and in the two cells where it is not, the OR's vector repeats with 0.65
   at the newline against 0.30 at the gate word. For the length it holds in the table's unit only (0.73 against
   0.67); in absolute length v_OR is 59.6 at the newline against 36.4 at the gate word's token. What stands is that
   the vectors are not zero where no value exists (0.43 to 0.78 of that token's extreme distance).
3. New finding 24 (weak), which is the general form of the two points above: "repeats over the placements" is high
   by construction in half of the cells. It is out of order at the end so that the numbers of the other findings
   stay as they were.
4. Finding 18: the version of the same-c cosine with one vector from the other placements is also raised by
   construction.
5. Findings 10 and 12: the first axis of Phi-4's AND form is named "number of operands at 1" by a margin of 0.01 to
   0.02 over "a AND b" (0.93 and 0.92 against 0.91). I had written that one element of the description does not hold
   in Phi-4. What does not hold is the printed name, not the axis.
6. Finding 11: under an AND the table does show class 1 nearer to class 0 at both values of c (by 0.05 and 0.14); I
   had written "at c = 1 only". Finding 9: one sentence added on the part that repeats.
7. The working copy of `nl_contrast` (after b203eacc) has a new column "other word's, other placements" with the
   caption "(nothing shared)". That follows the advice withdrawn in point 1 and is not right: see the second item
   under "Not checked".

## Summary

What I checked:

1. The labels of every prompt against its text, and the token and layer of every saved state I used, for both models
   and for the chains.
2. A sample of every kind of number, recomputed from the saved states with my own code (section "Recomputed numbers").
3. The logic of the control (`mid` against `mid*`, and every starred column of the chain table), by reasoning and by
   simulation.
4. Every number of the draft against the tables file, and the tables file against what the five table functions
   printed from the stored results at 07:03.
5. Every claim of the draft against its evidence and against Part 3 of the README.
6. The code paths of the three scripts and what their self-tests would catch.

Result. I found no wrong number and no bug in a code path. Every number I recomputed equals the stored one (the shares
to all printed digits, the chain shares to 0.00e+00), every number in the draft equals its table row, and the tables
file was byte-identical to what the five table functions printed at 07:03, before the files were changed. The
problems are in what the numbers are said to show: two statements about what was measured are wrong, one argument is
wrong, two sentences are contradicted by the stored results, one column of a table is high by construction in half
of its cells, and several descriptions go beyond their evidence or repeat Part 3.

Findings: 5 errors, 13 weak, 6 minor.

One thing in the repository changed through my work without my intending it. When my simulation script imported
`src/lm_depth2_geom.py`, Python rewrote its bytecode cache `src/__pycache__/lm_depth2_geom.cpython-312.pyc` (time
06:26:16). The file is ignored by git and is regenerated from the source. I ran everything after that with
`python -B`. I changed no source, result or run file, and I started and stopped no process other than my own scripts.
The only file of the repository that I wrote is this report. Its first version was committed by the author in
b203eacc, so this second version shows as modified in `git status`. For the second version I ran the project's
`contrast()` on made-up states twice, once from the working copy and once from a copy of the committed script that I
saved in my own folder with `git show`; both runs used `python -B` and wrote nothing in the repository.

All my scripts and their outputs are in `/tmp/claude-0/s/147155282820/scratchpad/refN/`. Each was run as

    cd /workspace/AI-works/single-pass-circuits && source /workspace/venv/bin/activate && \
    export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 && nice -n 10 python -B <script> [arguments]

The outputs that carry a finding are quoted below, because that folder is not permanent.

## Findings

### 1. Error. The test of Parts 1 to 3 is misdescribed, and it does not pass for the functions the circuit never computes

Where: draft lines 21 to 25 (heading and first two sentences), with lines 3 to 5 of the introduction and the
conclusion at lines 37 to 39.

What is wrong. The draft says: "The test for a stored value in Parts 1 to 3 was that a direction taken from some
prompts reads the value in other prompts. In the 14B model that test also passes for functions of the inputs that the
circuit never computes". Part 3's test is not that. README 1993 to 2007 builds the direction as the pair term of the
operands under an AND minus the same under an OR, which "is zero for anything that does not depend on the gate's
word, a count of the operands included", and asks two things along it: one threshold over both gate words, and the
share of the variance over the four assignments that the value accounts for. It says "Neither is enough alone ... A
stored value needs both." README 2835 repeats it: "By the test used throughout, one threshold and a share above 0.9
under both gate words". The read-off of table `nl_readable` differs from that test in three ways:

- its direction is a difference of class means inside one form, which a count of the operands produces
  (`src/lm_depth2_geom.py` line 200);
- its score is an AUROC over the 8 states of one placement and one form (lines 202 to 205), so the threshold is free
  in each of the 24 groups;
- it has no share criterion.

Evidence. I applied Part 3's two criteria to the directions of `nl_readable` themselves (`diag.py coder14b_q5 m_nl
24,26,28,30`, block D7 of `diag_coder14b_m_nl.txt`). Newline of the middle line, means over the two forms unless two
values are given (AND form / OR form):

| layer | function | AUROC per placement and form (the table's score) | one threshold over all 192 prompts, each form and placement centred | share of the variance over the four (a, b) at one c |
|---|---|---|---|---|
| 30 | the form's own gate | 1.000 | 0.995 | 0.95 / 0.91 |
| 30 | the other gate | 0.993 | 0.881 | 0.62 / 0.75 |
| 30 | a XOR b | 0.906 | 0.903 | 0.51 / 0.67 |
| 30 | parity of the three | 0.854 | 0.862 | not defined |
| 30 | b AND c | 0.882 | 0.880 | not defined |
| 28 | the form's own gate | 1.000 | 0.997 | 0.94 / 0.89 |
| 28 | the other gate | 1.000 | 0.893 | 0.63 / 0.79 |
| 28 | a XOR b | 0.917 | 0.907 | 0.49 / 0.66 |
| 26 | the form's own gate | 0.958 | 0.897 | 0.73 / 0.76 |
| 24 | the form's own gate | 0.938 | 0.872 | 0.66 / 0.76 |
| 24 | the other gate | 0.910 | 0.859 | 0.74 / 0.66 |

With the two criteria the form's own gate passes at layer 30 and no function that the circuit does not compute comes
near (shares 0.49 to 0.79). At layer 28 the own gate misses by 0.01 in the OR form with this class-mean direction;
Part 3's own direction gives 0.95 there (README 2015). I did not build Part 3's direction D for the other functions:
D is defined for the gate only.

The conclusion of the section is also Part 3's own. README 2004 to 2006 says a single measure is not enough, lesson 8
(README 3335 to 3337) says "With AND and OR alone, both probes and edits give false positives. A linear probe can
compute an AND or an OR from readable inputs and a readable gate word", and lesson 14 (README 3362 to 3367) gives the
two-question test as the remedy. Part 2's statement at README 1589 ("nothing at these tokens passes the test for a
variable") is about an edit, not a read-off. I did not check Part 1's tests.

Fix. Say what the table shows: a difference of class means, scored inside one placement, also reads functions the
circuit never computes; this is the reason Part 3 asked two things of a direction that a count cannot produce; with
those two criteria the other functions fail. Print the two extra columns in `nl_readable`. Remove "The test for a
stored value in Parts 1 to 3 was".

### 2. Error. "About an eighth of the token's variation is what the gate word adds"

Where: heading at draft line 44 ("an eighth the gate's word"), lines 82 to 84, and the inference at lines 73 to 74.

What is wrong. The difference `mid` minus `mid*` is not the part of the variation that the gate word adds. That part
can be computed exactly and without a direction. Take the 16 states of one placement (2 gate words by 8 assignments)
and split their variation over the assignments into the part that is the same under both words and the part that
differs between the words (the word-by-assignment term): with D the state in the AND form minus the state in the OR
form, it is half the sum of squares of D about its mean over the sum of the two forms' sums of squares. It is 0 for a
state that ignores the gate word, 1/3 for a stored value alone on one vector, and 1/2 for a value on a vector for each
word (checked on made-up states, `sim_control.txt`).

Evidence (`inter2.py`, output `inter2.txt`; `recomp2.py` and `diag.py` give the same numbers; `spread.py` gives the
range over the placements):

| token | layer | share of the variation over the assignments that differs between the two gate words | `mid` − `mid*` |
|---|---|---|---|
| newline of the middle line | 24 | 0.087 | +0.002 |
| newline of the middle line | 26 | 0.172 | +0.013 |
| newline of the middle line | 28 | 0.248 (0.235 to 0.261 over the placements) | +0.119 |
| newline of the middle line | 30 | 0.246 (0.236 to 0.260) | +0.142 |
| newline of the middle line | 34 | 0.241 | +0.127 |
| newline of the middle line | 40 | 0.237 | +0.075 |
| newline of the middle line | 46 | 0.267 | +0.071 |
| gate word of the middle line | 26 | 0.274 | not computed |
| gate word of the middle line | 30 | 0.204 | −0.007 (0.233 against 0.240) |
| token naming the middle gate in the last line | 30 | 0.303 | +0.144 |

So the gate word changes a quarter of the token's variation at layers 28 to 34, not an eighth. It already changes
0.09 and 0.17 at layers 24 and 26, where the two shares are equal. And at the gate word's own token, where no value
of the gate can exist because the names of the operands come after it, it changes 0.20 to 0.27 with no gap at all.

What the gap does measure is how much more of the variation lies between the gate's own two values than between the
other gate's. For a state made of a part that ignores the word plus a value code at right angles to it with a share f
of the variation, the gap is 8/9 of f and the word-by-assignment share is f/3 to f/2 (`sim_control.txt`, block "A
value added at right angles"). A gap of 0.14 goes with f = 0.16 and a word-by-assignment share of 0.05 to 0.08. The
observed 0.25 is three to five times that. And f = 0.16 is the size of Part 3's coordinate: along the held-out
directions of v_AND and v_OR the AND form has 0.20 to 0.22 of its variation and the OR form 0.07 to 0.09
(`diag2_coder14b_m_nl.txt`, layer 30), where README 2087 to 2088 gives 0.22 and 0.07. So the "eighth" is Part 3's
coordinate measured another way, and most of what the gate word changes at this token, about 0.17 of its variation,
is neither in the gap nor on those coordinates.

On lines 73 to 74 ("Up to layer 26 the two shares are equal ...: the state depends on the operands and not yet on
what the gate word makes of them"). Equal shares are what a state that ignores the word gives, but the converse does
not hold. Case 3 of `sim_control.txt` (the gate word rotates and rescales the whole table, no value) gives `mid`
0.144 and `mid*` 0.144 with a word-by-assignment share of 0.513. In the data, at layer 26 the gap is +0.013 and
positive in all 12 placements (+0.002 to +0.037, `spread.txt`) under a control that gives exactly 0 in each
placement, and the draft's own table at lines 172 to 173 has v_AND and v_OR 0.47 and 0.58 of the extreme distance
long at that layer. The conclusion that no value is stored at layer 26 agrees with Part 3's test (one threshold 0.90,
shares 0.73 and 0.76 in my table of finding 1), but it does not follow from the equal shares.

Fix. Add the word-by-assignment share as a column of `nl_shares`; it is exact and needs no direction. Say that the
gate word changes a quarter of the variation from layer 28 (0.09 and 0.17 at layers 24 and 26), and that the part of
it that separates the gate's two values shows as a gap of an eighth, which corresponds to a value code with about
0.16 of the variation, the size Part 3 found. Change the heading. At line 73 say that the gate word already changes
the state at layers 24 and 26, but not along the gate's value.

### 3. Error. The argument from the two open cells is wrong for the code it names, and the self-test plants another code

Where: draft lines 182 to 185; the caption of `nl_contrast` (row 989: "there both gates turn on exactly where the
number of inputs at 1 goes from one to two"); `src/lm_depth2_geom.py` docstring lines 61 to 65; self-test lines 501
to 508.

What is wrong. The draft says that "a model that wrote 'the gate is on', or 'at least two inputs are at 1', with one
vector would give a high cosine there". For "the gate is on" on one vector this is right, and it is right for every
pair of cells, not for the open ones in particular. For "at least two inputs are at 1" on one vector shared by the
two forms it is wrong. That code is the same function of the inputs in both forms, so it cancels in D (AND form minus
OR form), like everything else that does not depend on the gate word, which is the draft's own point at lines 165 to
166. It contributes nothing to v_AND or to v_OR, in any cell.

Evidence.

- `sim_geom.py`, case S4: each word's value on a vector of its own plus "at least two inputs at 1" on one vector
  shared by the two forms. Cosine in the open cells −0.09, the same as in case S3 without the shared vector.
- Case S5: no value; a table of the number of inputs at 1 that is different for each gate word. Cosine in the open
  cells −1.00. This is exact: with Δ(n) the difference of the two words' tables at count n, v_AND at c = 0 is
  Δ(2) − Δ(1) and v_OR at c = 1 is Δ(1) − Δ(2). So what the open cells detect is a function of the count of all
  inputs that depends on the gate word, and they detect it with a negative sign.
- The data show that signature where there is no value. At the gate word's own token the open-cell cosine is −0.07
  to −0.32 at every layer (rows 993 to 1004). At the newline at layers 24 and 26 it is −0.29 and −0.32 (rows 1029
  to 1032). Unrelated state differences give 0.00 there (`construct_sim.txt`, case N1), so these are below what
  nothing gives. (The first version of this report added the cosines with one of the two vectors taken from the
  other placements, −0.85 and −0.82 at the gate word's token. Those are −0.87 by construction, finding 24, and are
  withdrawn.)
- The self-test at lines 501 to 508 plants `gate(f, a, b) * maj if opn(f, c)`: the gate's value on one vector in the
  open cells only. In the hidden cell of the other form at the same c the vector is absent although two inputs can
  be at 1 there, so this is not a code of "at least two inputs at 1" shared by the two forms. The check prints
  PASS while the statement in the docstring is false.

Consequence for the text. The open cells are the pair in which what is left of a word-dependent count code pulls the
cosine down most, and they are the only pair the draft quotes for "is not one code" (+0.05 to +0.19). In the hidden
cells, which such a count code does not touch, the cosine between the two words' vectors is +0.39 to +0.44 at layers
28 to 34 (rows 1033 to 1038). At the same c it is +0.20 to +0.30, but there unrelated differences give +1/3 by
construction (finding 18), so that number shows nothing.

A cosine between two noisy vectors has to be set against what one shared vector would give. If the two words wrote
one vector, with whatever else differs from placement to placement added to it, the cosine between their vectors
inside a placement would be about the geometric mean of the cosines between two single placements of the same word
(`ceiling.py`, output `ceiling.txt`; newline of the middle line):

| layer | open cells: cosine between the words | one shared vector would give about | hidden cells: cosine between the words | one shared vector would give at most about |
|---|---|---|---|---|
| 28 | +0.05 | 0.64 | +0.39 | 0.80 |
| 30 | +0.19 | 0.64 | +0.44 | 0.79 |
| 34 | +0.12 | 0.62 | +0.41 | 0.79 |
| Phi-4, 20 | −0.03 | 0.59 | +0.38 | 0.74 |

Both reference values are upper bounds, because a same-word cosine also counts whatever else repeats over the
placements for that word. The one for the hidden cells is much more so: there the same-word cosines are raised by
construction (finding 24; 0.83 for unrelated vectors, against 0.17 in the open cells). So in the open cells the two
words' vectors have a tenth to a third of the cosine that one shared vector would give, and in the hidden cells at
least half. Neither pair of cells is clean. Where no value exists the
open cells are negative and the hidden cells positive: −0.29 and +0.17 at the newline at layer 24, −0.32 and +0.13
at layer 26, −0.26 and +0.23 at the gate word's token at layer 30 (rows 999, 1029, 1031). A function of the count of
all inputs that depends on the gate word explains the sign in the open cells: both vectors there are steps between
the counts one and two, taken in opposite directions, while the hidden cells use the counts two and three for the
AND and zero and one for the OR. So the open cells understate what the two words' vectors share and the hidden cells
may overstate it.

I checked whether the part of the state that is already there at layer 26 accounts for the low value in the open
cells. It does so only in part. For what layers 27 to 30 add to the two vectors the cosine between the words is
+0.26 in the open cells, where one shared vector would give about 0.64, and +0.47 in the hidden cells, where it
would give at most about 0.78 (`ceiling2.txt`, the same calculation on the state at layer 30 minus the state at
layer 26). At the token naming the gate at layer 30 the open cells have +0.22 and the hidden cells +0.33 (rows 1047
to 1048), where one shared vector would give about 0.64 and at most 0.67.

So the two words' vectors are not one vector, and they are far from unrelated: the cosine between them is a tenth
to four tenths of what one shared vector would give in the open cells and at least half of it in the hidden cells.
The draft's "is not one code" rests on the pair of cells that gives the lowest number, for a reason that has to do
with the count and not with the value. "Two directions that share a part" is the accurate summary. It is Part 3's
(README 2115, which has "a small part"). The statement that the two words' vectors are not the same vector stands.
The argument given for it does not, and "another code" says more than the numbers do.

Fix. Remove "or 'at least two inputs are at 1'" and the claim that the open cells test for it; correct the docstring
and the caption. Replace the self-test by two: a threshold code shared by the two forms (expected: no effect on any
cosine) and a table of the count that depends on the word (expected: −1 in the open cells). Report the open-cell and
the hidden-cell cosines between the words' vectors next to the repetition of each word's own vector in the same
cells (finding 24). Do not use the version with one vector from the other placements
(`cos_other_word_other_placement` in the JSON): for a state that is the same function of the lines' values in every
placement it is +0.19 by construction at the same c and −0.87 in the open cells.

### 4. Error. "From layer 28": the ranges hold for layers 28 to 34 only

Where: draft lines 179 to 185; rows 1039 to 1040.

What is wrong. The draft gives, "From layer 28", a cosine over the placements of 0.83 to 0.86 (AND) and 0.73 to 0.74
(OR), over c of 0.74 to 0.79 and 0.62 to 0.65, between the two words of +0.20 to +0.30, and in the open cells of
+0.05 to +0.19. Those are the rows of layers 28, 30 and 34. The row of layer 40, printed in the same table, has
+0.79 and +0.72, +0.71 and +0.57, +0.07, and −0.02 (hidden cells +0.14). At layer 46 (in the JSON, not printed) the
three cosines between the words are −0.29, −0.42 and −0.17 and v_OR is 0.84 long. Part 3 already says so: "At the
newline it dissolves in the last layers. By layer 40 the cosine between the two directions is zero, and at layer 46
it is −0.45" (README 2118 to 2120).

Fix. "At layers 28 to 34", and one sentence on layers 40 and 46 that points to Part 3.

### 5. Error. "Only at the `:` of `answer` in the last layers is a token mostly a function of one variable"

Where: draft lines 110 to 112.

What is wrong. The stored results contradict it. `results/lm_depth3_shares_coder14b_q5.json` holds the groupings `c`
and `d`, which `nl_shares` does not print. Shares of a single two-valued variable (sixteen unrelated states give
0.07):

- newline of the last gate's line: d 0.459, 0.554, 0.480 at layers 26, 28, 30;
- second operand of the last gate's line: d 0.641, 0.615, 0.570, 0.524 at layers 26 to 34;
- second operand of the second gate's line: c 0.583, 0.528, 0.514 at layers 26 to 30;
- `:` of `answer`: out 0.485, 0.629, 0.718 at layers 34, 40, 46.

In the two-level table the newline of the last line has c at 0.55, 0.54 and 0.51 at layers 28 to 34 (rows 141 to
143), and the `:` of `answer` has c at 0.50 to 0.59 from layer 28 (rows 148 to 152). A token that has just read a
fresh input is mostly a function of that input.

Fix. Restrict the sentence to the values the circuit computes ("of the gate values, only the output at the `:` of
`answer` passes one half, at layers 40 and 46"), or print the columns c and d and say what they show.

### 6. Weak. v_AND and v_OR are read as the value's code; they describe everything the gate word changes, and half of v_OR is not the OR form's step

Where: heading at draft line 160; lines 162 to 168; lines 179 to 187 ("the new facts are their size").

What is wrong.

(a) Inside one cell D has four states, so three differences: v_AND, v_OR and D(0,1) − D(1,0). Together they hold all
of D's variation in the cell. Any state that depends on the gate word in any way has a v_AND or a v_OR that is not
zero. "v_AND ... is what the AND's value adds" needs the assumption that Part 3 states when it introduces VA and VO:
"and the operands are otherwise written the same way" (README 2098). The draft drops it. What cancels in D is what
does not depend on the gate word; what remains is all that does, not the value alone.

(b) The two vectors are not zero where no value exists. At the gate word's own token no value of the gate can
exist. There v_AND is 0.43 to 0.54 and v_OR 0.53 to 0.78 of that token's extreme distance at every layer from 24 to
40 (rows 993 to 1004). In absolute length (`lengths.py`, output `lengths.txt`; means over the placements and c):

| token, layer | v_AND | v_OR | in the table's unit, the token's own extreme distance |
|---|---|---|---|
| gate word of the middle line, 30 | 31.9 | 36.4 | 0.48 and 0.67 (rows 999, 1000) |
| newline of the middle line, 26 | 27.1 | 30.3 | 0.47 and 0.58 (rows 1031, 1032) |
| newline of the middle line, 30 | 76.2 | 59.6 | 0.75 and 0.73 (rows 1035, 1036) |
| Phi-4, gate word, 20 | 11.9 | 11.5 | 0.53 and 0.54 (rows 1068, 1069) |
| Phi-4, newline, 20 | 20.2 | 16.4 | 0.66 and 0.64 (rows 1122, 1123) |

So the draft's "about three quarters of that distance" has to be read against 0.43 to 0.54 (v_AND) and 0.53 to 0.78
(v_OR) at a token that cannot hold the value, and against 0.47 and 0.58 at the newline at layer 26, where the draft
says the state does not yet depend on what the gate word makes of the operands. In absolute length the newline's vectors at layer 30 are 2.4 (v_AND)
and 1.6 (v_OR) times those of the gate word's token at the same layer (Phi-4 at layer 20: 1.7 and 1.4). The table's
unit hides the size of that gain, because the extreme distance is larger at the newline as well (102.2 and 81.8
against 66.9 and 54.5 in the AND and the OR form). It also hides the difference between the two words at the
newline (76.2 against 59.6), because each word's vector is divided by the extreme distance of its own form.

(Corrected. The first version said that for v_OR the length and the repetition at the newline are hardly above those
at the gate word's token. For the length that holds in the table's unit only (0.73 against 0.67), not in absolute
length (59.6 against 36.4). For the repetition it does not hold: the column "other placements" is high by
construction at the gate word's token, and cell by cell, finding 24, both words' vectors repeat more at the newline,
0.82 and 0.65 in the open cells against 0.46 and 0.30.)

(c) Where the classes lie along each vector (`diag2.py coder14b_q5 m_nl 26,28,30,34`; direction from the other
placements, class means relative to the class with one operand at 1, layer 30):

| vector | its length along the direction | AND form: none / both | OR form: none / both | part that is the own form's step where the value changes |
|---|---|---|---|---|
| v_AND, c = 0 | 60.0 | +0.8 / +51.3 | −14.6 / −8.7 | 51.3, or 85% |
| v_AND, c = 1 | 70.3 | −6.1 / +62.7 | −20.7 / −7.6 | 62.7, or 89% |
| v_OR, c = 0 | 48.7 | +25.1 / +21.7 | −23.6 / +2.5 | 23.6, or 48% |
| v_OR, c = 1 | 38.6 | +8.1 / +23.9 | −30.6 / +3.0 | 30.6, or 79% |

Along v_AND the AND form looks like a stored AND (none and one together, both far away) and the OR form hardly moves.
That supports the draft for the AND. Along v_OR the OR form looks like a stored OR with a step of 24 to 31, and the
AND form has the class with exactly one operand at 1 set apart from the other two by as much (c = 0: +25.1 and
+21.7). Half of v_OR at c = 0 is that. The shares of each form's variation that lie along the directions say the
same: along v_AND 0.198 and 0.222 in the AND form against 0.036 and 0.033 in the OR form; along v_OR 0.074 and 0.092
in the OR form against 0.074 and 0.034 in the AND form. At c = 0 the direction of "this OR is 1" carries as much of
the AND form's variation as of the OR form's.

(d) If v_AND and v_OR at their stated lengths were value codes at right angles to a state that ignores the word, the
value's share would be 0.39 and 0.38 at layer 30 and `mid` − `mid*` would be 0.345 (`diag_coder14b_m_nl.txt`, block
D6). It is 0.142. At layer 26 the same calculation predicts 0.18 and the gap is 0.013.

(e) The lengths of the steps between the class means, OR form over AND form (`recomp2_coder14b_m_nl.txt`): from
none to one, where the OR's value changes, 0.955 (c = 0) and 1.109 (c = 1) at layer 30, against 0.951 and 0.949 at
layer 24; from one to both, where the AND's value changes, 0.590 and 0.629, against 0.935 and 0.960 at layer 24. The
table's own ratios of mean steps are 0.97 and 1.23, and 0.56 and 0.61 (rows 722, 723). Between layers 24 and 30 the
two forms come to differ in the step where an AND changes and not in the step where an OR changes.

So "each word's vector is about three quarters of that distance long" presents as symmetric what is not. In each
form's own extreme distance the AND form's own step along its vector is 0.53 and 0.59 (51.3 of 97.4, 62.7 of 107.1)
and the OR form's is 0.30 and 0.36 (23.6 of 78.9, 30.6 of 84.6). Part 3 had the sizes already and had them unequal:
separations of +56.9 and +31.1 at layer 30 (README 2105) and 0.22 against 0.07 of the variance (README 2087). The
"length" of v_OR is about twice the OR form's own step.

Fix. State the assumption. Give the gate word's token as the baseline next to the newline, in absolute length or in
one unit for both words. Report each vector split into the two forms' steps, and give the size of a code as the own
form's step. Drop "the new facts are their size",
or say that the size is 0.5 to 0.6 of the extreme distance for an AND and 0.3 to 0.4 for an OR.

### 7. Weak. The comparison by form uses the control where it is not valid

Where: draft lines 76 to 77 ("The gap is larger with an AND in the line (0.40 against 0.23 at layer 28) than with an
OR (0.33 against 0.27)").

What is wrong. The control is exact on average over the two forms (and for one grouping across the two forms). It is
not a control inside one form: there the two shares belong to two different groupings of the same states, and a
state that ignores the gate word gives them different shares. `sim_control.txt` case 2: by form `mid` (0.475, 0.168)
and `mid*` (0.168, 0.475) for a state with no dependence on the word.

Evidence from the data (own grouping minus other grouping inside one form, newline; stored JSON and my recomputation):

| layer | 22 | 24 | 26 | 28 | 30 | 34 | 40 | 46 |
|---|---|---|---|---|---|---|---|---|
| AND form | −0.080 | −0.055 | −0.024 | +0.179 | +0.187 | +0.156 | +0.107 | +0.099 |
| OR form | +0.077 | +0.059 | +0.050 | +0.058 | +0.096 | +0.099 | +0.044 | +0.044 |

The OR form's difference at layer 28 (0.33 against 0.27) is what it was at layers 24 and 26, before the gate's value
shows. It comes from the grouping, not from the gate: the grouping by the OR has the larger share in both forms at
layer 24 (0.30 and 0.29 against 0.24 and 0.24). The gate word's own token shows the same at layer 30 with no value
possible: by form `mid` (0.201, 0.265), `mid*` (0.249, 0.230).

The valid comparison is one grouping across the two forms, which is exactly 0 in every placement for a state that
ignores the word (`spread.txt`, mean and range over the placements):

| layer | grouping by the AND: AND form − OR form | grouping by the OR: OR form − AND form |
|---|---|---|
| 24 | +0.008 | −0.005 |
| 26 | +0.014 | +0.012 |
| 28 | +0.134 (+0.107 to +0.195) | +0.104 (+0.087 to +0.116) |
| 30 | +0.147 (+0.106 to +0.196) | +0.136 (+0.115 to +0.152) |
| 34 | +0.121 | +0.133 |

By this comparison the two words are about level. The OR's number is made mostly by the fall of the OR grouping's
share in the AND form (0.298 to 0.226 from layer 24 to 28); in the OR form the two groupings rise by the same 0.035.
So the sentence's direction (an AND does more than an OR) is supported, by the table above and by finding 6, but
not by the four numbers it quotes, and its size cannot be read from them.

Fix. Quote the across-form comparison or the change from layer 24, and print the by-form values in `nl_shares` per
grouping instead of per form.

### 8. Weak. For a two-valued variable the "share" is the squared length of the difference of class means; it cannot say "what the rest is"

Where: title (draft line 1), lines 7 to 10 ("Part 4 asks what the rest is"), lines 12 to 15, lines 46 to 47 ("A
description that needs no direction").

What is wrong. The sum of squares between two groups of sizes n1 and n0 is (n1 n0 / n) times the squared distance
between the two group means. So `mid` is exactly 1.5 |g|² over the total variation for an AND, with g the
difference of class means that the script calls the plain value vector (checked on the data: `rank1.py`, largest
difference 2.8e-16 over 24 groups and two groupings). It measures a shift of the mean along one vector. It is the
"difference of class means" of draft line 4 without the hold-out, and a value written in any way that is not a mean
shift gets no share. What is new in `mid` against `mid*` is the control, not freedom from a linear code. And its
answer is Part 3's: the gap corresponds to value codes of 0.16 of the variation on average, against 0.22 and 0.07
there (finding 2). The measures that do not reduce to one direction are the four-group shares, the distances of
table `nl_shape`, and the word-by-assignment share of finding 2.

On lines 7 to 9: Part 3's table already measures the complement of the coordinate. Next to 0.135 ± 0.022 and 0.319 ±
0.041 it has "everything but the coordinate along D" at 0.114 ± 0.028 and "the two coordinates along VA and VO" at
0.154 ± 0.028 (README 2218 to 2221). The one coordinate carries as much as everything else in those three tokens.
"Left most of the effect unexplained" should say so.

Fix. Describe the first kind of evidence as an exact control for the read-off of Part 3, and use the
word-by-assignment share and the distances for what is not a mean shift.

### 9. Weak. "A code of how many inputs are at 1 in which each count has a point of its own"

Where: draft lines 135 to 139.

What is wrong. The evidence given for a count code is reproduced by a code with no count in it, and the data show
that most of the code is attached to the input lines.

- `sim_geom.py`, case S2: each of the three input lines on a vector of its own, the three vectors with a cosine of
  0.4 with each other, nothing else. The project's own `analyse` names the first repeating axis "number of inputs at
  1 (1.00)" with 0.59 of the variance. With the single inputs' share in the data (0.22 + 0.25 + 0.16 = 0.63, row
  294) that is 0.37, the draft's 0.36 and 0.37. The share of "number of inputs at 1" is 0.591 (data 0.58) and
  `mixed` is 0.67 (data 0.65). The cosines between the single inputs' terms in the data are +0.47, +0.39 and +0.35
  (`diag_coder14b_m_nl.txt`, block D1), so 0.4 is the data's value.
- The single inputs' codes belong to lines. Cosines of a single input's term between placements on other pairs of
  lines, AND form, layer 24: same line and same role +0.87, same line and other role +0.80, other line and same
  role +0.41, other line and other role +0.38 (OR form 0.89, 0.83, 0.45, 0.41). A count code gives one vector
  whatever the line.
- The column `mixed` of `nl_shape`, which the draft does not quote, is 0.65, 0.66, 0.63, 0.66 at layer 24 (rows 633
  to 636): the two states with one operand at 1 are as far from each other as class 1 is from class 0 (0.65 to
  0.67). "Class 1" is the midpoint of two distant states. There are four points, not three. In the part that
  repeats over the placements the two are 0.08 to 0.14 apart (same rows, last column), which is what codes attached
  to lines give: which line holds which operand changes from placement to placement, so the difference between the
  two states does not repeat.

What line codes do not reproduce, and what therefore does support a function of the count next to them: the pair
terms (0.11 to 0.12 each and equal for the three pairs; 0 in S2), the height of 0.35 and 0.42 (0 in S2), and the
second repeating axis "all three at 1" with 0.14 (0.00 in S2).

Fix. "At layer 24 the state holds each input line's value on a vector of its own, the three vectors with cosines of
0.35 to 0.47, and next to them a part that is a symmetric function of the count (pair terms of 0.11 to 0.12 each,
an axis 'all three at 1' with 0.14)." Quote `mixed`.

### 10. Weak. "The OR's value is not a principal axis of the code even where the gate is an OR"

Where: draft lines 156 to 158.

What is wrong. The sentence is true and shows nothing about whether the OR's value is coded. A value stored next
to a count is not a principal axis either. `sim_geom.py`, case S3 (the count of the operands on a line, the gate's
own value stored on a vector for each word, and c): the axes are "number of operands at 1 (0.99 and 0.97) 0.83; c;
a XOR b 0.06 to 0.08" in both forms, with `mid` 0.68 to 0.74 against `mid*` 0.39 to 0.45. The reason is that an OR
is half the count plus half the XOR, so a count and an OR code span the count and the XOR, and the principal axes
are those. The project's own self-test says the same: test 5 plants operands and a value and prints "axes: number of
operands at 1 0.56; a minus b 0.35; a XOR b 0.05" (`verification/selftest_part4.txt`), with no axis for the value,
under the comment "the value's axis is found beside the operands'" (`src/lm_depth2_geom.py` line 448).

The printed names are also decided by small margins, so they cannot carry the inference. From the `function` of
each stored axis I computed its cosine with the named functions (first repeating axis, newline):

| model, form, layer | with "a AND b" | with "a OR b" | with the number of operands at 1 | name printed |
|---|---|---|---|---|
| 14B, AND form, 24 | 0.63 | 0.77 | 0.86 | number of inputs at 1 (0.96) |
| 14B, OR form, 24 | 0.61 | 0.77 | 0.84 | number of inputs at 1 (0.97) |
| 14B, AND form, 30 | 0.95 | 0.50 | 0.89 | a AND b (0.95) |
| 14B, OR form, 30 | 0.68 | 0.86 | 0.94 | number of inputs at 1 (0.94) |
| Phi-4, AND form, 20 | 0.91 | 0.60 | 0.92 | number of operands at 1 (0.92) |
| Phi-4, OR form, 20 | 0.71 | 0.83 | 0.94 | number of inputs at 1 (0.95) |

In Phi-4 the AND form's axis is named "number of operands at 1" at layers 18 and 20 (rows 450, 452) by a margin of
0.01 to 0.02 over "a AND b", at a token where Part 3 finds the AND's value on a direction of its own (README 2985 to
2986). In the 14B model's OR form the axis leans towards the OR (0.86 against 0.68 at layer 30), but it leaned that
way in both forms at layer 24 (0.77 against 0.61 and 0.63), before the gate word shows. What changes between layers
24 and 30 is the AND form's axis, which turns over (0.63 and 0.77 become 0.95 and 0.50). That is the asymmetry of
findings 6, 7 and 11 again, and it is a better description than "is not a principal axis".

Fix. Remove the inference, or replace the principal axes by a quantity that a stored value would move.

### 11. Weak. "Pulled towards the gate's value and never merged"

Where: heading at draft line 114; lines 139 to 145.

What is wrong. The draft's own table does not show class 1 moving towards the class with the same value under an
OR. Under an AND it shows class 1 nearer to class 0 by 0.05 (c = 0) and 0.14 (c = 1) of the extreme distance, and
most of the change of `along` there comes from class 2 moving away.

- Under an OR, class 1 is 0.56 from class 2 at layer 24 and 0.57 at layer 30 (c = 0), and 0.66 and 0.65 (c = 1)
  (rows 635, 636, 647, 648). It has not come closer. `along` rises because the other distance grows (class 1 from
  class 0: 0.67 to 0.73, 0.65 to 0.72), and +0.07 of the +0.10 at c = 0 is there at layer 24 in both forms (rows
  633, 635). At layer 28 the OR's `along` at c = 1 is −0.01 (row 644), and at layer 40 it is +0.02 and +0.02 (rows
  655, 656).
- Under an AND, class 1 from class 0 goes from 0.67 to 0.62 (c = 0) and from 0.65 to 0.51 (c = 1); class 1 from
  class 2 goes from 0.56 to 0.78 and from 0.66 to 0.81. Most of the change of `along` is class 2 moving away.
- In absolute lengths nothing comes closer (`recomp2_coder14b_m_nl.txt`, mean distances at layers 24 and 30). The
  pair with the same value grows by 1.80 and 1.91 under an AND (33.6 to 60.5, 28.7 to 54.9) and by 1.70 and 1.97
  under an OR (26.3 to 44.8, 27.7 to 54.7). The pair that differs in value grows by 2.70 and 3.02 under an AND and
  by 1.81 and 2.24 under an OR. Under an OR at c = 0 the pair that differs in value grows no more than the pair that
  does not (1.81 against 1.70).

So the direction-free distances show the AND's value setting class 2 apart, and almost nothing for an OR at c = 0.
That is the asymmetry of findings 6 and 7, and "towards class 2 under an OR (+0.10 and +0.05)" hides it.

Fix. Describe it by the distances: under an AND the class that differs in value moves away (0.56 to 0.78, 0.66 to
0.81) and the two classes with the same value stay 0.51 to 0.62 apart; under an OR the distances change by 0.07 at
most and the distance between the two classes with the same value does not shrink.

### 12. Weak. "Phi-4 gives the same description"

Where: draft lines 189 to 207.

What is wrong.

- One sentence of the 14B description is not what Phi-4's table prints. Draft lines 155 to 156 say that what repeats
  is nearest to "a AND b" in the AND form. In Phi-4 at layers 18 and 20 the table names the AND form's first axis
  "number of operands at 1 (0.93, 0.92) 0.33", followed by "all three at 0" (rows 450, 452). The axis itself differs
  little from the 14B model's: its cosine with "a AND b" is 0.91, against 0.95 there, and the name is decided by
  0.01 to 0.02 (finding 10).
- Part 3 found a difference between the two models in exactly what this section describes: in Phi-4 "only an AND's
  value has a direction of its own. ... Along VO, in the OR form, it reaches 0.86 at the newline" (README 2984 to
  2991). The draft's Phi-4 table shows v_OR 0.64 long and repeating with +0.69, "the same picture", and does not
  mention it. The measures of this section do not show that difference. In the cells where the repetition is not
  high by construction (finding 24), Phi-4's v_OR repeats with 0.60 at the newline at layers 18 and 20 against 0.33
  and 0.35 at the gate word's token, and the 14B model's with 0.65 against 0.30 at layer 30. By this measure the
  two models are alike for an OR, and by Part 3's test they are not. The text should say which of the two it relies
  on.
- "Unrelated in the two open cells (−0.08 and −0.03)" rests on the argument of finding 3. The hidden cells have
  +0.34 and +0.38 (rows 1120 to 1123), where one shared vector would give at most about 0.74 (table in finding 3).
  The two words' vectors are not unrelated in Phi-4 either.
- `verification/check_shares.txt` covers the 14B model only: 400 shares are 10 tokens by 8 layers by 5 groupings,
  and Phi-4 has 10 layers. I recomputed Phi-4's newline rows myself and they match (section "Recomputed numbers").

For the layer: the gap opens gradually in Phi-4, +0.013, +0.032, +0.039, +0.060, +0.070, +0.093, +0.088, +0.096 at
layers 12, 13, 14, 15, 16, 17, 18, 20, and over two layers in the 14B model, +0.013, +0.046, +0.119, +0.127, +0.142
at layers 26, 27, 28, 29, 30 (`spread.txt`, `spread_odd.txt`; the odd layers are saved and are not in the stored
results). "14 to 16" against "28" is fair. Part 3's test passes at Phi-4's newline from layer 20 only (README
2970), and the text could say that the gap is there three to six layers earlier.

Fix. Say which elements are the same (the shares, the shape, the lengths) and name what is not: the printed name of
the first axis in the AND form, with its cosine to "a AND b", and Part 3's result that an OR's value has no
direction of its own in Phi-4.

### 13. Weak. Chains: "nearly as much", "most ... does not depend on the earlier gate's word", "about two thirds"

Where: draft lines 105 to 110.

What is wrong.

(a) "(v1*, c)" against "(v1, c)", 0.58 against 0.65, is dominated by c alone, which has 0.417 of the variation at
that token and layer (stored JSON, grouping `c`, not printed). Net of c the two are 0.237 and 0.158. A state that
holds exactly v1 and c on two vectors gives 1.000 against 0.619, and one that holds only v2 gives 1.000 against
0.441 (`sim_control.txt`, cases c7 and c8), so a wrong-value pair is never far below the right one.

(b) The sentence "Most of what a later line holds about the earlier gate's operands therefore does not depend on
the earlier gate's word" can be tested exactly (`chain_extra2.py`): take the part of the state that varies with a
and b, and the share of it that differs between the first gate's two words. The measure gives 0 for raw codes of a
and b, 0.333 for a stored value and 0.098 for a, b and v1 on three equal vectors.

| token, layer | part of the variation that varies with a and b | share of that part that differs between the first gate's words |
|---|---|---|
| newline of the first gate's line, 30 | 0.793 | 0.259 |
| newline of the second gate's line, 26 | 0.533 | 0.127 |
| newline of the second gate's line, 30 | 0.489 | 0.239 |
| newline of the last gate's line, 30 | 0.305 | 0.130 |
| `:` of `answer`, 46 | 0.255 | 0.271 |

At the second gate's line what the token holds about a and b depends on the first gate's word as much as at the
first gate's own line (0.24 against 0.26), and both are near what a stored value gives (0.33). The numbers do not
separate "does not depend on the earlier gate's word" from "holds the earlier gate's value". At the last line the
share is lower (0.13).

(c) "The gap is about two thirds of the first gate's" depends on the unit. As shares of each token's whole
variation it is 0.125 against 0.183, or 0.68. In absolute sums of squares it is 3784 against 7029, or 0.54. As a
share of the variation that is not the fresh input c it is 0.220 against 0.184, or 1.2 (`chain_extra.txt`). The
exact word-by-assignment shares are 0.276 for the second gate at its line and 0.237 for the first gate at its line.

Fix. Give c and d as columns, state the two pairs net of the fresh input, and replace "most ... does not depend" by
the exact share. Drop "about two thirds" or name the unit.

### 14. Weak. The read-off section: parity is not held out, and the three-point explanation does not cover what it is said to explain

Where: draft lines 35 to 42 and 147 to 149.

What is wrong.

(a) The parity of the three inputs is the same function of the three input lines in every placement. A direction
taken from "the placements on another pair of input lines" is taken from other texts of the gate line, but it is
scored on the same partition of the same input assignments. The newline's state is, for 0.83 and 0.86 of its
variation at layer 24 and 0.69 at layer 30, the same function of the line values in every placement, and at the gate
word's own token for all of it (`heldout.txt`). At that token parity is read with an AUROC of 1.000 in the AND form,
before the operands are named. Functions of the line values that no circuit of the set computes are read the same
way at the newline: var1 XOR var2 1.000 and 1.000 at layer 24, 0.917 and 0.948 at layer 30; var2 AND var3 0.986 and
0.972, 0.931 and 0.944. The 0.91 for parity is not a transfer to other variables.

(b) Every held-out placement shares one of its two operand lines with the left-out one, because there are three
input lines. With line-attached codes (finding 9) that is enough for `b AND c`: three line codes and nothing else
give 0.87 and a separation of 1.8 (`sim_geom.txt`, case S1), the data's 0.88 and 1.8.

(c) The explanation "three points that are not on a line" (lines 39 to 42, 147 to 149):

- At layer 24 the triangle is there (height 0.35 and 0.42) and the XOR is not read (0.67 and 0.66, rows 7, 8). So
  three points off a line inside a placement are not sufficient for a read-off that transfers.
- It covers functions of the number of operands at 1. Parity and `b AND c`, which lines 35 to 37 list among "these
  functions", are not such functions.
- The other gate needs no triangle. A count on a line reads both gates, as the script's self-test prints ("a count
  on a line: AND and OR are read, XOR is not: auc a AND b 1.00, a OR b 1.00"), and at layer 24 the other gate is
  read as well as the own one (0.92 and 0.90 against 0.96 and 0.92, rows 7, 8).

I checked one alternative of my own and it is mostly wrong: that the XOR is read through the own gate's direction.
With the own gate's held-out direction projected out, the XOR is still read with 0.812 and 0.906 (from 0.844 and
0.969) at layer 30, and the other gate with 0.861 and 0.944 (`xor_test.txt`).

Fix. Take parity out of the list or say that it is the same function of the input lines in every placement. Limit
the three-point explanation to the XOR of the operands from layer 28, and say that the other gate is read from the
count at every layer.

### 15. Weak. The rows of the token in the last line are shown under a control that is not exact there

Where: draft lines 54 to 59 and table rows at lines 69 to 71.

What is wrong. The control is described for "the tokens of the middle gate's line". The table then gives three rows
of the token naming the middle gate in the last line without a caveat. That token comes after the last gate's word,
and the two forms differ in that word too. A state that never sees the middle gate's word and depends on the last
gate's gives `mid` 0.955 against `mid*` 0.277 (`sim_control.txt`, case 8). The caption of `nl_shares` says so (row
107: "From the last line on the two forms also differ in the last gate's word, so the two columns are no longer an
exact control there"); the draft does not. With these two forms the two words cannot be separated at that token.

Fix. Carry the caption's sentence into the text, or drop the three rows.

### 16. Weak. Presented as new, already in Part 3

Where and what:

- Draft line 21 and lines 37 to 39 (a read-off that transfers is not enough): README 2004 to 2006, lesson 8 (3335 to
  3337), lesson 14 (3362 to 3367).
- Draft line 79 ("The value is a minor part of what the token holds"): README 2087 to 2089, "The coordinate is a
  small part of the token's state ... 0.22 ... 0.07; the rest is mostly codes of the operands themselves".
- Draft lines 181 to 187 (cosine of +0.20 to +0.30; not one code; "the new facts are ... that they are not the same
  vector"): README 2112 to 2116, cosine 0.19 to 0.31, "It holds 'the value of this AND' and 'the value of this OR'
  on two directions that share a small part". What is new is the restriction to the open cells, which rests on
  finding 3, and the lengths, which finding 6 qualifies.
- Draft lines 105 to 106 ("So the second gate's word does shape the state ... although Part 3 found no direction
  there that passes its test"): Part 3's one threshold over both gate words at 0.98 (README 2821) already implies
  it. There is no contradiction with Part 3 here, and no news.

Fix. Cite Part 3 at each place and state what the new control adds to it.

### 17. Weak. Self-tests and the check script would pass with some of the code wrong

Where: `src/lm_depth2_geom.py` self-test, `src/lm_depth3_shares.py` self-test (lines 83 to 129), `src/check_shares.py`.

Both self-tests print ALL PASS and exit 0, and their output equals `verification/selftest_part4.txt`.

- The open-cell test plants a code other than the one named (finding 3).
- No case has a state that depends on the gate word and is the same function of the lines' values in every
  placement, which is the situation at the gate word's own token. On such a state `cos_other_placement` is +0.54
  with no value present (finding 24).
- Test 5 of `lm_depth2_geom.py` (lines 448 to 453) is commented "the value's axis is found beside the operands'".
  Its condition is `0 < pair_share_of_ab < 1/3 and 1/3 < value_share < 1`, which does not look at the axes, and the
  axes it prints do not contain the value (finding 10).
- The self-test of `lm_depth2_geom.py` uses 6 placements with one order of the last line. The data have 12 with
  both orders, so the choice of the held-out placements for two orders is not exercised. I checked it on the data
  instead: line 390 excludes the same pair of lines in both orders, and my held-out numbers match.
- The chain self-test has exact expectations for v1, v1*, (a, b) and c. For the other starred columns it has loose
  bounds where the exact values are known: `v2 from v1*` below 0.6 (it is 0.238), `v2*` below 0.3 (0.086),
  `(v1*, c)` below 0.9 (0.441). It has no case for the last gate: `out`, `out*`, `out from v2*`, `(v2, d)`,
  `(v2*, d)` and `d` are not tested. Two of those columns could be swapped and it would pass.
- `check_shares.py` recomputes 11 of the chain groupings. `(v1*, c)`, `(v2*, d)`, `c` and `d` are not among them,
  and the first two are in the draft's table. For the two-level prompts it takes the labels from the saved arrays,
  not from the texts, and checks the means over all groups only, not the values by form that the draft quotes. Its
  share arithmetic is the same four lines as the script's. Line 104 indexes the layer as `layer - first`, which is
  right only while the saved layers are consecutive (they are).

My own recomputation covers what these leave open: labels from the texts, all 18 chain groupings at 8 token-layer
pairs, the by-form values, and both models.

Fix. Exact expectations for every starred column, a stored-output case in the chain self-test, the missing
groupings and the by-form values in `check_shares.py`, and a run of it for Phi-4.

### 18. Minor. "Twice the vectors VA and VO of Part 3", and a cosine that is raised by construction

Where: draft line 167 and row 989; draft lines 181 to 182 and `src/lm_depth2_geom.py` line 263.

Twice VA equals the mean of v_AND over the two values of c (checked: largest coordinate difference 0.00e+00), not
v_AND at one c, which is what the table describes. The cosine "with the other word's vector, same c" is taken inside
one placement, where the two vectors share the term ½(D(0,1) + D(1,0)); unrelated differences give +1/3 there
(`sim_geom.txt`, case S6: +0.34). The data have +0.20, +0.30 and +0.25 at layers 28, 30 and 34, which is at or
below that level. Taking one of the two vectors from the other placements is no remedy (it gives +0.16, +0.26 and
+0.21): for a state that is the same function of the lines' values in every placement that version is +0.17 to
+0.22 by construction (finding 24). The cosines across c inside one placement, in the open and the hidden cells,
have no shared term (0.00 for unrelated differences) and are the ones to quote.

### 19. Minor. "0.56 to 0.61 times as far"

Where: draft lines 143 to 145; rows 722, 723.

The two numbers are ratios of the lengths of the mean steps over the other placements. The ratio of the distances
themselves is 0.59 and 0.63. The same rows give the ratio for the step from none to one, 0.97 and 1.23 (distances
0.96 and 1.11): where the OR's value changes, the state moves as far under an AND. The text gives one of the two
ratios (see finding 6e).

### 20. Minor. Chain paragraph: baselines missing, and "nearly the same share" at layer 26

Where: draft lines 86 to 104.

The floors for sixteen states (0.07, 0.20, 0.47) are in the caption only (row 156). Several quoted values are at the
floor: v1 at the last gate's line 0.07 and 0.06, (a, b) there 0.16. At layer 26 the own value is ahead by 0.03 at
the first and at the last gate's line (0.25 against 0.22, 0.27 against 0.24) under a control that gives exactly 0;
the word-by-assignment shares at layer 26 are 0.17, 0.20 and 0.20 for the three gates at their own lines
(`chain_extra.txt`).

### 21. Minor. "The 2 forms and 12 placements"

Where: draft line 59.

At the tokens of the middle gate's line the 12 placements are 6 distinct ones counted twice: the order of the last
line cannot matter there, and the states are identical (`align_coder14b.txt`: largest difference 0.0000 between
prompts that agree in gate word, lines of a and b, and values). The means are unaffected. A range "over 12
placements" would be a range over 6.

### 22. Minor. Wording in the introduction and in the heading at line 44

Draft lines 3 to 5 say that every read-off of Parts 1 to 3 was "a difference of class means or a fitted linear
probe". Part 3's direction D is neither: it is a difference between the two forms of the pair term, with nothing
fitted (README 1993 to 1998). The heading at line 44 lists "two thirds the operand pair, one third the gate's value,
an eighth the gate's word" as if they were parts of one whole. The value's third lies inside the pair's two thirds,
and the eighth is a difference of two shares (finding 2).

### 23. Minor. What the tables do not print and the text needs

- `nl_shares`: the word-by-assignment share (finding 2); the by-form values per grouping (finding 7); the columns c
  and d of the chains (findings 5 and 13).
- `nl_contrast`: the column "other placements" by cell, with the gate word's token as its baseline (finding 24);
  the lengths in absolute units (finding 6); layer 46. The first version of this report also listed the cosine
  between the two words' vectors with one vector from the other placements. That is withdrawn (finding 24).
- `nl_split`: the most negative eigenvalue of the matrix whose axes are named. `describe()` returns it and the
  table drops it. It is −0.036 and −0.038 of the total at layer 24 (−0.008 and +0.002 at layers 28 and 30), the
  size of the third axes that the table names (0.01 to 0.02 at layer 24).

### 24. Weak (added in the second version; out of order). "Repeats over the placements" is high by construction in half of the cells

Where: draft lines 179 to 181 ("repeats over the placements (0.83 to 0.86 for an AND, 0.73 to 0.74 for an OR)"); the
Phi-4 table and text at draft lines 195 to 205; the column "cosine: other placements" of `nl_contrast`
(`cos_other_placement` in `contrast()` of `src/lm_depth2_geom.py`).

What is wrong. The placements "on another pair of input lines" are not other states in the sense this column needs.
There are three input lines. The assignment "all three lines at 1" is the same in every placement, and v_AND at
c = 1 is D at that assignment minus the mean of two others. "All three lines at 0" is the same in every placement,
and v_OR at c = 0 starts from it. So for a state that is the same function of the three lines' values whichever two
lines the gate reads, the cosine is high in those two cells whatever the state holds, and the mean over the cells is
high with it.

Evidence by simulation (`construct.py sim`, output `construct_sim.txt`, case N1). Sixteen unrelated vectors, one for
each gate word and each assignment of the three lines, the same in every placement, no gate value anywhere. The
project's `contrast()` prints `cos_other_placement` +0.54 for v_AND and +0.53 for v_OR. By cell, exact from the
coefficients of the eight states: v_AND +0.22 at c = 0 and +0.87 at c = 1; v_OR +0.87 at c = 0 and +0.22 at c = 1.

Evidence from the data. At the gate word's own token the state is exactly such a function (the share of its
variation that is the same function of the lines' values in every placement is 1.000, because the operands are not
named yet), and the column has +0.57 to +0.72 and +0.53 to +0.65 there (rows 993 to 1004). By cell
(`construct.py data`, outputs `construct_coder14b_*.txt` and `construct_phi4_*.txt`):

| token, layer | v_AND, c = 0 (open cell) | v_AND, c = 1 (hidden cell) | v_OR, c = 1 (open cell) | v_OR, c = 0 (hidden cell) |
|---|---|---|---|---|
| unrelated vectors, by construction | +0.22 | +0.87 | +0.22 | +0.87 |
| 14B, gate word, 30 | +0.46 | +0.92 | +0.30 | +0.91 |
| 14B, newline, 24 | +0.42 | +0.60 | +0.32 | +0.67 |
| 14B, newline, 26 | +0.55 | +0.71 | +0.43 | +0.77 |
| 14B, newline, 28 | +0.82 | +0.89 | +0.64 | +0.84 |
| 14B, newline, 30 | +0.82 | +0.89 | +0.65 | +0.83 |
| 14B, newline, 34 | +0.79 | +0.88 | +0.63 | +0.83 |
| Phi-4, gate word, 20 | +0.36 | +0.90 | +0.35 | +0.89 |
| Phi-4, newline, 12 | +0.19 | +0.57 | +0.21 | +0.57 |
| Phi-4, newline, 18 | +0.78 | +0.85 | +0.60 | +0.78 |
| Phi-4, newline, 20 | +0.77 | +0.85 | +0.60 | +0.78 |

At the 14B gate word's token the open cells have +0.25 to +0.47 (v_AND) and +0.17 to +0.32 (v_OR) over layers 24 to
34, and the hidden cells +0.89 to +0.93.

What this shows. In the hidden cells the newline's values from layer 28 (0.89 and 0.83 to 0.84) are at or below
those of a token that cannot hold the value (0.92 and 0.91). Those two cells say nothing. In the open cells the
repetition is real for both words: 0.82 for the AND's vector and 0.64 to 0.65 for the OR's at layers 28 and 30,
against 0.46 and 0.30 at the gate word's token and 0.42 and 0.32 at the newline at layer 24. The printed means (0.85
and 0.74) mix the two kinds of cell, overstate the repetition, and understate the difference between the two words,
which in the cells that carry information is 0.82 against 0.65 (Phi-4: 0.77 to 0.78 against 0.60). "Real" means
only that shared states do not produce it. It does not show that what repeats is the gate's value: a function of
the count of all inputs that depends on the gate word is the same in every placement and repeats with 1.00
(finding 3, case S5), and the additive case N2 below repeats with 0.57.

The same holds for every quantity that pairs a placement with "the other placements" through states with the same
line values. For the cosine between the two words' vectors with one of them taken from the other placements, case
N1 gives −0.87 in the open cells, +0.17 to +0.22 at the same c and 0.00 in the hidden cells; the data at the gate
word's token give −0.80 to −0.85 in the open cells at every layer from 24 to 34. I had used such numbers as
evidence in the first version of finding 3. Inside one placement the open and the hidden cells have no shared
state (0.00 in case N1), and the same c has +1/3 (finding 18).

A second case shows what the column cannot tell apart (`construct_sim.txt`, case N2): each input line's value on a
vector that depends on the gate word, six unrelated vectors, additive, no gate value. `cos_other_placement` is
+0.57 for both vectors, and every cosine between the two words' vectors inside a placement is −1.00.

I did not check the other "other placements" quantities for the same effect: the table of value vectors of
`nl_split` and the "repeating" columns of `nl_shape`. In the plain value vector the classes of two placements share
states as well (the AND of lines 1 and 2 and the AND of lines 1 and 3 are both 1 when all three lines are at 1), so
the question applies there. For the read-off it is finding 14.

Fix. Print the column by cell, or for the open cells only, with the gate word's token as the baseline. In the text:
"in the two cells where the comparison is not fixed by construction, the AND's vector repeats over the placements
with a cosine of 0.82 and the OR's with 0.64 to 0.65, against 0.46 and 0.30 at the gate word's own token". Add case
N1 to the self-test: a state that is the same function of the lines' values in every placement and depends on the
gate word.

## Recomputed numbers

All from the saved states with my own code (`recomp2.py`, `recomp3.py`); labels parsed from the prompt texts
(`labels2.py`). "Mine" has three decimals, the table two.

(i) Shares, 14B model. Mine | table row.

| token, layer | `mid` | `mid*` | (a, b) | c | inputs at 1 | `mid` by form (AND, OR) | `mid*` by form |
|---|---|---|---|---|---|---|---|
| newline, 24 | 0.269 \| 0.27 | 0.267 \| 0.27 | 0.584 \| 0.58 | 0.168 \| 0.17 | 0.585 \| 0.58 | (0.243, 0.294) \| (0.24, 0.29) | (0.298, 0.235) \| (0.30, 0.24) |
| newline, 26 | 0.283 \| 0.28 | 0.270 \| 0.27 | 0.597 \| 0.60 | 0.161 \| 0.16 | 0.595 \| 0.60 | (0.265, 0.301) \| (0.27, 0.30) | (0.289, 0.251) \| (0.29, 0.25) |
| newline, 28 | 0.367 \| 0.37 | 0.248 \| 0.25 | 0.667 \| 0.67 | 0.142 \| 0.14 | 0.539 \| 0.54 | (0.405, 0.329) \| (0.40, 0.33) | (0.226, 0.271) \| (0.23, 0.27) |
| newline, 30 | 0.374 \| 0.37 | 0.232 \| 0.23 | 0.664 \| 0.66 | 0.153 \| 0.15 | 0.533 \| 0.53 | (0.399, 0.348) \| (0.40, 0.35) | (0.212, 0.252) \| (0.21, 0.25) |
| newline, 34 | 0.346 \| 0.35 | 0.219 \| 0.22 | 0.631 \| 0.63 | 0.171 \| 0.17 | 0.525 \| 0.53 | (0.358, 0.335) \| (0.36, 0.33) | (0.202, 0.236) \| (0.20, 0.24) |
| newline, 46 | 0.264 \| 0.26 | 0.193 \| 0.19 | 0.554 \| 0.55 | 0.197 \| 0.20 | 0.439 \| 0.44 | (0.270, 0.258) \| (0.27, 0.26) | (0.171, 0.214) \| (0.17, 0.21) |
| token naming the gate, 26 | 0.255 \| 0.25 | 0.234 \| 0.23 | 0.519 \| 0.52 | 0.284 \| 0.28 | 0.558 \| 0.56 | (0.252, 0.258) \| (0.25, 0.26) | (0.246, 0.221) \| (0.25, 0.22) |
| token naming the gate, 30 | 0.325 \| 0.33 | 0.181 \| 0.18 | 0.555 \| 0.55 | 0.277 \| 0.28 | 0.488 \| 0.49 | (0.383, 0.268) \| (0.38, 0.27) | (0.171, 0.192) \| (0.17, 0.19) |
| token naming the gate, 34 | 0.319 \| 0.32 | 0.179 \| 0.18 | 0.539 \| 0.54 | 0.280 \| 0.28 | 0.506 \| 0.51 | (0.370, 0.267) \| (0.37, 0.27) | (0.172, 0.186) \| (0.17, 0.19) |

The gap `mid` − `mid*` by placement at the newline: +0.101 to +0.154 at layer 28, +0.110 to +0.170 at layer 30,
+0.085 to +0.150 at layer 34, positive in all 12 placements; −0.016 to +0.021 at layer 24 (`spread.txt`).

(ii) Chains. Eight token-layer pairs (newline of the first, second and last gate's line at layers 26 and 30, `:` of
`answer` at layers 30 and 46), all 18 groupings: largest difference from the stored JSON 0.00e+00 in each, and the
draft's eight rows equal rows 161, 163, 175, 177, 189, 191, 198, 201. Three of them, mine first, table second:

| token, layer | v1 | v1* | (a, b) | v2 | v2* | v2 from v1* | (v1, c) | (v1*, c) | out | out* | out from v2* | (v2, d) | (v2*, d) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| first gate's newline, 30, mine | 0.374 | 0.191 | 0.601 | 0.167 | 0.167 | 0.113 | 0.494 | 0.306 | 0.111 | 0.111 | 0.111 | 0.301 | 0.301 |
| row 163 | 0.37 | 0.19 | 0.60 | 0.17 | 0.17 | 0.11 | 0.49 | 0.31 | 0.11 | 0.11 | 0.11 | 0.30 | 0.30 |
| second gate's newline, 30, mine | 0.154 | 0.100 | 0.276 | 0.315 | 0.190 | 0.205 | 0.654 | 0.575 | 0.131 | 0.131 | 0.096 | 0.408 | 0.279 |
| row 177 | 0.15 | 0.10 | 0.28 | 0.32 | 0.19 | 0.21 | 0.65 | 0.58 | 0.13 | 0.13 | 0.10 | 0.41 | 0.28 |
| last gate's newline, 30, mine | 0.074 | 0.063 | 0.156 | 0.123 | 0.095 | 0.099 | 0.242 | 0.229 | 0.311 | 0.214 | 0.246 | 0.669 | 0.628 |
| row 191 | 0.07 | 0.06 | 0.16 | 0.12 | 0.09 | 0.10 | 0.24 | 0.23 | 0.31 | 0.21 | 0.25 | 0.67 | 0.63 |

(iii) Shape of the classes, newline, mine | rows 633 to 636 and 645 to 648.

| cell, layer | class 1 from class 0 | from class 2 | along | height | mixed |
|---|---|---|---|---|---|
| AND form, c = 0, 24 | 0.666 \| 0.67 | 0.560 \| 0.56 | +0.065 \| +0.06 | 0.353 \| 0.35 | 0.653 \| 0.65 |
| AND form, c = 1, 24 | 0.652 \| 0.65 | 0.655 \| 0.66 | −0.003 \| −0.00 | 0.421 \| 0.42 | 0.658 \| 0.66 |
| OR form, c = 0, 24 | 0.670 \| 0.67 | 0.558 \| 0.56 | +0.068 \| +0.07 | 0.354 \| 0.35 | 0.633 \| 0.63 |
| OR form, c = 1, 24 | 0.647 \| 0.65 | 0.659 \| 0.66 | −0.008 \| −0.01 | 0.419 \| 0.42 | 0.658 \| 0.66 |
| AND form, c = 0, 30 | 0.622 \| 0.62 | 0.782 \| 0.78 | −0.113 \| −0.11 | 0.486 \| 0.49 | 0.640 \| 0.64 |
| AND form, c = 1, 30 | 0.514 \| 0.51 | 0.814 \| 0.81 | −0.200 \| −0.20 | 0.417 \| 0.42 | 0.550 \| 0.55 |
| OR form, c = 0, 30 | 0.732 \| 0.73 | 0.574 \| 0.57 | +0.103 \| +0.10 | 0.414 \| 0.41 | 0.612 \| 0.61 |
| OR form, c = 1, 30 | 0.721 \| 0.72 | 0.647 \| 0.65 | +0.050 \| +0.05 | 0.466 \| 0.47 | 0.583 \| 0.58 |

The steps of rows 710 to 725 (cosine with the same form's and the other form's mean step, ratio of lengths) also
match at layers 24, 28 and 30. Mean distances none to both, none to one, one to both: layer 24, AND form 50.6, 33.6,
28.1 (c = 0) and 44.1, 28.7, 28.8 (c = 1), OR form 47.7, 32.0, 26.3 and 41.9, 27.2, 27.7; layer 30, AND form 97.4,
60.5, 76.0 and 107.1, 54.9, 87.0, OR form 78.9, 57.8, 44.8 and 84.6, 60.9, 54.7.

(iv) v_AND and v_OR, newline, mine | rows 1031 to 1038.

| vector, layer | length | other placements | other c | other word, same c | open cells | hidden cells |
|---|---|---|---|---|---|---|
| v_AND, 26 | 0.467 \| 0.47 | +0.629 \| +0.63 | +0.498 \| +0.50 | −0.175 \| −0.17 | −0.322 \| −0.32 | +0.126 \| +0.13 |
| v_OR, 26 | 0.581 \| 0.58 | +0.600 \| +0.60 | +0.527 \| +0.53 | | | |
| v_AND, 28 | 0.718 \| 0.72 | +0.856 \| +0.86 | +0.788 \| +0.79 | +0.204 \| +0.20 | +0.054 \| +0.05 | +0.390 \| +0.39 |
| v_OR, 28 | 0.728 \| 0.73 | +0.739 \| +0.74 | +0.637 \| +0.64 | | | |
| v_AND, 30 | 0.746 \| 0.75 | +0.854 \| +0.85 | +0.777 \| +0.78 | +0.304 \| +0.30 | +0.193 \| +0.19 | +0.444 \| +0.44 |
| v_OR, 30 | 0.731 \| 0.73 | +0.737 \| +0.74 | +0.647 \| +0.65 | | | |
| v_AND, 34 | 0.734 \| 0.73 | +0.835 \| +0.83 | +0.742 \| +0.74 | +0.249 \| +0.25 | +0.116 \| +0.12 | +0.414 \| +0.41 |
| v_OR, 34 | 0.729 \| 0.73 | +0.730 \| +0.73 | +0.616 \| +0.62 | | | |

Layer 46, mine (not printed): lengths 0.727 and 0.835; other placements +0.808 and +0.808; between the words −0.290
(same c), −0.420 (open), −0.168 (hidden). Gate word's own token at layer 30, mine | rows 999, 1000: 0.483 | 0.48,
+0.687 | +0.69; 0.667 | 0.67, +0.603 | +0.60; open −0.262 | −0.26.

(v) The read-off, newline, mine | rows 7 to 12 (AUROC / separation).

| form, layer | own gate | other gate | a XOR b | parity | b AND c |
|---|---|---|---|---|---|
| AND form, 30 | 1.000 / 7.90 \| 1.00 / 7.9 | 1.000 / 2.42 \| 1.00 / 2.4 | 0.844 / 1.96 \| 0.84 / 2.0 | 0.906 / 1.80 \| 0.91 / 1.8 | 0.875 / 1.76 \| 0.88 / 1.8 |
| OR form, 30 | 1.000 / 5.84 \| 1.00 / 5.8 | 0.986 / 3.07 \| 0.99 / 3.1 | 0.969 / 2.72 \| 0.97 / 2.7 | 0.802 / 1.50 \| 0.80 / 1.5 | 0.889 / 2.06 \| 0.89 / 2.1 |
| AND form, 24 | 0.958 / 2.27 \| 0.96 / 2.3 | 0.917 / 2.43 \| 0.92 / 2.4 | 0.667 / 0.82 \| 0.67 / 0.8 | 0.740 / 1.05 \| 0.74 / 1.1 | 0.861 / 1.86 \| 0.86 / 1.9 |
| OR form, 24 | 0.917 / 2.41 \| 0.92 / 2.4 | 0.903 / 2.19 \| 0.90 / 2.2 | 0.656 / 0.75 \| 0.66 / 0.8 | 0.844 / 1.32 \| 0.84 / 1.3 | 0.889 / 1.91 \| 0.89 / 1.9 |

Phi-4, newline, mine against draft lines 197 to 200 and 206 to 207:

| layer | `mid` | `mid*` | (a, b) | lengths | other placements | same c | open |
|---|---|---|---|---|---|---|---|
| 12 | 0.242 \| 0.24 | 0.229 \| 0.23 | 0.569 \| 0.57 | 0.364, 0.444 \| 0.36, 0.44 | +0.382, +0.389 \| +0.38, +0.39 | −0.150 \| −0.15 | −0.091 \| −0.09 |
| 18 | 0.339 \| 0.34 | 0.251 \| 0.25 | 0.653 \| 0.65 | 0.640, 0.623 \| 0.64, 0.62 | +0.811, +0.687 \| +0.81, +0.69 | +0.116 \| +0.12 | −0.077 \| −0.08 |
| 20 | 0.339 \| 0.34 | 0.243 \| 0.24 | 0.644 \| 0.64 | 0.662, 0.642 \| 0.66, 0.64 | +0.814, +0.688 \| +0.81, +0.69 | +0.165 \| +0.16 | −0.031 \| −0.03 |
| 24 | 0.320 \| 0.32 | 0.227 \| 0.23 | 0.613 \| 0.61 | 0.651, 0.638 \| 0.65, 0.64 | +0.796, +0.679 \| +0.80, +0.68 | +0.164 \| +0.16 | −0.010 \| −0.01 |

Phi-4 read-off at layer 20: own gate 1.000 / 5.81 and 1.000 / 4.65, other gate 1.000 / 2.83 and 1.000 / 3.05 (draft:
1.00, 5.8 and 4.6, 2.8 and 3.0).

Table `nl_split`, newline, layers 24, 28, 30, both forms (`check_split.py`): shares of the seven terms and the first
two named axes equal the stored values to 0.0e+00.

## Checked, and nothing wrong found

- Labels. The gate words, placements and input values parsed from the 192 prompt texts equal the saved arrays for
  both models; 24 groups of 8 with all assignments; the two forms differ in the two gate words only (`labels2.txt`).
  The 768 chain prompts parse into 48 groups of 16 with all assignments.
- Tokens and layers. For both models, the states at seven tokens are identical among prompts that agree in what the
  token can have read and differ where they should (`align_coder14b.txt`, `align_phi4.txt`); six tokens equal the
  separately saved arrays of the `.npz` at three layers and differ from the neighbouring layers. For the chains
  there is no second copy; the state at the first gate's newline does not depend on the later gates' words (share
  0.000), and its mean state matches the two-level newline best at the same layer for all seven layers tried
  (`chain_layers.txt`).
- Every recomputed number, as listed above.
- The draft's numbers against the tables file: no mismatch of a number. The mismatches are of statements (findings 4
  and 5). The tables file equalled, byte for byte, what `python -B src/report_tables.py nl_readable nl_shares
  nl_split nl_shape nl_contrast` printed at 07:03. The author's edit of `src/report_tables.py` of 06:38 did not
  touch these five functions (`git diff` at that time). The functions and the result files have been changed since.
- The reference values of the control: a stored value 1 against 1/9; a count on a line 2/3 for both; eight unrelated
  vectors 0.1434 and 0.4290 in 4000 draws (1/7, 3/7); sixteen 0.0667, 0.2006, 0.4669; three class codes of equal
  length 1, 1 and a height of 0.87.
- The control itself. For a state that ignores the gate word, `mid` equals `mid*` on average over the two forms in
  every placement (largest difference 5.6e-17 in 200 made-up placements). It is not valid inside one form (finding
  7) and not exact after the last gate's word (finding 15).
- Every starred column of the chain table is an exact control, and the chain text uses each validly. A state blind
  to the first gate's word gives v1 = v1*, v2 = `v2 from v1*`, (v1, c) = (v1*, c); blind to the second gate's word,
  v2 = v2*, out = `out from v2*`, (v2, d) = (v2*, d); blind to the last gate's word, out = out* (equal to 1e-9 in
  simulation, and unequal otherwise).
- Code paths of the three scripts: grouping keys, which prompts enter a mean, the choice of held-out placements
  (line 390 of `lm_depth2_geom.py`), the units of the lengths, the signs of `along`, v_AND and v_OR. No bug found.
  The held-out placements are chosen as the docstring says. What that choice does not hold out is in findings 14
  and 24. The only difference between the reviewed script and the version that wrote the stored JSON is a guard
  against a zero length in `shape()`.
- No contradiction with Part 3 on the second gate of the chains. The layer of the 14B model agrees with Part 3
  ("between layers 26 and 28", README 2015). "About two thirds" is right arithmetic for the shares as printed
  (0.125 over 0.183).

## Not checked

- The later sections of the draft (write-ins, chat runs) and their scripts.
- The changes made to `src/lm_depth2_geom.py`, `src/report_tables.py`, `src/check_shares.py`,
  `src/lm_depth3_shares.py` and the result files after commit b203eacc. I read two of them only as far as they
  touch the corrections above: the new column "other word's, other placements" of `nl_contrast` prints
  `cos_other_word_other_placement`, and its caption says "(nothing shared)". The placements on another pair of input
  lines share states with the same line values, and that cosine is +0.19 by construction for a state that is the
  same function of the lines' values in every placement (finding 24, case N1, computed with the project's own
  `contrast()` in both versions of the script). The first version of this report advised printing that column. That
  advice was wrong.
- The other quantities that use "the other placements" (the table of value vectors of `nl_split`, the "repeating"
  columns of `nl_shape` and of `nl_split`) for the effect of finding 24.
- The tests of Part 1, and of Part 2 beyond README 1589.
- The saved states themselves: no model was run.
- Two-level tokens other than the newline of the middle line, the gate word, the token naming the gate, and for one
  measure the second operand. Phi-4 tokens other than the newline and, for findings 6 and 24 only, the gate word.
  Chain tokens other than the four recomputed (the others only as stored in the JSON).
- Layers other than those listed. The odd layers are saved; I used 25, 27, 29 (14B) and 13, 15, 17 (Phi-4) for the
  gap only.
- The columns "value share" and the table of value vectors of `nl_split`, the "repeating" columns of `nl_shape`,
  the column "between the mixed two" of `nl_contrast`, the second (summary) table of `nl_readable`, and Phi-4's
  `nl_split` and `nl_shape` rows, except as read against the JSON by the table functions.
- Whether the differences between the two models or between layers exceed what another draw of the solved examples
  would give: the saved states come from one draw.
