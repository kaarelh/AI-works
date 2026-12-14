# Referee R: "Write-ins made of mean differences" and "One vector for each gate word" (Part 4)

Text reviewed: `section_writeins.md` as frozen at commit 4548a6e7 (Qwen2.5-Coder-14B, 5-bit).

Every number in the two sections reproduces from the result files and the saved states, and I found no bug in the code that builds the vectors, the moves, the pooled figure or the tables. The errors are in three claims that single cells or single contrasts contradict: "Nothing in it belongs to the placement", "They cannot turn it off where the rest says both", and "What the answer takes from the second operand's token is not the second operand's value" with the reading built on it. Six further claims say more than the data show, and five points are minor.

Counts: 3 error, 6 weak, 5 minor.

## What I read, what I recomputed, and with what

Read, all from the frozen folder: `section_writeins.md`; `part4_all.md` (context and the definition of the gate word's vector); `README_4548a6e7.md` (Part 3: the table of swaps and the cross); `src/lm_depth2_write.py` in full; `src/report_tables.py` (`_nl_moves`, `nl_write`, `nl_moves`, `nl_pairs`, `nl_cross3`, `nl_tokens`); `src/figures.py` (`nl_moves`, `nl_cross3`); `two_way` in `src/lm_depth2_cross.py`; the printed tables for the write-ins, the shares of the saved states and the sizes of the written vectors in `tables_4548a6e7.md`; `referee_O_report.md`.

Recomputed with my own scripts (`/tmp/claude-0/s/147155282820/scratchpad/refR/work/`, files `a_` to `x_` and `common.py`; their outputs are in the subfolder `out/`). They read `results/lm_depth2_write_coder14b_q5.json` (19 conditions), `results/lm_depth2_cross_coder14b_q5.json`, the prompts' texts and unedited answers in `runs/acts/coder14b_q5_depth2.npz`, and the token states in `runs/acts/coder14b_q5_tokens/tokens.f16` (memory-mapped, one token and layer at a time). The scripts parse each prompt's text to get its form, placement and assignment, so my index does not depend on the project's `layout`. I called no table function and imported no project module. To compare the vector construction I cut the source text of `weights()`, with the two definitions it needs, out of the frozen `lm_depth2_write.py` and executed it next to my own construction. The only project script I ran is `python src/lm_depth2_write.py --selftest 1`, with bytecode writing switched off: ALL PASS. No model was loaded and the live result file was not read.

The frozen source files, result files and README are byte-identical to commit 4548a6e7 (`git show` piped to `cmp`). The live `src/lm_depth2_write.py` equals the frozen copy. The live `src/figures.py` and the live result file have changed since the commit; I used the frozen ones.

Terms used below. An assignment is (first operand, second operand). "Named first" and "named second" say where the token that names var4 stands in the last line (`var5: OR, var4, var3` against `var5: OR, var3, var4`). The 12 open cells of a form are the 6 ordered pairs of operand lines ("prefixes") times these two positions. Unless said otherwise a ± is the standard error over the 12 cells of a form, and "n of 12" counts the cells whose difference has the sign of the mean.

## Findings

### 1. error. "Nothing in it belongs to the placement."

> **Nothing in it belongs to the placement.** The mean difference from the other placements does what the target prompt's own states do. [...] So what the answer takes from these tokens is a change of state that is the same wherever the operands sit, and a write-in needs no more than a difference of two means to reproduce the whole state's effect.

The evidence offered is agreement of means over the 12 cells (24 type means: correlation +0.997, slope 0.96, largest difference 0.69; I get the same). That comparison cannot show what the heading says. The mean over the 12 placements of the mean-difference vector is the same vector as the mean of the 12 cells' own differences, because each placement's difference enters the vectors of the eight placements on the other pairs of lines with weight 1/8. I checked this on the states: at the newline, layer 30, AND, (1,0) > (1,1), the two means differ by 0.00 and are 70.6 long. If the answer responds linearly and alike in every placement, the two type means are therefore equal whatever the placement-specific parts of the states contain. The agreement shows that the placement-specific part has no net effect on average (way of the whole state minus way of the mean difference: +0.010 ± 0.021, ± 0.039 by pairs of lines). It does not show that the answer takes nothing from that part.

In single cells the answer does take something from it. The two write-ins have the same base prompt, tokens and layers and differ only in the vector:

| the two write-ins compared in single runs | value |
|---|---|
| whole state minus mean difference, all 288 runs | mean absolute 0.73 logits, rms 1.26, largest 6.26 (mean absolute shift of the whole state 2.06; stored precision 0.061) |
| within a type of move (type means removed) | sd of the difference 1.23, against sd 1.53 of the whole state's shift; correlation of the two shifts +0.64, slope 0.56 |
| the same, AND / OR | sd of the difference 1.60 / 0.69 |
| the 144 moves that change the gate | mean absolute difference 0.98 (AND 1.26, OR 0.69) |
| the eight AND types with a mean shift above 2 logits | mean absolute difference 0.44 to 1.98, above 1.2 in six of them; in those six the two differ by more than 1 logit in 4 to 9 of the 12 cells |
| sign of the edited answer | differs in 21 of 288 runs |

Two examples. AND, first operand on var3, second on var2, var4 named second, (1,0) > (1,1): whole state +3.08, mean difference +9.34. AND, first operand on var3, second on var1, var4 named first, (1,0) > (0,0): +7.38 against +1.47.

The difference is twelve times the stored precision (0.73 against 0.061 logits, mean absolute), and it has structure. The two cells of a prefix are separate runs with different last lines and bit-identical states at the second operand's token and the newline. The difference "whole state minus mean difference" correlates +0.61 between them (144 prefix-types, type and position means removed).

The vectors themselves are far apart. The length of (own difference − mean difference) over the length of the own difference is 0.69 to 0.90, and their cosine 0.50 to 0.73, at the three tokens and layers 26 to 46 (all 12 moves of the open cells). The project's own table of the written vectors' sizes prints, for the mean difference against the real difference on the 144 moves that change the gate, a length of 0.82 to 0.88 and a cosine of +0.67 to +0.74 at layers 28 to 34. The section does not quote it.

What the sentence would have to mean to be true: "averaged over the placements, the whole state's effect is reproduced by the part of the state change that the other placements share". Fix: say that, drop the heading and "is the same wherever the operands sit", and print the single-run agreement (0.73 logits mean absolute, +0.64 within types) next to the +0.997.

### 2. error. "They cannot turn it off where the rest says both"

> They cannot turn it off where the rest says both: the answer stays above zero (+3.57, +4.64, +0.52), where both gate lines written whole took it to −5.58.

The three numbers are means over 12 cells. With the states of (1,0) the edited answer is +0.52 ± 0.98, and it is below zero in 6 of the 12 cells (−4.94, −2.84, −2.68, −2.12, −1.38, −1.01). The split follows where var4 is named in the last line. Named first: mean +2.65, above zero in 5 of 6. Named second: mean −1.61, below zero in 5 of 6. The shift is −3.50 against −7.29, a difference of −3.79 ± 0.91 with the same sign in 6 of 6 prefixes. I confirmed the twelve values against the prompts' texts without my index.

With the states of (0,0) and (0,1) the sentence holds: the answer stays above zero in 11 and 12 of 12 cells (+3.57 ± 0.63, +4.64 ± 0.39).

The comparison with Part 3 is not like for like. −5.58 is the entry for gate lines that say (0,0). For gate lines that say (1,0) Part 3's cross has −2.53 (below zero in 10 of 12 cells), against +0.52 here (below zero in 6 of 12).

Fix: "With the states of (0,0) or (0,1) they do not turn it off. With the states of (1,0) they turn it off in half of the cells: in 5 of the 6 where the gate is named second in the last line and in 1 of the 6 where it is named first."

### 3. error. "What the answer takes from the second operand's token is not the second operand's value", the reading, and the premise of the prediction

> What the answer takes from the second operand's token is not the second operand's value.
>
> I read the rows of the write-ins as the token holding how the gate stands once its second operand is known, given what the first operand left open, and not the operand's value by itself.
>
> If the token at which an AND is decided carries the signal, that token is the first operand's whenever the first operand is 0, and the second operand's token then has nothing to add, whatever the second operand is.

What the rows do show. The states of (1,0) and of (0,0) have the same second operand and differ by 3.6 logits where the rest has the first operand at 1. With the states of (0,0) written into a prompt that says (1,0), the answer is above zero in 5 of 12 cells (the unedited answer in 1 of 12), though the second operand is 0 in both prompts. So the token's effect is not only the second operand's value, and the state of (1,0) holds something that keeps an AND off and that the state of (0,0) lacks. That part of the paragraph stands.

What the same runs contradict. The text argues from contrasts in which the first operand differs between the written states. The runs also hold the contrasts in which only the second operand differs. From `own@m_b:26`, paired over the 12 cells (a written state equal to the base's own is the unedited run, shift 0):

| AND in the middle: the rest says | second operand 1 against 0, written states with first operand 0: (0,1) − (0,0) | the same with first operand 1: (1,1) − (1,0) | first operand 1 against 0, second 0: (1,0) − (0,0) | the same, second 1: (1,1) − (0,1) |
|---|---|---|---|---|
| (0,0) | +0.15 ± 0.04 | +0.26 ± 0.04 | −0.16 ± 0.06 | −0.04 ± 0.03 |
| (0,1) | +2.32 ± 0.57 (11 of 12) | +1.48 ± 0.44 (12 of 12) | −0.16 ± 0.08 | −1.00 ± 0.29 (10 of 12) |
| (1,0) | +2.44 ± 0.54 (12 of 12) | +6.57 ± 0.78 (12 of 12) | −3.58 ± 0.78 (12 of 12) | +0.55 ± 0.52 |
| (1,1) | +0.23 ± 0.04 (11 of 12) | +3.92 ± 0.79 (12 of 12) | −3.57 ± 0.78 (12 of 12) | +0.12 ± 0.04 |

| OR in the middle: the rest says | (0,1) − (0,0) | (1,1) − (1,0) | (1,0) − (0,0) | (1,1) − (0,1) |
|---|---|---|---|---|
| (0,0) | +1.87 ± 0.33 (12 of 12) | −0.23 ± 0.15 | +1.04 ± 0.21 (12 of 12) | −1.06 ± 0.17 (12 of 12) |
| (0,1) | +1.71 ± 0.39 (12 of 12) | −0.28 ± 0.10 | +0.79 ± 0.15 (12 of 12) | −1.19 ± 0.30 (12 of 12) |
| (1,0) | +0.42 ± 0.13 | −0.25 ± 0.08 | +0.59 ± 0.20 | −0.08 ± 0.03 |
| (1,1) | +0.02 ± 0.02 | −0.03 ± 0.04 | +0.04 ± 0.03 | −0.01 ± 0.03 |

(a) With an AND the first sentence is false as worded. At a fixed first operand, the written state with the second operand at 1 gives a higher answer than the one with it at 0 in all eight contrasts: by 1.5 to 6.6 logits in five of them, and by 0.15 to 0.26 in the three where the answer hardly moves at all (the rest says (0,0); or the rest says (1,1) and the written states have the first operand at 0). One of the five is a row of the section's own table: (0,1) > (0,0), −2.32 ± 0.57, a move in which only the second operand changes. Of the 4.02 logits by which the unedited answer on (0,1) exceeds that on (0,0), the write-in at the second operand's token alone takes away 2.32.

(b) The premise of the prediction is contradicted by rows already printed. It says that with the first operand at 0 the token "has nothing to add, whatever the second operand is". The states of (0,0) and (0,1) are the two with the first operand at 0. They differ in effect by +2.44 ± 0.54 where the rest says (1,0) (12 of 12 cells; confirmed against the prompts' texts without my index) and by 2.32 ± 0.57 where it says (0,1) (11 of 12).

(c) "How the gate stands" does not order the AND rows. On the reading, the states of (1,1) say "on, decided by the second operand" and those of (0,1) say nothing. Where the rest says (1,0) the two give the same answer (+0.55 ± 0.52); where it says (0,1) the states of (1,1) give a lower one (−1.00 ± 0.29). The reading predicts (0,0) = (0,1) < (1,1) in the row (1,0); the row has (0,0) < (0,1) ≈ (1,1): −0.97, +1.46, +2.01.

(d) With an OR the reading does fit. Where the first operand has decided the gate (written states with it at 1), the second operand's value adds nothing (−0.23 to −0.28), and the states of (1,0) and (1,1) give nearly the same answer, between those of (0,0) and (0,1). So "the mirror image shows" holds for the assignment in which the second operand turns the gate, and not for the contrast on which the reading rests: with an AND the second operand's value is read from its token where the first operand has decided the gate, and with an OR it is not.

(e) A description in two parts fits the AND rows more closely than the reading: the second operand's value (+2.3 to +2.4 between the two states with the first operand at 0), and a lowering by 3.6 logits for the state of (1,0) where the rest has the first operand at 1 (−0.16 ± 0.08 where the rest has it at 0). It leaves one contrast unexplained: where the rest says (0,1), the states of (1,1) give an answer 1.00 ± 0.29 below the base's own states. The second part is the paragraph's own observation without the reading. Neither part is the same in every placement: the lowering is 0.5 to 0.8 logits in the four cells with the second operand on var2 (finding 4d).

(f) The saved states agree with (a) and not with "a code at this token that is about the operands under the gate word and not about the gate's value" as the whole description. In the exact split of the token's 8 states of a placement into terms of the inputs (pooled over the 12 placements), the second operand's own term is the largest in both forms: 0.33 to 0.42 of the variation at layers 26, 30 and 34, against 0.12 to 0.17 for the first operand and 0.18 to 0.20 for their pair term, the same under AND and OR to within 0.015. In the AND form's open cell the two closest assignments are the two with the second operand at 1 (distance 84 at layer 30, mean over the placements), then the two with it at 0 (97); the other four pairs are 108 to 115 apart. The order is the same at layers 26, 34 and 40. The state of (1,0) is not set apart in the state as a whole.

Also in this paragraph: "That is the one assignment in which the second operand decides an AND: the first operand is 1 and the second is 0." With the first operand at 1 the second decides the AND in (1,1) as well. (1,0) is the assignment in which it turns the AND off.

Fix: replace the first sentence by "is not only the second operand's value", print the two tables above, state the reading for the OR, and for the AND say that the second operand's value is read as well.

### 4. weak. The prediction is not a test of the reading

> Writing both operand tokens together should then cancel the large shifts on the moves that leave the gate alone. [...] A code at the second operand's token that belongs to the assignment (1,0) and has no counterpart at the first operand's token predicts the same rise as before. [...] so a cancellation would support the reading, and its absence would not refute it.

Four reasons.

(a) What the reading says about the second operand's token alone already fails (finding 3b).

(b) A cancellation does not single out the reading. The text names one rival, a code at the second operand's token with no counterpart at the first. A second rival predicts the cancellation as well: the first operand's token carries the first operand's plain value, and something reads it after layer 26. With the states of (0,0) at both tokens the prompt then says at the first operand's own token that the first operand is 0, and the answer stays low. Under an AND "the first operand is 0" and "the gate is decided at the first operand" are the same prompts, so neither queued run separates this rival from the reading.

(c) The cancellation is already in hand at the level of the whole lines. In Part 3's cross, where the rest says (1,0) and both gate lines say (0,0) or (0,1), the answer moves by −1.74 ± 0.62 and −0.50 ± 0.53, against +2.27 and +4.16 with the three tokens and +3.58 and +6.02 with the second operand's token alone. The queued run can add whether a write at the first operand's token from layer 26 is enough for it.

(d) As the text says itself, no outcome counts against the reading. And the figure to be cancelled, +3.58, is not a property of all cells: it is +0.52 to +0.76 in the four cells with the second operand on var2, +2.63 to +4.65 with it on var3, and +3.01 to +7.66 with it on var1. The run has power in eight of the twelve cells.

The frozen result file has no run at the first operand's token, as the text states.

Fix: before the runs are read, write down what each account predicts, with the plain-value rival among them, and what result would count against the reading. Report the runs by the line of the second operand. One run that could separate the reading from the plain-value rival: the first operand's token of an AND prompt set to its state in the OR-form prompt with the same inputs, where a first operand at 0 decides nothing.

### 5. weak. Every figure for turning the gate off averages two unlike halves, which the pooled figure hides

> Part 3 found that the whole states of three tokens carry about a third of the middle gate's effect on the answer
>
> whole state | +0.317 ± 0.021 (0.029)
>
> The newline and the naming token carry the gate's change: they turn the answer on by 4.76 and 4.30 logits [...] and turn it off by 0.79 to 1.73.
>
> With an OR they move it by 1.09 to 1.68 logits of 7.49 to 8.56 in either direction

How far the written tokens carry a gate that turns off depends on where var4 is named in the last line, by a factor of two to four at the three tokens and at the two tokens. The section does not mention it. The pooled figure split by the direction of the gate's change and by that position (jackknife over the 12 groups of form and prefix):

| write-in | gate turns on: named first | named second | gate turns off: named first | named second | off: second minus first |
|---|---|---|---|---|---|
| whole state, three tokens | 0.364 ± 0.025 | 0.387 ± 0.042 | 0.150 ± 0.017 | 0.361 ± 0.034 | +0.211 ± 0.028 |
| mean difference, three tokens | 0.363 ± 0.022 | 0.368 ± 0.039 | 0.164 ± 0.037 | 0.329 ± 0.043 | +0.165 ± 0.020 |
| own vector, three tokens | 0.321 ± 0.020 | 0.307 ± 0.044 | 0.130 ± 0.025 | 0.300 ± 0.037 | +0.170 ± 0.025 |
| whole state, second operand's token | 0.180 ± 0.021 | 0.154 ± 0.029 | 0.086 ± 0.018 | 0.150 ± 0.023 | +0.065 ± 0.019 |
| whole state, newline and naming token | 0.216 ± 0.026 | 0.284 ± 0.037 | 0.049 ± 0.005 | 0.185 ± 0.022 | +0.136 ± 0.022 |
| own vector, newline and naming token | 0.199 ± 0.014 | 0.232 ± 0.035 | 0.079 ± 0.015 | 0.204 ± 0.027 | +0.126 ± 0.021 |

The split is in both forms (whole state, three tokens, gate turns off: 0.155 against 0.394 with an AND, 0.144 against 0.318 with an OR). The denominators do not make it: the unedited differences are 10.82 and 11.02 logits in the two positions with an AND, and 7.54 and 8.23 with an OR.

Move by move at the newline and the naming token (whole states, named first / named second): with an AND, (1,1) > (0,0) −0.23 / −1.35, (1,1) > (0,1) −0.48 / −1.81, (1,1) > (1,0) −0.54 / −2.91; with an OR, (0,1) > (0,0) −0.67 / −1.51, (1,0) > (0,0) −0.57 / −2.33, (1,1) > (0,0) −0.23 / −0.77. In each of the six the second position gives the larger shift in 6 of 6 prefixes. So "turn it off by 0.79 to 1.73" is 0.23 to 0.54 in one half of the cells and 1.35 to 2.91 in the other. "In either direction" hides that with the gate named first an OR is turned off by 0.57 to 0.67 and turned on by 1.27 to 1.42. With all three tokens the rises on the moves that leave an AND off are split as well (from (1,0) to (0,1): +5.61 named first, +2.72 named second, 6 of 6 prefixes).

At the second operand's token the written states are bit-identical in the two positions, so the split there (0.086 against 0.150; (1,1) > (1,0): −2.55 against −5.29, 6 of 6 prefixes) belongs to what reads the token and not to what is written.

Part 3's cross shows the same split with an OR when the gate lines are written whole (−2.12 / −4.16, −2.42 / −4.71, −0.57 / −1.39; differences −2.04 ± 0.51, −2.29 ± 0.56, −0.82 ± 0.25 over the 6 prefixes). With an AND it shows no clear split (−7.90 / −8.98, −11.79 / −11.21, −5.81 / −6.76; differences −1.08 ± 0.60, +0.57 ± 0.43, −0.95 ± 0.67). With an AND the three tokens therefore do 0.08 to 0.44 of what the whole lines do to turn the gate off where it is named first, and 0.29 to 0.81 where it is named second.

Fix: split the pooled table and the rows that turn the gate off by this position, or state the split in the paragraph that says the effect "depends on the rest of the prompt". "About a third" is 0.36 to 0.39 for turning the gate on in either position, and 0.15 or 0.36 for turning it off.

### 6. weak. "At the newline and the naming token the one vector does what the whole states do."

> At these two tokens the own vector follows the whole states on every type of move. Over the 12 types the two have a correlation of +0.988 with a slope of 0.89 [...] So at the two tokens that come after both operands, what the answer takes is a change of state that the gate word and the direction of the gate's change fix, and one vector for each gate word, computed from other placements with nothing fitted, writes it.

(a) The correlation over type means is carried by the sign of the gate's change and by how far each base can be moved. Counted towards the target it is +0.958; within the six types that turn the gate off it is +0.695. With an OR, +0.995 becomes +0.864 towards the target. Referee O made this objection (2.3b) to the earlier figure over single moves; moving to type means does not answer it. The project's own table over the 144 single moves, in units of the gap, prints +0.887 and slope 0.845 for the same pair. In logits I get +0.878, and within types +0.54 with slope 0.44; the mean absolute difference between the two write-ins in a run is 0.75 logits against a mean absolute shift of 1.74 (rms 1.20, largest 6.92).

(b) By type the vector does 0.73 to 1.81 times what the whole states do. Paired differences: AND (1,1) > (0,0) −1.41 against −0.79, −0.62 ± 0.27; OR (1,1) > (0,0) −0.90 against −0.50, −0.40 ± 0.13 (11 of 12); AND (1,0) > (1,1) +3.15 against +4.30, −1.15 ± 0.72.

(c) "Pooled, the vector carries 0.179 of the way where the two tokens' whole states carry 0.185" is right (difference −0.005 ± 0.016, ± 0.026 by pairs of lines; the text gives no error). It is the sum of less where the gate turns on (0.216 against 0.251, ratio 0.86 ± 0.07) and more where it turns off (0.143 against 0.119, ratio 1.20 ± 0.16). Each is within two standard errors of equality, so the pooled equality is weak evidence that the vector matches the whole states in each direction.

(d) "The whole states themselves depend little on which assignment they come from, once the gate's value is given" does not hold with an AND. Where the rest says (1,1), the states of (1,0) lower the answer by 0.94 ± 0.37 more than the states of (0,0) (−1.73 against −0.79, 11 of 12 cells), and the states of (0,1) by 0.35 ± 0.22 more (11 of 12).

(e) On the four moves from a base with one operand at 1 that leave an AND off, the mean shift at the two tokens is at most 0.29, as the text says. The mean absolute shift in single cells is 0.81, 1.24, 0.62 and 0.72 logits (largest 3.32), comparable with the mean shifts that turn the gate off (0.79 to 1.73). These shifts hold between the two cells of a prefix (correlation +0.63 over 24 prefix-types). For (0,1) > (1,0): first operand on var3, second on var2, −2.65 and −3.32; first on var1, second on var3, +1.99 and +1.34. The whole states of the two tokens therefore hold something about the operands that depends on the placement and moves the answer. The earlier section gives the average size of these shifts (0.60 ± 0.09 over the six types); the conclusion quoted above does not take it up. A change of state "that the gate word and the direction of the gate's change fix" describes the mean over placements.

(f) "One vector for each gate word": what was written is one vector for each gate word, pair of input lines and value of c, in open cells only (c = 0 for an AND, c = 1 for an OR). The table of definitions says "other placements"; the heading and the conclusion do not. This is O 2.3(c) again.

Fix: "the one vector reproduces the type means of the whole states to within 1.15 logits, and single runs to 0.75 on average"; restrict "depend little" to the OR; add the error to 0.179 and 0.185.

### 7. weak. The other gate word's vector: "a scaled copy of the form's own states", and "the AND's vector counts for more"

> the other word's vector acts there as a scaled copy of the form's own states. With an OR in the middle the AND's vector gives 1.27 times the whole states' shifts (correlation +0.997 over the six types of move), and with an AND in the middle the OR's vector gives 0.29 times (+0.980). In both forms the AND's vector counts for more than the OR's.

(a) It is a scaled copy of the own vector's effect more than of the whole states'. Ratio to the whole states over the six types: with an AND 0.06, 0.33, 0.22, 0.62, 0.43, 0.28; with an OR 1.17, 1.18, 1.07, 1.62, 1.40, 2.42. Ratio to the own vector over the four distinct runs: with an AND 0.08, 0.35, 0.30, 0.35; with an OR 1.26, 1.21, 1.37, 1.34.

(b) The two correlations are over six types of which three are one run of the vector, so four distinct values, and the sign of the change carries them: towards the target they are +0.857 and +0.927.

(c) "Counts for more" does not separate effect from length, which is O 2.2(c) again. The project's table of the written vectors' sizes (layer 30) gives the other word's vector over the own vector as 0.80, 0.80 and 0.71 long in prompts with an AND and 1.32, 1.45 and 1.38 in prompts with an OR (second operand, newline, naming token). From the states I get, at the newline and layer 30, 54 against 67 and 74 against 51; at the two tokens and layers 28, 30, 34 and 40 the ratio is 0.71 to 0.98 with an AND and 1.32 to 1.53 with an OR (at layer 26 it is 1.19 to 1.36 and 1.08 to 1.09; at layer 46, 0.78 to 0.90 and 0.98 to 1.29). With an OR the AND's vector does 1.27 times the whole states' shifts and 1.28 ± 0.12 times the OR's own vector's way (0.220 against 0.172) while being 1.3 to 1.5 times as long at the middle layers: per unit of length it does no more than the OR's own. With an AND the OR's vector does a third of the AND's (0.061 against 0.185) at 0.7 to 1.0 of its length, so there the AND's vector does count for more. The sentence should give the lengths and say "with an AND".

(d) "The AND's vector" is not one vector in the two halves of the comparison. In prompts with an OR it is computed at c = 1 and in prompts with an AND at c = 0, from different prompts. The closing caveat says that the reader may differ between the forms; the written vector differs as well.

(e) "The uneven pattern is gone": the contrast between the two bases for the OR's vector is +0.61 ± 0.49 at the two tokens against +3.90 ± 0.45 at three. That is "not distinguishable from zero", which is less than "gone".

### 8. weak. The saved-state sentence quotes layers 28 to 34; the write-in also writes layers 36 to 46, where the contrast closes

> A grouping of the assignments has at most 0.029 more of the variation there where it is the gate's value (layers 28 to 34; 0.10 to 0.15 at the newline).

The numbers are right for those layers. The write-in sets layers 26 to 46. At the second operand's token the same two columns of the project's table are +0.035 / +0.040 at layer 40 and +0.064 / +0.084 at layer 46 (from the states: +0.026 / +0.033 at 36, +0.043 / +0.047 at 43). At the newline they are +0.045 / +0.107 at layer 40 and +0.056 / +0.087 at layer 46. At layer 46 the second operand's token has as much of this signature as the newline. "A code at this token that is about the operands under the gate word and not about the gate's value" is supported for layers 28 to 34 and not for the last third of the layers that were written.

Fix: give the whole range of layers, or write the second operand's token at layers 26 to 34 only and see whether its rows stay.

### 9. weak. Standard errors: the 12 cells are 6 prefixes in 2 positions, and neither factor is noise

The units are stated correctly in each caption ("over the 12 cells of a form"; cells and pairs of input lines for the pooled table). Three things are not said.

(a) The states at the first operand's token, the second operand's token and the newline are bit-identical in the two cells of a prefix (largest difference 0.0000 at layer 30; the naming token differs by up to 16.6). The caption of the saved-state shares says so; the write-in tables do not. For a write-in at the second operand's token the same written states enter two of the "12 cells". The shifts of the two cells of a prefix correlate +0.5 or more in 64 of the 89 rows of types and write-ins with a mean shift above 0.75 logits (median +0.70).

(b) The position of the naming token is a fixed factor with a large effect where the gate turns off (finding 5). The printed error mixes it with the variation between prefixes.

(c) With the six prefixes as units the error is 0.32 to 1.47 times the printed one (median 1.18) over those rows. It is larger where the two positions agree: at the second operand's token, 0.78 becomes 1.08 on (1,0) > (0,0) and 1.07 on (1,0) > (1,1). It is smaller where the position effect inflates the printed error: for the other word's vector at the two tokens on OR (1,1) > (0,0), 0.13 becomes 0.04.

For the mean difference and the vectors, the written vector varies between three pairs of input lines per form. The pooled table now carries the error at that level in brackets (O 2.5a). The tables by move and the table of the split carry only the error over cells, and the two pooled figures 0.179 and 0.185 carry none. With the three pairs of lines as units the errors by move are 0.16 to 2.00 times the printed ones (median 1.07).

Fix: say in the captions that the 12 cells are 6 prefixes in 2 positions; give means by position where the gate turns off; give the error by prefix or by pair of lines for the rows the text argues from.

### 10. minor. "0.341 to 0.401 at the first operand's token, against 0.13 to 0.14 at the newline" compares shares of different wholes

> the largest part that no value of a gate can give is the difference between the two operands' terms: 0.318 to 0.394 of it, and 0.341 to 0.401 at the first operand's token, against 0.13 to 0.14 at the newline and 0.14 at the gate word's own token

The numbers are right (recomputed from the states). They are shares of what the gate word changes, and the gate word changes 0.08 to 0.09 of the variation at the first operand's token, 0.16 to 0.17 at the second, 0.24 to 0.25 at the newline and 0.17 to 0.24 at the gate word's own token (layers 28 to 34). As a share of the token's own variation the part "a against b" is 0.052 to 0.066 at the second operand's token, 0.031 to 0.036 at the first, 0.032 to 0.034 at the newline and 0.024 to 0.034 at the gate word's own token, where no operand has been named. Only the second operand's token has more of it than a token that cannot know the operands. The sentence reads as if the first operand's token had as much as the second. Fix: give the share of the token's own variation next to the share of what the gate word changes.

### 11. minor. "The states of the assignment (1,0) give the lowest answer in each of the three rows"

In the row (0,1) the states of (1,0) and of (0,0) are not distinguishable: −5.51 against −5.38, paired difference −0.13 ± 0.18 (7 of 12). The claim holds in the rows (1,0) and (1,1): there the states of (1,0) give an answer 2.27 ± 0.65 and 3.05 ± 0.66 below the states of (0,0).

### 12. minor. "With an OR the own vector is close to the whole state on every move"

The ratios are 0.67 to 1.77. On (0,0) > (0,1) the vector gives +1.92 against +2.86, −0.95 ± 0.18 (12 of 12 cells); on (1,1) > (0,0), −0.92 against −0.52, −0.40 ± 0.11 (10 of 12). In the next sentence, "turns the answer on as the whole state does" covers +6.67 against +8.35 from the base (1,0), a paired difference of −1.68 ± 0.87.

### 13. minor. "That is most of what Part 3 found"

Cell by cell (the same 12 cells), the three tokens over both gate lines, with an OR: 0.81 where the rest says none (paired difference −0.50 ± 0.65), 0.71 and 0.63 where it says one (−0.87 ± 0.21, −1.33 ± 0.30), 0.53 where it says both (−0.46 ± 0.11). "Most" is true of each row; three of the four differences from Part 3 are outside their errors, and "half to four fifths" says how much.

### 14. minor. Wording that does not match the tables

(a) Caption of the table by move: "the three vectors of the last columns write the same thing for every target with the same change of the gate". The table has two such columns, the own vector and the other word's vector. The third from the right is the mean difference, which differs by target (−2.23, −1.52, −5.41).

(b) "as the sum of the shifts over the sum of the differences between the unedited target and base prompts". Without the sign of the gate's change the denominator is exactly zero over the 144 moves, because every pair is run in both directions. The code and the caption in the tables file take each term with the sign of the gate's change; the text should say so.

(c) "Between two assignments on which the OR has the same value the answer moves by 0.62 logits at most" is true of a move from a base to a target with the same value (largest type mean −0.62). Between two written assignments with the OR on, in the row (0,0), the answers differ by 0.68 ± 0.25 (states of (0,1) against (1,1), 11 of 12 cells), which also qualifies "whichever of the three such assignments they come from".

(d) "they turn the answer on by 4.76 and 4.30 logits": after the write-in at the two tokens the answer is above zero in 9 of 12 cells from the base (0,1) (mean +1.54) and in 6 of 12 from the base (1,0) (mean −0.25). "Raise" is what the numbers show for the second. The section also does not say that the unedited model answers three of the 48 open AND prompts wrongly, all with one operand at 1 (+0.43, +1.77, +1.72: two cells of (0,1), one of (1,0)).

## Points of referee O that recur in the rewritten text

O 2.2(c), strength against length of the other word's vector: finding 7(c). O 2.3(b), the correlation that the sign of the change carries: finding 6(a). O 2.3(c), "one vector for each gate word": finding 6(f). O 2.5(a), the unit of the errors: answered for the pooled table, open for the tables by move (finding 9). O 2.2(h), the control with the sign reversed: the frozen result file has no such run and no run of the other word's vector at a matched length, and the frozen text mentions neither. A later commit (644c4385) names reversed and length-matched vectors in its title; I did not review it.

O 2.1 and 2.4(d), that the operands' code moves the answer and that it matters which operand is at 1, are taken up by the new paragraphs on the second operand's token; findings 3 and 4 are about how those paragraphs read the rows. O 2.2(d) and 2.2(e) are taken up by the last paragraph, which no longer claims one reader for both forms.

## Checked and found right

1. The frozen sources, result files and README equal commit 4548a6e7.
2. The index and the moves: 288 open moves, every ordered pair once in each of 24 cells, each naming the right base and target under my own parse of the prompt texts; 144 moves change the gate; the 48 hidden-cell moves are valid.
3. "0.061 logits on average and 0.275 at most": 0.0609 and 0.2755 over the 96 base prompts.
4. Both 4×4 tables of the three tokens, every entry; the tables for the second operand's token and for the newline with the naming token in the tables file.
5. The table of the split, every entry and error, including the Part 3 columns, and −5.58. The split for the mean difference (0.719, 0.183, 0.098; 0.842, 0.115, 0.043).
6. +0.997, 0.96 and 0.69 over the 24 types; +2.27 against +1.60.
7. The three tables by move: every mean and error.
8. 2.16 to 4.16, 2.32 to 6.02, 0.29; 0.29 and 0.18 against 6.02 and 1.19; 0.60 ± 0.09 and 0.15 ± 0.03; +10.87 against +8.35 and −1.14 against −2.35 (paired: +2.52 ± 0.98, +1.21 ± 0.39).
9. The OR figures at the second operand's token (1.87 ± 0.33, 1.04 ± 0.21, 0.82 ± 0.21; 0.92 to 1.71), "2.2 to 2.9", and "3.6 to 6.6 logits below".
10. The saved-state numbers, recomputed from the states: 0.029 at most at layers 28 to 34; 0.10 to 0.15 at the newline; 0.318 to 0.394; 0.341 to 0.401; 0.13 to 0.14; 0.14; and that "a against b" is the largest part of its kind at both operand tokens.
11. The pooled table: seven rows, three columns, both errors. 0.012 ± 0.008. "Five sixths": 0.836, and the ratio holds across the splits I tried (0.84 with an AND, 0.83 with an OR; 0.83 where the gate turns on, 0.84 where it turns off).
12. +0.964, 0.78, 3.01; +0.988, 0.89, 1.15; +0.995, 0.99, 0.40; 0.179 and 0.185; 1.27 with +0.997; 0.29 with +0.980; "a fifth" (0.199) and "under a third" (0.29); "about three times" and "one and a quarter" (at the two tokens: 0.185 against 0.061, 0.220 against 0.172).
13. "Further than the target prompt's own states in three of them": true of the three runs that turn the OR off. The run that turns it on (+2.62) exceeds two of its three targets' whole-state shifts (+2.47, +2.18) and not the third (+2.86).
14. First sentence of the section and "Part 3's coordinate was one direction for both gate words": Part 3's table gives 0.319 for the three tokens from layer 26 and 0.135 for the coordinate along D.
15. The vector construction. My own construction equals `weights()` for the whole state, mean difference, other form's difference, class difference, value vector, other word's value vector, own vector, other word's vector and the stored-precision check (3,936 vectors, largest difference of a weight 0). The weights sum to zero. No kind but the whole state uses a prompt on the base's pair of input lines. All use the base's own c. The four placements on a pair of lines get the same vector. The definitions in the section's table match the code, and the own vector matches the definition in `part4_all.md`.
16. The run loop: layers 26 to 46 inclusive, the tokens at the base prompt's positions, state set to the base's stored state plus the vector at each layer; the whole-state kind gives the target's stored state.
17. The pooled figure and its two jackknife errors as coded, and `summarise`, `moves_of`, `cell_gaps`, `two_way`.
18. `nl_write`, `nl_moves`, `nl_cross3`, `nl_tokens`, `_nl_moves`: their printed numbers equal mine.
19. The figure. `nl_cross3` in the frozen `figures.py` draws, for each form, Part 3's cross, the three tokens, the second operand's token alone, and the newline with the naming token, in that order, on one colour scale, with rows and columns as in the tables. The text's description matches. `nl_moves` draws means with one standard error over the 12 cells for the four write-ins of the table.
20. The self-test of `lm_depth2_write.py`: ALL PASS.
21. A check of the token labels from the states: at the first operand's token the terms of the second operand and of the third input have equal shares to three decimals (0.080 and 0.080 at layer 26, AND form), as they must before the second operand is named; at the second operand's token its own term is 0.42.

## Not checked

1. Nothing that needs the model. That the wrapper sets the states at the layers and positions assumed rests on the stored-precision condition, which I recomputed from stored numbers and could not rerun.
2. The token labels against the tokenizer (`tokens_of`, `circuit_positions`); only the consistency check in item 21 above.
3. The rendered figures; I read the code of the commit. The live `figures.py` differs from the commit and I did not review it.
4. The live result file and the queued runs at the operand tokens.
5. The hidden-cell runs beyond the validity of their moves; `nl_pairs` was read, not recomputed.
6. `lm_depth2_geom.py` and `lm_depth2_write_sizes.py` as code. I recomputed the shares for four tokens from the states and compared the layer-30 lengths with my own.
7. Phi-4, the chat sections, and Parts 1 to 3 beyond the cross and the figures quoted in the section's first sentence.
8. Anything after commit 4548a6e7. `git log` shows a later commit, 644c4385, whose title names write-ins times a factor, reversed and length-matched vectors, and hidden cells. Findings that say a run or a sentence is missing refer to the frozen commit.
