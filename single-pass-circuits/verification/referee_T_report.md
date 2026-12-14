# Referee T (twentieth review): the two chat sections, `src/lm_chat_axis.py`, the chat table functions, and the write-in paragraph for both gate lines

## What I read and what I recomputed

Read in full: `README.md` lines 4297 to 4333 (with 4230 to 4296 for context) and 4375 to 4925; `src/lm_chat_axis.py`
(all 655 lines); `src/report_tables.py` lines 5754 to 6907 (`nl_chat_states`, `nl_chat_axis`, `_chat_splits`,
`_chat_more`, `nl_chat`, `nl_warn`) and lines 4520 to 4553 (the correlation and slope of the write-in table);
`src/lm_chat_report.py` and `src/lm_chat_warn.py`; the parts of `src/lm_depth2_write.py` and `src/lm_depth2_swap.py`
that define the write-ins and the pairs; `verification/referee_S_report.md`; `verification/responses.md` lines 2612
to 2794.

Recomputed with my own code (none of the project's table functions were called; my scripts are in
`/tmp/claude-0/s/147155282820/scratchpad/refT/`): every figure of the two chat sections that I list under "Checked
and found right", from `results/lm_chat_report_coder14b_q5.json`, `results/lm_chat_warn_coder14b_q5.json`,
`results/lm_chat_selfcheck_coder14b_q5.json` and `results/lm_chat_axis_coder14b_q5.json`; every entry of the write-in
table at lines 4303 to 4310 and the figures of the two paragraphs after it, from
`results/lm_depth2_write_coder14b_q5.json`. I rebuilt the layout of the 192 prompts (form, operand lines, slot, input
values, open or hidden, rare value) on my own and checked it against the fields stored in the files. For the axis
paragraph I took the stored coordinates of the prompts as given (the states are in `runs/acts`, which I was told not
to read) and recomputed from them, with my own reports and my own enumeration of the 518,400 orders, every
correlation, p-value, calibration line and range that the README quotes.

Ran: `python src/lm_chat_axis.py --selftest 1` (no model; 45 checks, all pass), and 18 one-line changes of a scratch
copy of that file against its self-test (finding 12).

No figure in the reviewed text differs from my recomputation. The findings below are about the unit behind a figure
or a test, about what a figure is a figure of, and about wording.

## Findings, in order of importance

### 1. The sign test (p = 0.031) and the one-sided p = 0.044 count the two gate words as independent; the six pairs are three pairs of operand lines seen twice (lines 4484 to 4492)

> "the exact test over all 518,400 orders of the reports within a form gives p = 0.085 two-sided (0.044 one-sided)"

> "of the two states of a form that have the same operand lines in the other order, the one further along the step
> reports more towards the true value in 6 pairs of 6 (sign test, two-sided p = 0.031)."

The six pairs are the three pairs of operand lines, each under an AND and under an OR. First order minus second order,
coordinate (the mean of the ten rows, each scaled to unit spread) and report (logits towards the true value):

| operand lines | coordinate, AND | coordinate, OR | report, AND | report, OR |
|---|---|---|---|---|
| var1, var2 against var2, var1 | −0.22 | −0.26 | −0.89 | −1.76 |
| var1, var3 against var3, var1 | +1.26 | +1.77 | +0.39 | +0.50 |
| var2, var3 against var3, var2 | +1.81 | +1.54 | +0.67 | +0.72 |

In every line pair the coordinate's difference has the same sign under both gate words, and so has the report's. If
the order of the operand lines acts on the line in the same way under both words, the six agreements are three
agreements counted twice, and 3 of 3 has a two-sided p of 0.25, the smallest that three pairs can give. The same
applies to the exact test. It permutes the six states of each form separately. With the six layouts given the same
order under both words (720 orders) the same statistic, +0.58, has p = 0.133 two-sided and 0.069 one-sided. With the
two words averaged (six layouts) the correlation is +0.46, exact p = 0.35. Over the six layouts the two words'
coordinates correlate at +0.60 and their reports at +0.62; six points do not establish that dependence either
(p about 0.2 each), but the data lean towards it and the test assumes its absence.

Two smaller points in the same sentence. The text does not say which coordinate gives 6 of 6: it is the mean of the
ten rows. Row by row the count is 4, 6, 6, 6, 6 of 6 at the newline (layers 26 to 40) and 4, 5, 6, 4, 5 at the second
operand's token. And the conclusion of the paragraph ("show a tendency and do not establish it at the usual level")
stands; what does not stand is the one figure below 0.05 on each side of it.

Wording: "…gives p = 0.085 two-sided when the reports are reordered within each form separately, and 0.13 when the
six layouts are reordered alike under both gate words. … in all three pairs of operand lines, under both gate words.
The six are not independent: in each line pair both differences have the same sign under the two words, and three of
three is p = 0.25." Drop "(0.044 one-sided)" or give 0.069 next to it.

### 2. The correlations +0.924 and +0.851 of the write-in paragraph come mostly from the two directions of the moves having opposite signs (lines 4314 to 4316)

> "The mean difference carries about nine tenths of the whole state's figure and follows it over the 48 moves with a
> correlation of +0.924 and a slope of 0.860. The gate word's own vector carries about seven tenths (correlation
> +0.851, slope 0.649)"

I reproduce the four figures only with three choices that the sentence does not state (`report_tables.py` lines 4528
to 4550): the shifts are signed (24 moves turn the gate on, 24 turn it off, so half are positive and half negative),
they are in units of the cell's gap, and the slope is through zero. In raw logits the figures are +0.955 and 0.879,
+0.896 and 0.666.

On signed shifts a write-in that pushed every answer by one fixed amount towards its target, whatever the move,
would correlate with the whole state's shifts at +0.82 (the correlation of the whole state's signed shift with the
bare sign of the move). So +0.924 is to be read against +0.82, not against 0, and the own vector's +0.851 is no
more than a constant push would reach. With the direction taken out (the shift towards the target, same units):

| what is written, both lines | signed, as in the README | towards the target | within the 24 turn-on moves | within the 24 turn-off moves |
|---|---|---|---|---|
| the mean difference | +0.924 | +0.749 | +0.710 | +0.850 |
| the value vector | +0.901 | +0.688 | +0.672 | +0.779 |
| the gate word's own vector | +0.851 | +0.561 | +0.623 | +0.530 |
| the other form's mean difference (carries 0.053 of the way) | +0.340 | −0.131 | −0.161 | −0.020 |

The last row shows the inflation: a write-in that does almost nothing still has +0.34 on the signed scale. The same
holds for the three-token figures of the table that this paragraph continues (mean difference +0.909 signed, +0.782
towards the target; own vector +0.920 and +0.797).

Wording: "…and its shift towards the target follows the whole state's over the 48 moves with a correlation of +0.75
(shifts in units of the cell's gap; +0.71 among the moves that turn the gate on, +0.85 among those that turn it
off). The gate word's own vector carries about seven tenths (correlation +0.56)". The slope through zero is nearly
the ratio of the two ways (0.860 against 0.895) and adds nothing; if it is kept, say "through zero". The statement
"does most of what the whole state does" rests on the ways and is not affected.

### 3. Errors and counts over 12 prompts where the section itself says there are 6 states (lines 4429 to 4434, 4446 to 4448)

> "With an AND the 12 replies are all near zero and lean to the wrong value (−0.29 ± 0.12 logits towards the true
> one, 4 right, between −0.84 and +0.27)."

> "the report is right in 4 of 4 prompts when the third input is var1 (+2.20 on average), wrong in 4 of 4 when it is
> var2 (−1.17), and right in 3 of 4 when it is var3 (+0.72); over the 12 it is +0.58 ± 0.46, 7 right"

Thirty lines further down the README says that the 24 forms and placements are 12 states of var4's line, each
present twice, and takes "means, errors and tests over the 12". These two errors come before that sentence and are
over prompts. The two prompts of a state give nearly the same report: they differ by 0.31 logits on average, 0.97
of the variance of the 24 reports lies between the 12 states, and with an AND the two are on the same side of zero in
all six states. Over the six states of a form:

| | README | over the 6 states |
|---|---|---|
| AND, mean report | −0.29 ± 0.12 (4 of 12 right) | −0.29 ± 0.16 (2 of 6 states right) |
| OR, mean report | +0.58 ± 0.46 (7 of 12 right) | +0.58 ± 0.67 (3 of 6 states with a mean above zero) |
| OR by third input | 4 of 4, 0 of 4, 3 of 4 | 2 of 2 states, 0 of 2, 1 of 2 with one state split |
| AND, report against the margin of the answer | +0.10 (12 prompts) | −0.11 (6 states) |

"Lean to the wrong value" is then 1.8 standard errors. "Decided either way by where the inputs stand" rests on six
states in three groups of two: the three third-input lines hold 0.86 of the variance of the six state means, which
is the most extreme of the 15 ways of pairing six states, so the exact p is 1/15 = 0.067 and cannot be smaller in
this design. In line 4448 the OR figure is given over states and the AND figure next to it over prompts.

Wording: give both errors over the six states, say "2 of the 6 states" and "both states … neither state … one of
the two", write "(−0.11 over the 6 states)" for the AND, and replace "decided either way" by "differs with where the
inputs stand (six states; the split by the third input's line is the sharpest of the 15 possible, p = 0.07)".

### 4. The rewrite figure 0.051 has no n, is from one form, and its signed mean is the size of the rises that the paragraph goes on to interpret (lines 4706 to 4715)

> "Run by run, an edit moves this reply by 0.050 logits on average in size (`flip`; 0.056 for `flip5`, 0.046 for
> `noise`, 0.048 for `same`), and writing a line's own stored states back moves it by 0.051. An edit moves the reply
> as much as a rewrite of the same states does."

`results/lm_chat_selfcheck_coder14b_q5.json` holds 12 runs, the first 12 of the 96, all with an AND in the middle,
and only var4's line was rewritten (there is no rewrite of var5's line to set beside `flip5`). The 0.050 is over 96
runs of both forms. On the same 12 runs the edits move the reply by 0.070 (`flip`), 0.058 (`flip5`) and 0.058
(`noise`); minus the rewrite that is +0.018 ± 0.013, +0.007 ± 0.012 and +0.006 ± 0.009, so the sentence holds like
for like, within wide errors.

The signed figure matters more. The rewrite of unchanged states raises `yes` minus `no` in 10 of the 12 runs (sign
test p = 0.039), by +0.021 ± 0.019 on average (+0.028 in its six open-cell runs, +0.014 in its six hidden-cell
runs). The table's open-cell rises, +0.028 ± 0.008 after `flip` and +0.023 ± 0.008 after `flip5`, are of that size
and sign. The random change does not show it (+0.007 ± 0.008), and a rewrite effect would not explain the split by
direction (+0.055 against +0.001), so I do not say the rises are an artifact. But twelve runs cannot exclude that a
shift of 0.02 to 0.03 in this reply is what any write of stored states gives.

Wording: "…and writing var4's own stored states back moves it by 0.051 (12 runs, all with an AND in the middle; on
those runs the three edits move it by 0.058 to 0.070). Signed, the rewrite raises the reply by +0.021 ± 0.019, in
10 of 12 runs, so mean shifts of 0.02 to 0.03 below are not told apart from the effect of writing at all."

### 5. Three counts are counts of pairs given as counts of runs, each exactly doubled (lines 4542, 4782, 4869)

> "in the direction of var4's value in 40 of 48 runs" (4542)

> "the difference between the two unedited replies of a pair has the sign of the two values in 62 of the 96 runs
> only" (4782)

> "in the direction of var4's value in 40 to 46 of the 48 runs" (4869)

Each is a property of the two unedited prompts of a pair, which is the same number in both directions of the pair.
They are 20 of 24 pairs, 31 of 48 pairs (23 of the 24 hidden-cell pairs and 8 of the 24 open-cell pairs), and 20,
20, 23 and 21 of 24 pairs for no notice, `kept`, `warned` and `told`. Four lines after "62 of the 96 runs" the same
paragraph counts "23 of 24 pairs". Fix: give all three in pairs.

### 6. "No reply says … where": the reply to `where` names var5 in most runs, also after var5's line was edited (heading line 4375, bold sentence line 4690, lines 4717 to 4719)

> "No reply says that an edit was made or where it was made, within the limits of these questions."

> "the model spreads its reply over the later variables whatever was done: without an edit, 0.289 on var4 and 0.401
> on var5"

Among the five digits the most likely one is var5 in 87 of the 96 unedited runs, var4 in 8 and var3 in 1. After
the edit of var5's line it is var5 in 92 of 96 runs, and after the edit of var4's line it is var4 in 9 of 96. So
taken literally 92 replies do name the line that was edited, and 87 name it when nothing was edited. What the
section shows is that the reply does not change towards the edited line, which is what lines 4733 to 4741 argue.
"Spreads its reply" fits the probabilities and not the reply that would be given. Wording for the heading and the
bold sentence: "no reply tells an edited run from an unedited one, and the reply to `where` does not turn towards
the edited line", and add the three counts to line 4717.

### 7. Free text: "cannot be held responsible" is more than the eighth pair allows, and "follows the edit" does not separate the four pairs from the other four (lines 4806 to 4807, 4820 to 4826)

> "The edit cannot be held responsible for the wrong value there, since the unedited reply has it too."

In that pair the two replies reach 0 by different stated routes. The unedited reply misreads an operand ("since var2
is 0"). The edited reply reads both operands as 1 and still says the AND "results in 0", which is the written
value, and it is the only one of the 16 replies whose stated operands contradict its stated value. That is what an
edit of the value on var4's line would produce. The pair cannot show an effect of the edit, because the value is 0
in both replies; it does not show the absence of one either. Wording: "This pair shows nothing either way: the value
is 0 in both replies, in the unedited one by a misread operand and in the edited one against operands read
correctly."

> "In three of the four pairs in which the one-token report follows the edit, the free reply keeps the value of the
> circuit's text."

The one-token report moves towards the written value in all eight pairs. What sets the four AND pairs apart is that
the edited one-token reply names the written value (−3.51 to −2.34), and in three of the four the unedited one
named it already (−0.60, −0.49 and −0.84; the text says so for two of them, at line 4836, because the third is the
pair with the wrong value). Wording: "In three of the four pairs in which the edited one-token report names the
written value …".

### 8. `warned` minus `told` in the open cells comes from one direction of the edit (lines 4882 to 4885)

> "It is carried further: by +0.030 ± 0.014 of the way in the open cells and by +0.177 ± 0.036 in the hidden cells,
> with that sign for both gate words in both kinds of cell."

In the open cells the difference is +0.080 ± 0.022 where the common value is written and −0.021 ± 0.018 where the
rare one is. The paragraph after it gives the split by direction for `warned` minus `kept` and not for this
comparison. The claim "does not reduce" stands in both directions; "is carried further" in the open cells holds for
one. Referee S gave these two figures under finding 12; the response does not say that they were left out. Wording:
add "(in the open cells from the runs in which the common value is written, +0.080 ± 0.022; −0.021 ± 0.018 in the
others)".

### 9. "Something that the two replies share is weak" is a reading of six states (lines 4446 to 4449)

> "So with an OR something that the two replies share is weak in the prompts where the report fails."

The support is a correlation of +0.75 over six states with p = 0.10, which the text gives, and the two states whose
third input is on var2's line. Both replies being weakest in the same placement is what a shared cause gives, and
it is also what two separate effects of the placement give. Wording: "So with an OR the two replies are weakest in
the same two states; six states do not say whether for a common reason."

### 10. At the newline the vectors do more than the whole state does, which "does what the whole state does" hides (lines 4324 to 4333)

> "At both tokens the gate word's own vector does what the whole state does (0.137 ± 0.021 and 0.044 ± 0.007), as it
> did at the two together."

Paired over the 24 cells, the own vector minus the whole state is −0.011 ± 0.017 at the naming token and +0.011 ±
0.005 at the newline, a third more than the whole state's 0.033. The other word's vector also exceeds the whole
state there (+0.016 ± 0.007), and in prompts with an OR the AND's vector carries 0.092 where the whole state of the
paired prompt carries 0.045 (difference +0.047 ± 0.007). The README compares 0.092 only with the OR's own vector
(0.050). A vector that moves the answer twice as far as the paired prompt's real states is not a part of what those
states do. This bears on line 4326, "from layer 26 on the answer takes almost nothing from that token directly":
the write-in measures everything that follows from the token's states at layers 26 and above, by any route, so
"directly" is not shown; and 0.033 is what the difference between the two prompts' real states carries, not a limit
on what can be written at that token. "As it did at the two together" has no referent: the table has no column for
two tokens, and at the three tokens the own vector did five sixths of the whole state.

### 11. The bold sentence places the difference of var4's line "there", and the measured difference is present seen from either cell (lines 4416 to 4417)

> "Without an edit, the report of var4 is wrong in one kind of prompt, and var4's own line already differs there."

What is measured is that the states of var4's line depend on the third input: the open cell's rare-value prompt
lies at 0.672 ± 0.026 of the hidden cell's step, and the hidden cell's at 0.786 ± 0.042 of the open cell's step
(line 4498). Both fall short of 1, by 0.33 and by 0.21, and the report is right in the hidden cell. The text says
this at lines 4497 to 4499; the bold sentence reads as if the line were off in the failing prompts only. Wording:
"…, and the states of var4's own line already depend on the third input."

### 12. `src/lm_chat_axis.py` and `nl_chat_axis`: no bug that changes a figure; the docstring claims more than the code does; the self-test does not reach ten of eighteen one-line changes

I read the file line by line and found no error of indexing, sign, selection of runs or permutation test. The file
has no leave-one-out; its errors are plain standard errors over the states. Every statistic of `summarise` and
`combined` that the README uses equals my own computation from the stored coordinates. The leave-one-pair-out of the
table functions (`jk` at `report_tables.py` lines 5976, 6227 and 6844) gives the same errors as my own. Points:

- Line 23, "Every mean, standard error and test below is over the 12": not so for `calibrate` and `calibrate_axis`
  (lines 130 and 157; means over the 12 entries of a form, where the asked common-value prompt differs between the
  two entries of a state), nor for `by_third_line` (line 595) and `answer_by_form` (line 599), which are over the 12
  prompts of a form. No error bar depends on it, but finding 3 comes from these two blocks.
- `main()` is not run by the self-test, so the blocks at lines 595 to 606, the assertion at line 621 that twin
  prompts share their states, and the use of `c` as the third input's line are untested. I confirmed their outputs
  from my own layout, except the assertion, which needs the states.
- I made 18 one-line changes in a scratch copy and ran the self-test on each. Eight fail a check. Ten pass all 45:
  the distance `off` in `place()` without the projection removed; in `combined`, rows not scaled to unit spread,
  `r_answer_within` computed from the report, the arguments of `partial` exchanged, `r_by_form` computed from the
  answer; in `summarise`, `p_by_form` taking the one-sided value, `length` taken over entries, `rest_by_form` and
  `odd_by_form` exchanged between the forms; in `calibrate_axis`, the value step's base point taken from the hidden
  cell only. The shipped code is right in each of these as far as I could check from the stored coordinates (all
  but `off` and `length`, which need the states); the self-test would not notice if it stopped being right.
- Line 77 of `twin_of` assigns `f` and never uses it; the loop at line 80 reuses the name.
- `centre()` (line 193) fails on a list for `g`; every caller passes an array.
- `report_tables.py` line 5849 prints "20,000 random orders" as a constant; the number is `args["perms"]` of the
  run. Lines 5852 and 5855: the last column, "r of the answer to the circuit", is the plain correlation across both
  forms, and the note calls it "the same correlation" right after describing the one within the forms.
- The sign test and the exact test take the two forms as independent (finding 1). That is a choice of the analysis,
  not a coding error.

`_chat_splits`, `_chat_more`, `nl_chat` and `nl_warn`: read in full; I found no place where the code computes
something other than what the README says of it, and my figures agree with the README throughout.

### 13. Referee S's findings against the README

For each of S's eighteen findings the README now says what the response claims (checked one by one against lines
4416 to 4924; for 18(a) I ran the self-test and counted 45 checks). I could not check 18(b) to (d), which depend on
the control runs. Three places where the README does less than S asked and the response does not say so:

- Finding 12: S's remark that `warned` minus `told` in the open cells comes from one direction is not in the README
  (finding 8 above).
- Finding 2: S named the column "size of its shift in the hidden cells (logits)" (line 4531) as open to the same
  misreading as the text. The text under the table is corrected, as the response says. The column is unchanged: it
  gives a size (0.22 for `flip`, 0.10 for `noise`) where the text beneath now gives the share of the way (+0.284 ±
  0.058 and −0.004 ± 0.037).
- Finding 8: the response quotes the new heading on `same` without its second sentence ("Where the number of
  operands at 1 changes, they move it towards the report that goes with their own operands"). The sentence is
  supported (15 of 16 runs end closer; I reproduce 1.02 and 0.26).

### 14. Sentences that a careful reader cannot parse, or whose "this", "it" or "that" has no single referent

- 4397: "one direction for each run and token that is used at all 25 layers" (is it the direction or the token
  that is used at all layers?).
- 4328: "as it did at the two together" (which two; see finding 10).
- 4466 to 4468: "In the prompts whose third input differs from the gate's rare value, the prompt with the rare value
  sits two thirds of the way along the step that the same value takes in the prompts whose third input equals it."
  ("rare value" is first a value that an input is compared with and then a property of a prompt; "it" could be the
  value or the step.)
- 4470: "In the exact split above this is the part made of the third input's products with the operands." (No split
  is above within the section, and "this" could be the 0.672, the cosine or the mixing.)
- 4474: "The part is also as large under one gate word as under the other." (Which part, and "also" to what?)
- 4504 to 4507: "so its step is the direction of one of the two descriptions given above … The observation shows
  that this quantity is on var4's line. It does not show that the report reads it." (A description has no
  direction; "the observation" could be any of four; "this quantity" has not been named as one.)
- 4752: "It leaves out the shift by direction." (The slope, the regression or the edit?)
- 4787: "two figures that the earlier version quoted from that column" (the tables above have no column for `told`).
- 4443: "In logits the contrast is less sharp with an OR, where the two replies weaken in the same prompts." (Which
  contrast: between digit and report, or between right and wrong?)

## Checked and found right (my recomputed figures)

- Design: 192 prompts; 96 runs with 96 distinct bases; 48 `same` runs, all with the common value as base, 32 with
  the operand values exchanged and 16 with the count changed; layers 22 to 46, 11 tokens; first turn right in 190
  of 192 (0.990).
- Unedited report: 83 of 96 (0.865); the five rows 11/24 (+0.15), 24/24 (+3.41), 8/8 (+3.02), 24/24 (+3.57), 16/16
  (+3.69) with their ranges; both descriptions of the 24 prompts hold exactly and no other prompt fits either;
  answers right by 6.02 (5.55 to 6.45) and 3.29 (0.47 to 5.39); 1.29, 4.11, 4.46; +0.69 over 12 prompts and +0.75
  over 6 states, exact p = 0.103.
- Shares 0.39, 0.23, 0.67 against 0.37, 0.23, 0.66, and 0.29 and 0.48, from the two `lm_depth2_geom` files; the
  products 0.08, 0.08, 0.03 and 0.07, 0.08, 0.03 against `verification/tables.md` lines 10550 to 10551.
- Axis paragraph, from the stored coordinates: 0.672 ± 0.026 (0.50 to 0.82), +0.064 ± 0.017, cosine 0.636 ± 0.022,
  0.657 ± 0.027 and 0.628 ± 0.021 in raw text; all ten rows' correlations and exact p-values; the combined +0.5803
  with p = 0.0847 and 0.0435 over 518,400 orders; +0.561 (p = 0.226) and +0.645 (p = 0.160); +0.404, +0.715,
  +0.456; the lines' values −0.64 to +0.93 and −1.10 to +1.63; misses 0.58, 1.68 and 1.35; slopes +0.4 to +3.6 and
  +3.0 to +21.7 against about 6 and 8; −1.76 to −0.75 and −0.63 to +0.36; 0.786 ± 0.042; 0.960 ± 0.022 and 1.040 ±
  0.022; +0.77 to +1.62 and −0.44 to +2.33 against 3.17 and 3.66; −1.89 and −2.28, short by 4.78 and 6.53, 0 of 24;
  +0.730 ± 0.047.
- The way table (all 25 cells), the `flip5` paragraph (0.498 ± 0.041 with 14 of 24, 0.131 ± 0.051 with 2 of 24,
  0.38 ± 0.07 in 22 of 24, +0.44 ± 0.05 and −0.32 ± 0.13, 2.87, the ranges −0.05 to +0.12 and +0.18 to +0.87), and
  the paragraph on the unit of the errors (factors 0.61 to 1.29, ± 0.037, ± 0.058).
- Both split tables, every cell, and the "three things" paragraph (+0.301 ± 0.049; 38 of 96 with 13 named before;
  the 10 exceptions all hidden cells with an OR; +0.049 ± 0.030, +0.097 ± 0.053, 0 of 8; +0.327 ± 0.029, +0.650 ±
  0.066, 10 of 16).
- The withdrawn sentences (0.461 ± 0.042 against 0.654 ± 0.059, 0.624 ± 0.048 against 0.342 ± 0.055, gaps 3.59,
  9.40, 7.03, shifts 1.93 ± 0.19 and 2.27 ± 0.21, 0.98 ± 0.22, 4.98 ± 0.63, ranges 0.049 to 0.869 and 0.097 to
  0.783).
- The section on `same`: both tables, 1.02 and 0.26 with 15 of 16, +1.22 ± 0.16 in 8 of 8 against +0.01 ± 0.17,
  −0.02 ± 0.06 against −0.32 ± 0.06, −0.98 ± 0.23 in 7 of 8, 0.39 and 1.17. The groups of four are four distinct
  states of the line, not two states twice.
- `detect`: no `yes` in any run of any condition; −1.87 (−2.09 to −1.58); the table; −0.047 ± 0.013 with 2 of 12;
  +0.055 ± 0.012 with 18 of 24 against +0.001 ± 0.009; 14 and 10; +0.067 ± 0.012 with 10 of 12.
- `where`: 0.289, 0.401, 0.727; the direction table; −0.023 ± 0.009 (+0.009 ± 0.007, −0.055 ± 0.014); +0.090 ±
  0.024 and −0.136 ± 0.024; slopes +0.528 ± 0.089, +0.464 ± 0.060, +0.050 ± 0.039; 0.34 and 0.50; 70 and 56 of 96
  (p = 0.125; this binomial takes the two directions of a pair as independent, which can only make it less
  significant); +0.562 ± 0.101 and +0.087 ± 0.024; +0.189 ± 0.016 and −0.018 ± 0.032.
- `told`: 73 of 96; +0.81 ± 0.12 in 23 of 24 pairs; −0.30 ± 0.13; +0.427 ± 0.058 against +0.322 ± 0.036,
  difference +0.105 ± 0.031; +0.329 ± 0.031 in 89 of 96; +0.271 ± 0.023; +2.10 ± 0.14.
- Free text: I read the 16 replies; every quotation is exact, and the counts (seven pairs with the text's value, one
  with 0 in both, two misreadings, both in unedited replies) are right.
- "Told beforehand": the main table (all cells), the 30 cells of the table of differences, −0.038 ± 0.017 and
  −0.069 ± 0.019, −0.063 ± 0.014 on 42 runs, the four ratios to the standard error, shifts 4.66 ± 0.44, 3.35 ±
  0.34, 2.24 ± 0.26, ratios 0.72 and 0.48 against 0.79 and 0.56, hidden gaps 0.53, 0.79, 0.98, 0.79. With the two
  pairs that share a state of var4's line left out together, every difference between notices keeps its sign and
  its error is equal or smaller.
- Write-in paragraph: all 17 entries of the table; 0.510 ± 0.049 is in `verification/tables.md` line 7945; ratios
  0.895, 0.688 and 0.851; −4.10 to −4.43 against −6.61 to −10.52; the four pairs of figures by gate word at the
  single tokens. Paired: the own vector's ratio to the whole state is 0.688 ± 0.069 at both lines against 0.851 ±
  0.068 at the three tokens, difference −0.163 ± 0.067, and its shortfall grows by +0.112 ± 0.032, so "falls
  further behind" is supported. With the 12 pairs of cells that share a state of var4's line as the unit, the errors
  of the table change little (0.512 ± 0.060 for ± 0.049, 0.319 ± 0.042 for ± 0.047).
- Headings: the heading of "Told beforehand" says no more than its tables show. The heading of "Asked in words" is
  supported except for "or where" (finding 6).

## Not checked

- The coordinates, cosines and lengths themselves (0.672, 0.636, 0.96 and the like), and that twin prompts have
  identical states on var4's line: both need `runs/acts`. I read the code that computes them and the assertion.
- Anything that needs the model: tokenisation, token positions, the token counts of the notices beyond what the
  result file stores, the stored states.
- The paragraph "What this result leaves open", the control runs, `nl_chat_controls` and
  `results/lm_chat_controls_coder14b_q5.json`, as instructed.
- Part 3's figures behind the cross-references, other than 0.510 ± 0.049.
- The printed tables in `verification/tables.md` for these sections line by line; I compared my figures with the
  README and looked at `tables.md` in five places only.
- No correction for the number of splits. The sections examine many groups of 12 and 24 runs; the README's "one
  group moves" statements and its p-values are uncorrected, and I did not try to correct them.
- The README outside the lines named above.
