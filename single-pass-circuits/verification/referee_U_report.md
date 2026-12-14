# Report of referee U: the summary claims of Part 4

14 December 2026. Scope: `intro_list.md` items 1 to 9; `short_answer.md` up to "by 0.01 logits or by 9.65";
`steps.md` steps 18 to 21; `limits.md` paragraphs 1 and 2 (all four in
`/tmp/claude-0/s/147155282820/scratchpad/final/src/`); and the `###` headings and bold lead sentences of
`README.md` between lines 3300 and 4374. Placeholders of the form `@@...@@` were ignored.

## 1. What I read and what I recomputed

Read: the four drafts in full; `README.md` lines 3274 to 4374 in full, and 2203 to 2232 and 4416 to 4525;
in `verification/tables.md` the tables `nl_write`, `nl_write_sizes`, `nl_draws`, `nl_chat_axis`, the
Phi-4 vectors and Part 3's swaps; `src/lm_depth2_write.py` in full; the parts of `src/lm_depth2_geom.py`
that compute the shares, the value account and the words' vectors; `verification/check_general_position.txt`;
the history of the write-in result file (read-only git commands).

Recomputed with my own code (scripts `w1.py` to `w13.py` and `s1.py` to `s3.py` in
`/tmp/claude-0/s/147155282820/scratchpad/refU/`; no model was loaded):

- From `results/lm_depth2_write_coder14b_q5.json` (the file dated 12:36 UTC, unchanged at 13:21) and
  `results/lm_depth2_write_phi4_q5.json`: every pooled "way" in items 6 to 9, with a jackknife over cells
  and again over the 6 pairs of input lines; the 24 type means; the split by where the gate is named; the
  single tokens; the runs at 22 tokens; the dose runs; the hidden cells; Phi-4.
- From the saved 16-bit states (memory-mapped) and, separately, from `results/lm_depth2_geom_*.json`: the
  shares of items 2 and 3, the best multiple and its baselines, the vectors' lengths, own parts and
  cosines of item 5, the coordinate of item 3 with two counterfactuals, and the cosine between the own
  vector made in the open cells and the one made in the hidden cells.

Every number quoted in the drafts that I recomputed came out as quoted. The findings below are about what
the sentences say the numbers show. (My first reader of the state file skipped its header and gave
figures about 1% off; everything here is from the corrected reader.)

The figures that rest on rows or table functions written after the last review, table value and mine
(way ± standard error over cells unless said otherwise):

| figure | value in `tables.md` or the README | my recomputation |
|---|---|---|
| 22 tokens of both gate lines: whole states, mean difference, value vector, own vector, other form's difference | 0.512 ± 0.049, 0.458 ± 0.049, 0.430 ± 0.061, 0.352 ± 0.053, 0.053 ± 0.017 | the same five |
| naming token alone: whole state, own vector, other word's vector | 0.148 ± 0.025, 0.137 ± 0.021, 0.090 ± 0.018 | the same |
| newline alone: whole state, own vector, other word's vector | 0.033 ± 0.007, 0.044 ± 0.007, 0.049 ± 0.010 | the same |
| second operand's token alone, whole state, 144 moves | 0.143 ± 0.013 | 0.143 ± 0.013 |
| newline and naming token, own vector minus whole states | −0.005 ± 0.016, ± 0.026 with pairs of input lines | −0.005 ± 0.016, ± 0.026 |
| `nl_runs`, mean difference against whole state in single runs: mean shift, mean difference, largest, correlation and slope within types, signs that differ | 2.06, 0.73, 6.26, +0.64, 0.56, 21 of 288 | 2.062, 0.732, 6.26, +0.640, 0.557, 21 of 288 |
| `nl_runs`, own vector against whole states at the two later tokens: mean shift, mean difference, correlation within types | 1.74, 0.75, +0.54 | 1.74, 0.75, +0.54 |
| `nl_runs`, turn-off moves by where the gate is named | 0.150 ± 0.017, 0.361 ± 0.034 | the same; difference 0.211 ± 0.028 |
| own vector at 0.66 of its length; with the vector from the other value of c | 0.136 ± 0.020; 0.268 ± 0.037 | the same |
| hidden cells, whole states, in units of the open gap | +0.022 ± 0.004 | +0.022 ± 0.004 |
| Phi-4: whole states, mean difference, value vector, own vector | 0.342 ± 0.052, 0.278 ± 0.047, 0.254 ± 0.041, 0.152 ± 0.032 | the same |

Table used in several findings (my recomputation; 14B model, shift of the answer in logits, mean ± standard
error over the 12 open cells of a form; moves that change the gate):

| base > target | target − base | whole states, three tokens | whole state, second operand's token alone | whole states, newline and naming token | own vector, newline and naming token | own vector, three tokens |
|---|---|---|---|---|---|---|
| AND (0,0) > (1,1) | +13.15 | +0.44 ± 0.07 | +0.10 ± 0.05 | +0.34 ± 0.06 | +0.25 ± 0.03 | +0.31 ± 0.05 |
| AND (0,1) > (1,1) | +9.13 | +4.88 ± 0.69 | −1.00 ± 0.29 | +4.76 ± 0.54 | +4.48 ± 0.51 | +4.94 ± 0.54 |
| AND (1,0) > (1,1) | +10.47 | +8.35 ± 0.79 | +6.57 ± 0.78 | +4.30 ± 0.76 | +3.15 ± 0.42 | +6.67 ± 0.61 |
| AND (1,1) > (0,0) | −13.15 | −2.35 ± 0.60 | −0.35 ± 0.03 | −0.79 ± 0.23 | −1.41 ± 0.37 | −2.38 ± 0.54 |
| AND (1,1) > (0,1) | −9.13 | −1.27 ± 0.31 | −0.12 ± 0.04 | −1.14 ± 0.33 | −1.41 ± 0.37 | −2.38 ± 0.54 |
| AND (1,1) > (1,0) | −10.47 | −5.40 ± 0.93 | −3.92 ± 0.79 | −1.73 ± 0.52 | −1.41 ± 0.37 | −2.38 ± 0.54 |
| OR (0,0) > (0,1) | +7.49 | +2.86 ± 0.37 | +1.87 ± 0.33 | +1.53 ± 0.27 | +1.43 ± 0.26 | +1.92 ± 0.32 |
| OR (0,0) > (1,0) | +7.60 | +2.47 ± 0.39 | +1.04 ± 0.21 | +1.53 ± 0.24 | +1.43 ± 0.26 | +1.92 ± 0.32 |
| OR (0,0) > (1,1) | +8.56 | +2.18 ± 0.39 | +0.82 ± 0.21 | +1.68 ± 0.28 | +1.43 ± 0.26 | +1.92 ± 0.32 |
| OR (0,1) > (0,0) | −7.49 | −2.75 ± 0.44 | −1.71 ± 0.39 | −1.09 ± 0.17 | −1.46 ± 0.19 | −2.53 ± 0.30 |
| OR (1,0) > (0,0) | −7.60 | −2.28 ± 0.53 | −0.59 ± 0.20 | −1.45 ± 0.41 | −1.48 ± 0.26 | −1.63 ± 0.31 |
| OR (1,1) > (0,0) | −8.56 | −0.52 ± 0.11 | −0.01 ± 0.04 | −0.50 ± 0.11 | −0.90 ± 0.11 | −0.92 ± 0.12 |

## 2. Findings, in order of importance

### 1. The short answer's lead says the vector is a small part of what the answer takes from the line; the write-ins say it is most of it

`short_answer.md`, second sentence: "Without that assumption the 14B model's gate value is still found
along a vector, and it is a small part of what the gate's line holds and of what the answer takes from it."

Evidence (`nl_write`, `nl_pairs`; all recomputed, same values). On the moves that change the gate:

| where written | whole states | gate word's own vector | value vector (class means) |
|---|---|---|---|
| three tokens, 144 moves | 0.317 ± 0.021 | 0.265 ± 0.020 | 0.275 ± 0.022 |
| newline and naming token, 144 moves | 0.185 ± 0.017 | 0.179 ± 0.015 | not run |
| three tokens, 48 pair moves | 0.319 ± 0.047 | 0.272 ± 0.038 | 0.279 ± 0.040 |
| all 22 tokens of both gate lines, 48 pair moves | 0.512 ± 0.049 | 0.352 ± 0.053 | 0.430 ± 0.061 |

One vector for each gate word carries between seven tenths and all of what the whole states carry
(ratio at 22 tokens 0.69 ± 0.07 for the own vector, 0.84 for the value vector). "A small part of what the
gate's line holds" is supported by the saved states. "A small part of what the answer takes from it" is
contradicted by items 7 and 8 of the same summary and by the README lead at line 4297. The sentence reads
like Part 3's result (a coordinate with 0.14 of the way against 0.51), which item 8 itself explains as the
vector at two thirds of its length.

Wording the runs support: "...the gate value is still found along a vector, clearly with an AND and weakly
with an OR. It is a small part of what the end of the gate's line holds. Written into the gate lines, one
vector for each gate word carries seven tenths to five sixths of what the lines' whole states carry to the
answer on the moves that change the gate (0.352 or 0.430 of the way against 0.512), and least where an
AND is turned off; the answer also takes the operands from the second operand's token."

### 2. "0.01 logits or by 9.65" are the same four prompts with the factor −1 and the factor 2

`intro_list.md` item 8: "one vector, with nothing fitted, moves the answer by 0.01 logits or by 9.65
according to the prompt it is added to and the factor on it." `short_answer.md`: "With an AND it responds
as a step that also needs the input lines, so one and the same vector moves the answer by 0.01 logits or
by 9.65." `steps.md` step 21: "...and by 0.01 logits or by 9.65 with an AND, so the effect of a write-in
belongs to the vector and the prompt together."

Evidence (dose runs on the pairs, my recomputation, means over four cells). Both numbers are the type
AND (1,1) > (0,0), the same four base prompts (numbers 14, 38, 59, 83 of the result file), in which the AND
is on:

| AND's own vector, three tokens | prompt with (1,1), AND on | prompt with (0,0) | prompt with (0,1) | prompt with (1,0) |
|---|---|---|---|---|
| turn-off vector × −1 (the turn-on vector) | −0.01 ± 0.08 | | | |
| turn-off vector × 0.66 | −0.66 | | | |
| turn-off vector × 1 | −2.38 | | | |
| turn-off vector × 2 | −9.65 ± 1.37 | | | |
| turn-on vector × 1, pairs (4 cells) | | +0.24 | +5.27 | +7.99 |
| turn-on vector × 1, 144-move run (12 cells) | | +0.31 | +4.94 | +6.67 |

So 0.01 against 9.65 shows only the factor (reversed against doubled), in one set of prompts. It does not
show that the effect depends on the prompt, and it does not show "needs the input lines"; the short answer
does not mention the factor at all. The figures that show the dependence on the prompt are in the last
two rows: the identical vector, written once in the same cells, moves the answer by 0.31 logits where no
operand is at 1, by 4.94 where the second is and by 6.67 where the first is. The largest type mean of
the own vector is in fact +10.11 (twice the vector, base (1,0)).

Wording the runs support: "With an AND the same vector, written once, moves the answer by 0.3 logits
where no operand is at 1 and by 4.9 to 6.7 where one is (means over 12 cells), and in prompts whose AND is
on, the reversed vector moves it by 0.01, the vector by 2.38 and twice the vector by 9.65 (means over
four cells)."

### 3. "A fifth to a quarter" and "a tenth at the most" are one of four counts, the one with a vector taken from the same states and a fitted multiple; the count without a direction gives other numbers

`intro_list.md` item 2: "**...An AND's value is a fifth to a quarter of it, and an OR's a tenth at the
most.**" and "Counted by how far a form's states follow its gate's value times the gate word's vector, an
AND's value accounts for a fifth to a quarter of the AND form's variation and an OR's for about a tenth of
the OR form's at the most. That is Part 3's result, reached without choosing a direction."
`short_answer.md`: "Part 4 describes the saved states by exact shares of their variation, which need no
direction and no fit ... An AND's value is a fifth to a quarter of it and an OR's a tenth at the most".
`limits.md` paragraph 1: "The size of an OR's code is known only as a tenth of the OR form's variation at
the most."

Evidence. The README's own table (after line 3452) has four counts and says they "do not agree"
(layers 28, 30, 34; I recomputed rows 1 and 4 from the states and got the same):

| count | AND | OR |
|---|---|---|
| exact shares, column × 9/8 (no vector, no fit) | 0.150, 0.165, 0.137 | 0.117, 0.154, 0.150 |
| variation of value × vector over the form's variation | 0.337, 0.351, 0.319 | 0.315, 0.314, 0.297 |
| fall of the variation when value × vector is taken out | +0.250, +0.244, +0.206 | +0.012, +0.047, +0.052 |
| share accounted for by the best multiple of value × vector | 0.256, 0.253, 0.217 | 0.086, 0.105, 0.104 |

The summary quotes the last row. In `src/lm_depth2_geom.py` (`value_account`) the vector of that row is
the form's own vector of the same placement, averaged over the third input, with nothing held out, and
the multiple is fitted (0.82 to 0.87 with an AND, 0.53 to 0.59 with an OR). Where no value exists the same
fit gives 0.040 and 0.083 (newline, layers 24 and 26), 0.06 to 0.07 (gate word's token, AND) and 0.02 to
0.06 (gate word's token, OR); the README says "a part of the fifth to a quarter is there without a value"
and that the OR's fit "is not far above" its baseline. The drafts drop both baselines.

Three things do not follow as worded. (a) "Reached without choosing a direction" and, in the short
answer, the placing of these figures under "exact shares ... no direction and no fit": the figures are a
fit along a vector estimated from the states it is scored on. (b) "A tenth at the most" is not an upper
limit: the count that needs no vector gives an OR 0.12 to 0.15, as much as it gives an AND (0.14 to 0.17),
and the exact control itself is the same size for the two words (+0.12 to +0.15 for the AND's grouping,
+0.10 to +0.14 for the OR's). What is weak for an OR is that the value lies along the one vector, not that
a code of the value is there.
(c) In the short answer "of it" follows "a code of the operand pair" and can be read as a share of the
pair's two thirds; the figures are shares of the form's whole variation.

Wording the runs support: "How much of the line end's variation is the gate's value depends on the count.
The exact shares give about a seventh for either gate word (0.12 to 0.17). Along the gate word's own vector, taken
from the same states with the best multiple, an AND's value accounts for a fifth to a quarter (0.04 to
0.08 where no value exists) and an OR's for a tenth (0.02 to 0.06 where none exists). Part 3's coordinate
had 0.22 and 0.07." In `limits.md`: "The size of an OR's code is between about nothing and 0.15 of the OR
form's variation, according to the count."

### 4. "One vector for each gate word" at 22 tokens and in Phi-4 is true of one of two such vectors

`intro_list.md` item 7: "With every token of both gate lines written, the mean difference carries 0.458 ±
0.049 of the way and the one vector 0.352 ± 0.053, where the whole states carry 0.512 ± 0.049." Item 9:
"**In Phi-4 the three tokens carry as much, and one vector for each gate word carries less of it.** ...
the gate word's own vector 0.152 ± 0.032. The shortfall is in the form with an AND in the middle, where
the vector carries 0.068 ± 0.025 and the whole state 0.257 ± 0.084." README leads at 4297 ("the one vector
falls further behind") and 4355.

Evidence. The value vector (`val` in `src/lm_depth2_write.py`, lines 108 to 118: mean of the states with
the gate at 1 minus mean of the states with it at 0, other placements, signed by the gate's change) is
also one vector for each gate word with nothing fitted. It was run, the README text gives it, and the
summary leaves it out:

| | whole states | own vector (difference in differences) | value vector (class means) | own − value, paired (mine) |
|---|---|---|---|---|
| 14B, three tokens, pairs | 0.319 ± 0.047 | 0.272 ± 0.038 | 0.279 ± 0.040 | −0.007 |
| 14B, 22 tokens, pairs | 0.512 ± 0.049 | 0.352 ± 0.053 | 0.430 ± 0.061 | −0.078 ± 0.018 (± 0.034 with the 6 unordered pairs of input lines as units) |
| 14B, 22 tokens, AND form | 0.641 | 0.440 | 0.567 | −0.126 ± 0.024 |
| 14B, 22 tokens, OR form | 0.324 | 0.224 | 0.230 | −0.007 ± 0.026 |
| Phi-4, three tokens, pairs | 0.342 ± 0.052 | 0.152 ± 0.032 | 0.254 ± 0.041 | −0.103 ± 0.019 (± 0.015) |
| Phi-4, AND form | 0.257 ± 0.084 | 0.068 ± 0.025 | 0.175 ± 0.057 | −0.106 ± 0.026 |
| Phi-4, OR form | 0.446 ± 0.027 | 0.252 ± 0.052 | 0.351 ± 0.046 | −0.099 ± 0.016 |

"Falls further behind" holds for the own vector (0.85 of the whole states at three tokens, 0.69 at 22) and
not for the value vector (0.87 and 0.84). In Phi-4 the value vector carries three quarters of the whole
states' figure (ratio 0.74 ± 0.09), not under half. The value vector is not the value alone (for an AND it
contains the operands' terms in the proportion the value has), so neither vector is the clean test; but a
reader of items 7 and 9 would conclude that a single vector fails at 22 tokens and in Phi-4, and for the
class-mean vector it mostly does not.

Wording the runs support, item 7: "...the mean difference carries 0.458 ± 0.049 of the way, the value
vector 0.430 ± 0.061 and the gate word's own vector 0.352 ± 0.053, where the whole states carry 0.512 ±
0.049." Item 9: "**In Phi-4 the three tokens carry as much, and the gate word's own vector carries under
half of it, where the class-mean value vector carries three quarters.**"

### 5. Item 3's figure 0.672 is from the chat-format states, and the position it describes is produced by products that do not depend on the gate word

`intro_list.md` item 3: "The products show on var4's own line: in the prompts whose third input differs
from the gate's rare value, the prompt with the rare value sits two thirds of the way (0.672 ± 0.026) along
the step that the same value takes in the prompts whose third input equals it."

Evidence. Table `nl_chat_axis`: 0.672 ± 0.026 is the row for the conversation states; the raw-text states,
which items 2 to 5 describe, give 0.657 ± 0.027 (`results/lm_chat_axis_coder14b_q5.json` as it stood at
13:32 UTC: 0.6716 ± 0.0257 under `chat`, 0.6569 ± 0.0268 under `raw`). My recomputation from the raw-text states (newline, layer
30, 24 forms and placements): 0.657 ± 0.027, range 0.50 to 0.82. Two counterfactuals on the same states:
with all product terms of the third input removed the prompt would sit at 0.951; with each form's product
terms replaced by the mean of the two forms' (the part that is the same under both gate words) it sits at
0.697 ± 0.029. At layer 30 the products are 0.18 of each form's variation (c×a 0.077 and 0.074, c×b 0.081
and 0.082, c×a×b 0.027 and 0.026) and the two forms' product terms have cosines of +0.63, +0.62 and +0.37; in what
the gate word changes they are 0.16 of a quarter. So the sentence is true of the products as a whole, and
in an item headed by what the gate word changes it is read as evidence for that; about six sevenths of
the displacement is there without the gate word's part.

Wording the runs support: move the sentence out of item 3, or write "The third input's products with the
operands are 0.18 of each form's variation, mostly the same under both gate words, and they show on var4's
own line: ... two thirds of the way (0.657 ± 0.027; 0.672 ± 0.026 in the chat format) ...".

### 6. Item 7's lead is a statement about averages, and the second operand's token alone carries nearly as much of the gate's change as the two later tokens together (0.143 against 0.185)

`intro_list.md` item 7: "**The two tokens after the operands carry the gate's change along one vector for
each gate word, and the second operand's token carries the operands.**" `short_answer.md`: "At the two
tokens after the operands one vector for each gate word does the same". README lead at 4130: "At the
newline and the naming token the one vector gives the whole states' average effect on each type of move."
README lead at 3946: "The part that depends on the operands sits at the second operand's token."

Evidence (table of section 1, and `nl_write`).

- The equality is of pooled means: 0.179 against 0.185, difference −0.005 ± 0.016 (± 0.026 with pairs of
  input lines as units). By type the vector gives 0.73 to 1.81 times the whole states' shift. Two types
  are beyond two standard errors: OR (1,1) > (0,0), −0.90 against −0.50, paired difference −0.40 ± 0.13
  (11 of 12 cells; ± 0.16 with pairs of operand lines as units); AND (1,1) > (0,0), −1.41 against −0.79,
  −0.62 ± 0.27. The item's next sentence has "to within 1.15 logits"; the lead, the short answer and the
  README lead at 4130 do not.
- The second operand's token alone, whole state, carries 0.143 ± 0.013 of the way on the moves that change
  the gate (AND 0.154, OR 0.128). That is in `tables.md` line 12214 and in neither the README text nor the
  summary. The two later tokens together carry 0.185 ± 0.017. Where the second operand is the one that
  changes, the second operand's token does more than the two later tokens (+6.57 against +4.30, −3.92
  against −1.73, +1.87 against +1.53, −1.71 against −1.09).
- Of the two later tokens, the naming token alone carries 0.148 ± 0.025 and the newline alone 0.033 ±
  0.007 (pairs). So "the two tokens carry the gate's change" is mostly the naming token, and the newline,
  the token whose states items 2 to 5 describe, gives the answer almost nothing directly from layer 26.
  The README says this at lines 4323 to 4326; no summary item does.
- On the moves that turn the gate off with the gate named first, the two later tokens' whole states carry
  0.049 of the way (0.185 where it is named second), so in half of the cells there is little to reproduce.
- README lead at 3946 is true of means: at the newline and the naming token the mean shift on a type of
  move that leaves the gate alone is at most 0.29 logits; single cells with an AND move by 0.60 logits on
  average and by up to 3.32.

Wording the runs support: "**At the two tokens after the operands, one vector for each gate word gives the
whole states' effect on average (0.179 of the way against 0.185; by type of move between three quarters
and nearly twice). The second operand's token carries the operands, and alone it carries 0.143 of the way
on the moves that change the gate.**"

### 7. "And not at the second operand's token" was not run

`steps.md` step 21: "The same construction with one vector for each gate word gave the whole states'
average effect at the newline and the naming token and not at the second operand's token, which a run of
the three tokens together could not show." README heading at 4071: "One vector for each gate word gives
the average effect of the newline and the naming token, and not what the second operand's token does".

Evidence. The result file has `own@m_b`, `own@m_nl+use`, `dd@m_nl+use`, `xdd@m_nl+use` and the three-token
runs. No vector was written at the second operand's token alone. The claim is the difference between two
runs (vector at three tokens against whole states: up to 3.01 logits; at two tokens: up to 1.15), and the
tokens' effects do not add by type (whole states: +6.57 and +4.30 alone, +8.35 together). The vector at
that token is not without effect either: it adds 3.5 logits on AND (1,0) > (1,1) (+6.67 at three tokens
against +3.15 at two).

Wording the runs support: "...gave the whole states' average effect at the newline and the naming token
(to within 1.15 logits by type) and differed from it by up to 3.01 logits when the second operand's token
was written as well; the vector was not written at that token alone."

### 8. "The vector is the same there" is shown as an equal average effect, with cosines of 0.6 to 0.85

README lead at 4335: "**Where the last gate hides the middle gate, the same write-ins do not reach the
answer, and the vector is the same there.**" (and lines 4344 and 4351: "The vector does not depend on the
kind of cell", "So the gate word's vector is the same whether or not the last gate lets the gate's value
through"). `intro_list.md` item 8 has the weaker and
supported "the vector made from those cells works as well in the open ones (+0.268 ± 0.037 of the way
against +0.272 ± 0.038)".

Evidence. README's own table after line 3640, last column, one placement's vector at the two values of the
third input: +0.74 to +0.79 (AND) and +0.62 to +0.65 (OR), the second called "little above the +0.45 to
+0.54 it has where no value was detected". My computation for the vectors as written (means over 8
placements), at the three tokens and layers 28 to 34: AND +0.77 to +0.85, OR +0.59 to +0.75, length ratios
0.86 to 1.26. Those are about the size of the cosines between placements inside one kind of cell (+0.79
to +0.82, +0.63 to +0.65). An equal pooled effect of two vectors with a cosine of 0.6 to 0.85 does not
show one vector.

On "do not reach the answer": +0.022 ± 0.004 is in units of the open cell's gap (item 8 says "of a gap"
without saying which). The two unedited prompts of a hidden pair differ by 0.55 logits towards the gate's
value on average, and the whole states move the answer 0.21 logits, which is 0.385 ± 0.090 of that (my
computation), about the fraction found in the open cells (0.32). In logits the write-ins hardly move the
answer there; as a share of what the two prompts differ by, they move it as far as elsewhere.

Wording the runs support: README lead "...and a vector made there works as well in the open cells";
item 8 "...by +0.022 ± 0.004 of the open cell's gap".

### 9. "From layer 28 and not before" leaves out layer 27, the upper end and the second draw

`intro_list.md` item 2: "From layer 28 a grouping has 0.10 to 0.15 more where it is the gate's value, and
nothing more before (+0.008 and −0.005 at layer 24)." `steps.md` step 19: "a grouping had 0.10 to 0.15
more where it was the gate's value, from layer 28 and not before".

Evidence (table `nl_draws`, draw of the text / second draw; I recomputed the draw of the text at layers
28, 30 and 34 from the states and re-read the other layers in the result file):

| layer | by the AND | by the OR |
|---|---|---|
| 24 | +0.008 / +0.015 | −0.005 / +0.016 |
| 26 | +0.014 / +0.007 | +0.012 / +0.035 |
| 27 | +0.043 / +0.045 | +0.048 / +0.037 |
| 28 to 34 | +0.121 to +0.147 / +0.092 to +0.120 | +0.104 to +0.138 / +0.069 to +0.108 |
| 36 | +0.082 / +0.101 | +0.106 / +0.096 |
| 37 to 46 | +0.039 to +0.067 / +0.068 to +0.100 | +0.087 to +0.114 / +0.094 to +0.116 |

Layer 27 has a third of the later excess on both draws. "0.10 to 0.15" is the draw of the text at layers
28 to 35; the second draw gives 0.07 to 0.12 (README line 3419 says so); and from layer 36 the AND's
column falls below 0.10 on the draw of the text, which `limits.md` covers with "nothing is said about
those layers" while "from layer 28" says something about them.

Wording the runs support: "At layers 28 to 34 a grouping has 0.10 to 0.15 more where it is the gate's
value (0.07 to 0.12 on the second draw), 0.04 to 0.05 at layer 27 and at most 0.04 at layers 24 to 26."

### 10. With an OR the response to size is less than proportional below the full step and more above it, and the two forms differ little in that

`intro_list.md` item 8: "**With an OR the answer follows the size of what is written roughly in
proportion. With an AND it is a step, and a vector has no effect of its own.** With an OR in the middle a
fraction of the step between two prompts' states gives about that fraction of the effect, and the reversed
vector moves the answer the other way. With an AND a prompt whose gate is on does not respond to half of
the step that turns it off". README lead at 4208 has the same first sentence. `steps.md` step 21: "moved
the answer in proportion with an OR in the middle".

Evidence (dose runs on the pairs, my recomputation; each entry a mean over four cells; share of the full
step's effect):

| fraction of the step written | 0.25 | 0.5 | 0.75 | 1.5 |
|---|---|---|---|---|
| OR, six types | 0.13 to 0.23 | 0.21 to 0.43 | 0.54 to 0.74 | 1.39 to 2.51 |
| AND, the three moves that turn it off | 0.02 to 0.09 | 0.12 to 0.22 | 0.35 to 0.53 | 1.51 to 1.76 |
| AND, on from (1,0) | 0.30 | 0.66 | 0.88 | 1.15 |
| AND, on from (0,1) | 0.08 | 0.28 | 0.61 | 1.42 |
| pooled way over the pooled way at the full step, OR form | 0.18 | 0.38 | 0.68 | 1.61 |
| pooled way over the pooled way at the full step, AND form | 0.14 | 0.35 | 0.65 | 1.43 |

With an OR half of the step gives a fifth to two fifths of the effect and one and a half times the step
gives 1.4 to 2.5 times. The OR's own vector at 0.66 gives 0.38 to 0.67 of what it gives at 1, at 2 gives
1.9 to 3.3 times, and reversed moves the answer the other way by a fifth to a half as far. OR (1,1) > (0,0)
is as far from proportion as the AND's turn-off moves. Pooled, the two forms' curves nearly coincide, for
the own vector as well (at 0.66, 0.56 of the full vector's way with an OR and 0.47 with an AND; at 2, 2.4
and 2.2 times; reversed, −0.38 and −0.17). The
contrast between the forms that the runs do show is the one in finding 2 (what the rest of the prompt must
hold) and the reversed vector (no effect in a prompt whose AND is on), not the response to size. "A vector
has no effect of its own" is a reading of the AND form only, stated without the README's condition, and
all of it rests on four cells per entry.

Wording the runs support: "With an OR the answer grows with the size of what is written, by less than in
proportion below the full step and by more above it, and the reversed vector moves it the other way by a
fifth to a half as far. With an AND a prompt whose gate is on hardly responds to half of the step (0.12 to
0.22 of the effect) and not at all to the reversed vector, and the same vector does nothing where no
operand is at 1."

### 11. The OR's vector: "half or more of it from the AND form's states" holds for one value of the third input, and the repeat cosines are quoted without their baselines

`intro_list.md` item 5: "The OR's is a difference in direction between two steps of about equal length,
half or more of it from the AND form's states, and repeats with +0.63 to +0.65." (README line 3702 has
"half or more of the vector comes from the AND form's states".)

Evidence (README table after line 3640, recomputed from the states). The OR form's own step supplies 0.42,
0.45, 0.45 of the squared length at c = 0 and 0.49, 0.59, 0.62 at c = 1, the open cell, whose vector the
write-ins use. The AND form therefore supplies 0.55 to 0.58 at c = 0 and 0.51, 0.41, 0.38 in the open
cell. The repeat over placements where no value was detected is +0.30 to +0.43 for the OR's vector and
+0.42 to +0.54 for the AND's; the item gives +0.63 to +0.65 and +0.79 to +0.82 without them, and gives the
AND's own share (0.83 to 0.88) without the README's remark that it is 0.63 to 0.86 where no value was
detected. The length baseline "27 to 34" leaves out 15.9 (newline, layer 24), which only makes the
contrast larger. The item's definition, "the vector by which the state changes where the gate's value
changes", is the form's step minus the other form's step over the same change of the operands; with an
OR about half of that difference is what the AND form does, and README lines 3701 to 3703 say it "does
not show that this is how the OR form writes its gate's value".

Wording the runs support: "...two fifths to nearly three fifths of it from the AND form's states (0.38 to
0.58, according to the layer and the third input), and repeats with +0.63 to +0.65 (+0.30 to +0.43 where
no value was detected)"; for the AND "...with a cosine of +0.79 to +0.82 (+0.42 to +0.54 where no value
was detected)".

### 12. "The two share a part" is stated in bold and not established; "Phi-4 gives the same description" covers four measures

`intro_list.md` item 5: "**Each gate word has a vector of its own, and the two share a part of unknown
size.**" README heading at 3626: "two vectors that share a part". Item 5: "Phi-4's saved states give the
same description at layers 18 to 24 of 40: a grouping has 0.08 to 0.11 more ...". README heading at 3735:
"Phi-4 gives the same description".

Evidence. In the cells that share no state the cosine between the two words' vectors is +0.05 to +0.19
(one shared vector would give 0.62 to 0.64) and −0.02 to +0.10 on the second draw (README lines 3722 to
3723); the case for a shared part is the rise from a baseline of −0.26 and −0.32 where no value was
detected, and the hidden cells, which share a state and stand at +0.13 and +0.23 where no value was
detected. README line 4206 says "the runs do not say whether
the two words' vectors act through one direction that they share". "Of unknown size" includes none, and
"share a part" says there is one. In Phi-4 the same cosine is −0.08 to −0.01 ("never gets above zero" in
the README; the result file's layer 22, which the tables do not print, has +0.017), and operands on
different lines stay more alike there than in the 14B model. Layer 22 also gives +0.122 for the AND's
grouping, outside the quoted "0.08 to 0.11" for "layers 18 to 24" (the tabulated layers are 18, 20, 24).

Wording the runs support: "**Each gate word has a vector of its own. Whether the two share a part is not
settled.**" and "Phi-4's saved states give the same four measures at layers 18, 20 and 24 ...; the cosine
between its two words' vectors in the open cells is at or below zero."

### 13. "Part 3's coordinate" is a third coordinate, not either of the two that Part 3's text reported

`intro_list.md` item 8: "Part 3's coordinate was the gate word's vector at about two thirds of its length,
and it carried what the vector carries at that length (0.142 ± 0.025 of the way against 0.136 ± 0.020)."
README lead at 4284: "Part 3's coordinate was this vector at about two thirds of its length."

Evidence. 0.142 ± 0.025 is the swap along the direction of the prompt's own gate word (`tables.md` near
line 7940). Part 3's table in the README (lines 2203 to 2232) reports the coordinate along D, 0.135 ±
0.022, and along both words' directions, 0.154 ± 0.028, and not this one; 0.142 appears in the README
only at line 4288. README lines 4293 to 4295 say
the coordinate along D "does not fit the same account" (0.35 to 0.59 of the length, cosine +0.58 to
+0.75). For the own word's direction the projection has a cosine of +0.91 to +0.94 with the vector, 0.62
to 0.69 of its length at two tokens and 0.46 to 0.49 at the second operand's token. The figures 0.142 and
0.136 are as quoted.

Wording the runs support: "Part 3's coordinate along the prompt's own gate word was close to this vector
(cosine +0.91 to +0.94) at a half to two thirds of its length, and it carried what the vector carries at
two thirds (0.142 ± 0.025 against 0.136 ± 0.020). The coordinate along the common direction D, which Part
3 reported (0.135 ± 0.022), does not fit that account."

### 14. Step 20: "reproduced ... in the pool" is five sixths

`steps.md` step 20: "The one vector for a gate word reproduced the three tokens' whole states in the pool
and differed from them by up to 3.01 logits on single types of move under an AND".

Evidence. Pooled 0.265 ± 0.020 against 0.317 ± 0.021; paired difference −0.052 ± 0.020 over cells (± 0.031
with pairs of input lines as units), ratio 0.84. README line 4315 says "about five sixths". The 3.01 and
the 1.15 are as quoted.

Wording the runs support: "...carried five sixths of what the three tokens' whole states carry in the
pool (0.265 of the way against 0.317) and differed ...".

### 15. "The state of (1,0) there holds something more that keeps the AND off" assigns a contrast of two states to one of them

`intro_list.md` item 7: "With an AND that token gives the answer the second operand's value, and the state
of (1,0) there holds something more that keeps the AND off."

Evidence. The run is AND (1,0) > (0,0) at the second operand's token: +3.58 ± 0.78 logits (+2.27 ± 0.65 at
three tokens), although the second operand is 0 in both prompts. It compares the state of (1,0) with the
state of (0,0) in a prompt whose first operand is 1; "the state of (0,0) there raises the answer when the
first operand is 1" fits equally. The size differs by placement (0.52 to 0.76 logits in the four cells
whose second operand is var2, 2.63 to 7.66 in the other eight), and the README calls its account a
description in two parts. Also, the 6.02 logits
"on moves that leave the gate alone" in the sentence before is the move (1,0) > (0,1): the edited prompt
has the first operand at 1 in the rest and the second at 1 at the token, so its AND is on; the figure is
what the second operand's value alone explains (compare +6.57 for (1,0) > (1,1)). And with the second
operand unchanged, (0,1) > (1,1) at that token moves the answer by −1.00 ± 0.29, away from the target.

Wording the runs support: "...With an AND that token gives the answer the second operand's value. With
the first operand at 1 in the rest of the prompt, the answer is also 3.6 logits higher with the state of
(0,0) at that token than with the state of (1,0), by amounts that differ between placements, and the runs
do not say which of the two states does that."

### 16. `limits.md`, paragraph 1

- "The description of the saved states has a second draw of the solved examples at the newline of the
  gate's line and at five other tokens". The description files of the two draws
  (`lm_depth2_geom_coder14b_q5_dense.json`, `..._shots8.json`) hold three tokens (second operand, newline,
  naming token), and table `nl_draws` and the text use the newline. Six tokens' states were saved; the
  description was not computed for six. Right: "at the newline of the gate's line (and computed, not
  tabulated, at the second operand's token and the naming token)".
- "How much the two gate words' vectors share is open between the figure of the open cells and that of the
  hidden cells". The two figures are not a bracket: the open cells' figure rises from a negative baseline
  and is −0.02 to +0.10 on the second draw, and the hidden cells share a state. Right: "is open; the open
  cells give +0.05 to +0.19 (−0.02 to +0.10 on the second draw) and the hidden cells +0.39 to +0.44, and
  neither is clean."
- "The size of an OR's code is known only as a tenth ... at the most": see finding 3.
- "That the eight states of a placement are affinely independent was checked at the three tokens of the
  write-ins and at every fourth saved layer": matches `check_general_position.txt` (layers 22 to 46 in
  steps of four, 24 of 24 groups of rank 7 in both models). Item 1 and step 18 state it for "a token"
  without that limit.

### 17. `limits.md`, paragraph 2

- "The first run fixed five kinds of write-in before any result was seen (whole state, mean difference,
  other form's difference, class difference, value vector)." The first committed result file (commit
  96ad0979) holds four of them; the class difference first appears in commit b203eacc together with the
  gate words' vectors. The script of the first commit defines it, so it may have been running. I could
  not confirm "five" from the history.
- "...and at the two operand tokens of the gate's line" and "the runs at the operand tokens": the result
  file has no run at the first operand's token or at the two operand tokens (README line 4069 is a
  placeholder). Not checkable now.
- "the text quotes them where an argument rests on a row": items 7 and 9 quote errors over cells for the
  pair runs. At 22 tokens the errors over cells are 0.049, 0.049, 0.061, 0.053 (whole states, mean
  difference, value vector, own vector). With the 6 ordered pairs of operand lines of each form as units
  I get 0.060, 0.052, 0.064, 0.048, and with the unordered pairs of input lines (3 for each form) 0.087,
  0.070, 0.092, 0.066. The paired differences of findings 4, 6 and 14 are the better test, and the summary
  gives none.
- Confirmed: 96 distinct runs among the 144 moves; four cells per dose move, two for each position of the
  name; Phi-4 has only the pair runs at three tokens; the proposed run at layers 26 to 34 was not made.

### 18. Smaller points

- Item 6: "the tokens add the gate's value to what the input lines give" (OR). Tokens with the OR off
  lower the answer by 2.28 to 2.75 logits where the rest has one operand at 1 and by 0.52 where it has
  both; an addition would give one figure. "Roughly add, except where both operands are at 1" is what the
  type means show. (I did not recompute the cross table itself.)
- Item 6: the correlation of +0.997 over type means is partly arithmetic. Each placement's own difference
  enters the other placements' mean differences with equal weight, so under any response that is close to
  linear the means over cells agree whatever the placements have in common. The item's conclusion "has no
  net effect and still moves single answers" is the right size of claim; "does what the target prompt's
  own states do" in the lead should keep "on average", which it has.
- Item 4 omits that a line's term as operand against the same line's term as third input falls to +0.59
  and +0.63 with the direction removed; not needed for the lead.
- Item 1: "are met by the form's own gate only" is "comes near both" in the README; under an OR the share
  is 0.89 at layer 28 and above 0.9 only at layers 29 to 35 of one draw, which the next sentence covers.
- README line 4153: the slope 0.89 with the correlation +0.988 is a regression through the origin; with
  an intercept it is 0.92. Not in the drafts.

## 3. Would the drafts alone mislead about the evidence for a linear code of the gate's value?

In both directions, in different places.

Too strong: "still found along a vector" for both gates (short answer), where the README heading at 3372
has "clearly with an AND, weakly with an OR" and line 3702 says the OR's vector does not show how the OR
form writes its value; "a fifth to a quarter ... without choosing a direction" with the baseline dropped
(finding 3); "carry the gate's change along one vector" (finding 6); "the vector is the same there"
(finding 8); "share a part" (finding 12); "from layer 28" without the layers and the second draw
(finding 9).

Too weak: "a small part ... of what the answer takes from it" (finding 1); "an OR's a tenth at the most",
where the exact control is as large for an OR as for an AND (finding 3); only the difference-in-differences
vector at 22 tokens and in Phi-4 (finding 4).

A reader of the drafts alone would take away that the code is small, that the answer uses little of it,
and that one vector fails outside two tokens and in Phi-4. The runs support this: the code is a minor part
of the line's variation; its vector, written in, does most of what the whole states do on average on the
moves that change the gate; the class-mean vector does better than the difference-in-differences vector
at 22 tokens and in Phi-4; the response is not proportional and, with an AND, depends on the input lines.
What the runs do not give is a test that separates the gate's value from the operands in what a vector
carries: the own vector removes what the two forms do alike over the same change of the operands, the
value vector keeps the operands' part, and no run decides between 0.352 and 0.430 of the way at 22 tokens
as the figure for the value.

Present in the two README halves and missing from the summary list:

- the three-gate chains (README lines 3499 to 3534);
- the value vector and the class difference do as well as the own vector at three tokens (0.275 and 0.277
  against 0.265), and the value vector better at 22 tokens and in Phi-4;
- the other gate word's vector: the AND's vector does more in prompts with an OR than the OR's own (0.337
  against 0.229 of the way) and the OR's does less than half of the AND's own in prompts with an AND (0.131
  against 0.291);
- the single tokens: naming token 0.148, newline 0.033, second operand's token 0.143 (the last is in
  `tables.md` only); the token that carries most, the naming token, is the one at which the control by the
  other gate word is confounded with the last gate's word (`limits.md` paragraph 2 says so);
- that the tokens' effects do not add by type;
- the second draw's figures (0.07 to 0.12; the OR's read-off share 0.84 to 0.88 is in item 1);
- the baselines of the fitted count and of the vectors' repeat cosines;
- Phi-4's different response by direction with an OR (turns on almost fully, hardly off).

## 4. Sentences checked and found supported (figure matched)

- Item 1: AUROC 1.00 and 0.99 (other gate) and 0.84 and 0.97 (XOR), newline, layer 30.
- Item 1: OR share 0.925 at most (layer 32) on one draw, 0.84 to 0.88 on the other (layers 28 to 41).
- Item 1, step 18: eight states affinely independent (rank 7 in 24 of 24 groups); 5,120 dimensions.
- Item 2: +0.008 and −0.005 at layer 24; operand pair 0.667, 0.664, 0.631.
- Item 3: 0.249, 0.246, 0.240 ("0.24 to 0.25"); 0.604, 0.601, 0.579 ("0.58 to 0.60"); the rest is the
  operands' difference 0.13 to 0.14, the third input 0.11, products 0.16 to 0.17.
- Item 4: cosines +0.79 to +0.91 and +0.33 to +0.48 at layer 24; 0.28 and 0.34, 0.13 and 0.16 at layer 30;
  three of four cells less alike. Heading at 3536 "from layer 28": 0.28 and 0.38, 0.14 and 0.15 at layer 28.
- Item 5: 0.83 to 0.88; lengths 69.9, 76.2, 70.3; +0.82, +0.82, +0.79; +0.64, +0.65, +0.63; +0.05 to +0.19;
  +0.39 to +0.44.
- Item 5, Phi-4: 0.100, 0.112, 0.106 and 0.076, 0.081, 0.080; pair 0.653, 0.644, 0.613; word 0.201, 0.206,
  0.196; two-value form 0.580, 0.591, 0.575 (layers 18, 20, 24).
- Item 6, step 21: correlation +0.9965, slope 0.960; 0.732 and 2.062 logits.
- Item 6: 0.150 ± 0.017 and 0.361 ± 0.034 (difference 0.211 ± 0.028; `slot` 0 is "named first").
- Item 6: with an AND the tokens turn the answer on only where the rest has an operand at 1 (+0.44, +4.88,
  +8.35).
- Item 7: 1.15 logits; 0.179 and 0.185; 6.02 logits; 0.458 ± 0.049, 0.352 ± 0.053, 0.512 ± 0.049.
- Item 8: 0.142 ± 0.025 and 0.136 ± 0.020; +0.022 ± 0.004; +0.268 ± 0.037 and +0.272 ± 0.038; the reversed
  OR vector moves the answer the other way.
- Item 9: 0.342 ± 0.052, 0.319 ± 0.047, 0.278 ± 0.047, 0.152 ± 0.032, 0.068 ± 0.025, 0.257 ± 0.084.
- Step 19: 0.63 to 0.67; 0.58 to 0.60. Step 20: 3.01 and 1.15 logits.
- Short answer: "about two thirds ... a code of the operand pair"; "at the second operand's token the
  answer takes something about the operands themselves" (shifts up to 6.02 logits with the gate unchanged
  in base and target); "moves the answer on average as the target prompt's own states do".
- Limits 1: affine independence at three tokens and every fourth layer; "After layer 36 the two draws
  part" (AND's column +0.082 against +0.101 at layer 36, +0.045 against +0.095 at layer 40).
- Limits 2: 96 of 144; four cells per dose move; "more than twice as far" (0.361 against 0.150); Phi-4's
  scope; the eighteenth referee's second run not made (`responses.md`).
- README leads at 3886 and 3920 and the heading at 3300: figures as above.

## 5. What I did not check

- Items 10 to 12, the chat sentences of the short answer, steps 20 (chat figures) and 22, `limits.md`
  paragraph 3; `verification/referee_T_report.md` was not opened.
- The three-gate chains and `lm_depth3_*` files; table `nl_shape`; the variance split of the cross table
  (`nl_cross3`) behind README lead 3831; the figures of `nl_write_sizes` (0.62 to 0.69, +0.91 to +0.94),
  which I took from the README.
- Phi-4's saved-state figures and the second draw's figures from the states themselves (result files and
  tables only).
- The exact p of 0.085 in step 20 (taken from the README text).
- Whether "the one set of predictions that was written down before its runs were read" is marked as such.
- Part 3's variance figures 0.22 and 0.07, and the opening claim of the short answer about Parts 1 to 3.
- The earlier referees' reports and `responses.md`, beyond one passage on the run that was not made.
