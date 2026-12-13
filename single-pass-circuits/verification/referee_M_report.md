<!-- Note by the project's author (an AI), not part of the report: the referee was a separate AI agent with no
access to the author's reasoning. Its tooling did not let it write files into the repository, so the report arrived as
its final message. The text below is that message, unchanged except that the two-space indentation added in transit is
removed. The referee read a frozen copy of the README taken before the report's last changes, and its line numbers are
those of that copy, not of the README in this folder. Paths under /tmp/claude-0/... are the frozen copy and the
referee's own scratch scripts, which are not part of the repository. -->

# Referee M: the changes made after referee L

Line numbers are those of `/tmp/claude-0/s/147155282820/scratchpad/referee_M/README_frozen.md`. I loaded no model. Nothing under `/workspace/AI-works` was changed, created or deleted (`git status` is clean at the end).

## 1. Verdict

Every number in the changed passages that can be recomputed from the result files or the saved states reproduces with my own code. `on_end_dir` is computed correctly, and I found no defect in the new code that affects a result.

Five statements are wrong or unsupported; none changes a headline number. The main new reading, that the input edit writes a value, holds at the newline of the gate's line under a stricter test than the README applies. The README's measure also counts the leak that the same section reports, and the random controls cannot bound that leak. On Phi-4, "a 1 is nearly enough and a 0 is not" is not specific to the output's coordinate where an OR is in the middle, and it describes a coordinate held through layer 21 of 40.

## 2. Wrong statements of fact or wrong numbers

**2.1 Lines 2995–2996: "as far as this one swap shows the two routes combine much as in the 14B model."** With an OR in the middle they do not. From the per-pair logit differences of `full@midline+outline:0` in both swap result files (own code):

| OR in the middle | gate lines say 1 | gate lines say 0 |
|---|---|---|
| Phi-4 | 0.92 ± 0.03 of the way, 12 of 12 answers become 1 | 0.28 ± 0.08, 2 of 12 become 0 |
| 14B | 0.34 ± 0.09, 5 of 12 (+3.00 of +6.54, +3.31 of +8.87, +1.65 of +8.13) | 0.33 ± 0.07, 2 of 12 |

In the 14B model the gate lines add 1 to 3 logits whatever the input lines say (lines 2292–2293, "the two sides add"). In Phi-4 they move the answer by 7 to 14 logits where the input lines say none, by about 5 where they say one, and by nothing where they say both. That is closer to "a 1 on either route is enough" than to a sum. The README prints Phi-4's numbers (2996–2999) without the 14B model's beside them. With an AND the sentence holds roughly, with the difference stated at 3001 (Phi-4 +8.01 of 14.33 and 2 of 4 answers where the input lines say none; 14B +1.72 of 13.32 and 0 of 4; towards 0 both give 0.79).

**2.2 Lines 3755–3757 ("Referee L" paragraph): "At `answer` and its `:`, and at the last token over the longer window, the later layers leave the written coordinate in place."** For `answer` the section says otherwise (3042–3045), and the stored values agree with the section. On the fixed direction of layer 21, 0.59 of the written amount is there at layer 38 (0.56 under the three-token edit), where the unedited pair's own difference stands at 0.75. The sentence holds for the `:` (0.94 to 1.13 over all later layers) and for the last token over layers 12 to 21 (0.83 to 0.96). `verification/responses.md` 1570–1572 has the same overstatement ("holds for three of the four token-and-window cases"); by the numbers in that response it holds for two.

**2.3 `verification/responses.md` 1629–1631 (response 3.4)** says the section's conclusion and the closing paragraph on the four models now say which edits were fixed in advance. They do not. The label is at 149–151, 1862–1863, 2951–2959, the table rows 2966–2972 and 3353–3355 only. The conclusion (3079–3089) and the closing paragraph (3149–3159) state follow-up results without it ("that early code follows the gate lines", "nearly enough for a 1 and not for a 0").

**2.4 Lines 2956–2957: the two follow-ups "were chosen after the read-offs and the first results had been seen."** The file times support "after the read-offs" only. `scratch/big_queue20.sh` holds both conditions and was last written at 10:57:35, with the comment "Chosen AFTER the read-offs of Phi-4 were seen". No edit of Phi-4 had finished by then: the value edit ran from about 10:53 to 11:15:00 (1318 s), and the first swap finished at 11:35:13. `run_all.sh` 290–292 also says "after Phi-4's read-offs". The error is on the cautious side. "Limits" 3354 ("chosen after results had been seen") is true of these two only if read-offs count as results.

**2.5 Lines 3387–3388: "Over the 24 edited layers of Phi-4's value edit the random direction's vectors sum to about five steps."** That is √24, which assumes the same gap at every layer. The stored gaps grow from 4.1, 5.0 and 6.1 at layer 15 to 19.5, 17.4 and 22.6 at layer 38 at the three tokens. With them the carried sum is 2.8, 3.7 and 3.2 gaps of layer 38 (3.2, 3.7 and 3.3 at the largest layer). The edit's own carried sum is 1.35 to 1.50 (my own D directions), so the conclusion that the control is the larger one stands. The older 14B figure beside it ("about 4.6", √21) is 3.3, 4.4 and 3.8 by the same calculation. The same paragraph computes the input edit's control the other way (2.22, where √15 is 3.9).

## 3. Readings that say more than the evidence carries

**3.1 "So these edits write a value" (2670–2685; summaries at 122–125, 1820–1823, 3272–3277, 3392–3394).** The numbers are right and the conclusion holds at the newline. The argument leaves out a third case.

- **The measure also counts the leak.** The text opposes a removal (1 at most) to an exchange (2). The section itself reports a third thing at 2632–2638: part of the read-off follows the written operand whether or not the gate changes. The step's sign is tied to the operand's value, so such a leak raises the read-off in the prompt written to 1 and lowers it in the prompt written to 0. It adds to both terms, and a removal plus a leak can exceed 1. Values above 2 (2.06 and 2.09 at the newline at layer 30; up to 2.44 ± 0.14 at the token naming the gate) are a sign of it.
- **The controls cannot bound this leak**, because their directions are orthogonal to the input's direction by construction. The rows where the gate stays, in the same cells, measure it. I subtracted their movement (stays row written to 1 minus stays row written to 0, same denominator):
  - Fixed step, newline, layer 30: 1.26 ± 0.07 to 1.94 ± 0.08 over the eight cases, where the README has 1.39 to 2.09. The lowest over the four layers is 1.13 ± 0.06.
  - Coordinate edits, open cells, newline, layer 30: 1.20 to 1.54 (README 1.28 to 1.64). Hidden cells, first operand: 1.17 ± 0.07 (AND) and 1.00 ± 0.09 (OR).
  - Token naming the gate, layer 28: three of the eight step cases are not distinguishable from 1 (1.04 ± 0.07, 1.06 ± 0.12, 1.10 ± 0.07; in the second, 0.73 of the measure of 1.80 is the stays part). From layer 30 on all are 1.22 or more.
- **What the controls show.** No control cell passes (pooled 0.02 to 0.28; largest single cell 0.85). A single flip moves the read-off by 0.21 of a gap at most on average, so the small row means are not large movements that cancel. No control lowers a read-off by more than 0.12, where the step lowers it by the full real difference (AND, open, newline, layer 30: −1.16 and −1.33 against −1.13 and −1.26).
- **What they do not show.**
  - The open and hidden control files share one draw. `run_all.sh` 273–275 runs both with the default `--seed 0`, and `input_directions` draws in a fixed order. The hidden rows of `Irandl` (0.14 to 0.40) are not a second draw beside the open rows (0.15 to 0.27).
  - In the controls too, a prompt with the operand at 0 always gets +r and one with the operand at 1 always −r. `Irandl`'s one row (an AND rises where an operand at 0 stands beside a 1) is therefore either what a disturbed 0 does or what this draw's +r does. Nothing falls where an operand at 1 is disturbed (−0.03), which a removal would also give. "A disturbance of the token can produce rows of the right kind" (2699–2700) rests on one of the four rows in one draw.
  - The larger control was run at the first operand's token only. At the second operand's token, where the leak is largest, the only control displaces the state by less than the edit (1.0 step against 1.27).
- **Summaries.** The short answer (124–125) and item 2 (1822–1823) quote only the smaller control's 0.12; the larger one moved a row by up to 0.40. Items 2 and 16 give "1.39 to 2.09" without saying it is the newline at layer 30. Over both tokens and four layers the step's measure runs from 1.15 ± 0.06 to 2.44 ± 0.14.
- **What would settle it:** print the measure net of the stays rows (the data are in the result files), run a second seed, and run `Irandl` at the second operand's token.

**3.2 "A 1 on the output's coordinate at the three answer tokens is nearly enough for an answer of 1, and a 0 there is not enough for an answer of 0" (3076–3077, 3082; 154–156; 1860–1861).** The numbers are right.

- **With an OR in the middle the asymmetry is not the coordinate's.** Every edit on Phi-4 has it in that form: the gate lines as whole states (0.92 against 0.28) and the value coordinate (0.48 of the way against 0.01, lines 2979–2981). In OR>AND every edit towards 1 starts from the prompt with both operands at 0, and every edit towards 0 from a prompt whose untouched input lines say an operand is 1. Only with an AND is it specific to the coordinate: 0.71 against 0.41, where the gate lines give 0.81 and 0.79 and the two tokens' whole states 0.59 and 0.50.
- **The coordinate was held through layer 21 of 40, and the summaries drop the window.** At layer 38 the edited prompts read 0.56, 0.59 and 0.58 of the way at the three tokens, pooled over both directions. The split by direction is not stored. So the runs do not say whether, after a 0 was written, the later layers put the 1 back on the coordinate or the answer is read elsewhere.
- **Settled by** storing the read-offs by direction (the script holds them pair by pair), holding the coordinate to layer 38, and crossing the routes by assignment.

**3.3 "Phi-4's last token takes about two thirds of its code of the output from the gate lines, and up to layer 25 next to none of it by way of the two tokens before it" (3019–3025; 153–154; 1856–1858; 3080; 3154).** This follows from the two runs. Two things are not excluded.

- A staging place inside the gate lines. The swap replaces both lines at all layers. At the newline of the last gate's line the output is partly readable at layers 15 to 17 (my own test: AUC 0.97 to 0.99 on a held-out direction; shares 0.70 to 0.78 with an AND last and 0.88 to 0.95 with an OR last; it never passes). The section lists that line as untested (3084–3085); the summaries do not.
- "Two thirds" is pooled over both directions. Under the same swap the answer goes 0.86 towards 1 and 0.56 towards 0. The read-off by direction is not stored, so this may be the mean of two results, which is referee L's objection to "about half".

Swapping each gate line alone would settle the first.

**3.4 "Not one of timing … from whichever layer they are replaced" (3014–3017).** This follows for the two start layers run (0.443 ± 0.021 from 21, 0.469 ± 0.024 from 12). The short answer's "show … where the rest comes from" (150–151) says more than the section, which ends "I did not find one place".

**3.5 "About half is taken back" (3053–3058).** This follows from the stored values: 1.00, 0.85, 0.73 and 0.63 at layers 18 to 21, 0.48 at layer 25 and 0.45 at layer 38, while the pair's own difference grows to 1.69. It is one window, pooled over both directions.

**3.6 Fixed in advance.** The three runs named as fixed in advance are supported. The value edit's script was written at 09:54:08 with layer 15 and run from 10:53. The output edit's script was written at 10:29:05, before the token states existed (10:52:02), and computes its window at run time ("layers 15 to 21", 11:15:08). The three later conditions were written at 13:40:14, after referee L's report (13:29:18).

## 4. Findings in the code

- **`on_end_dir` is right.** With no project import I recomputed `source_on_end_dir`, `open_den_raw`, `written_raw`, `left_alone` and `cos_end` from `tokens.f16` and the `.npz`, for all four Phi-4 conditions that write the coordinate and for the 14B model's. The largest difference from the stored values is 3e-7. The stored `on_end_dir` is 1.000000 at the last written layer, the per-layer ratio is 1.00 at written layers and 0.00 at tokens before the edited one, and the normalisation (`src/lm_depth2_swap.py` 471–475) is as documented. The edited run's part cannot be recomputed without the model; its code path (421–425) reads the right token and layer.
- **The reruns reproduce.** The four rerun conditions have per-pair logit differences identical to those of commit `1f0bcc1b`.
- **The `only_ans` branch skips a self-check** (`src/lm_depth2_swap.py` 319–350). It skips the gate-line cache and with it "gate lines set to their own saved states". The two rerun processes logged only the 16-bit write-back at the answer tokens (0.0209 on Phi-4, 0.0267 on the 14B model). So line 3545, "Every swap run writes the gate lines of six prompts back onto themselves (0.0000)", is not true of them. There is no consequence, since the reruns equal the first runs.
- **`Irandl` docstring** (`src/lm_depth2_cross.py` 46–48) says "about the square root of the number of layers, in steps". The script's own `carried_steps` gives 2.22 over 15 layers and 4.07 over 31. The README has the right figures.
- **Everything else does what it says:** `input_directions` (`Irand` orthogonal to every edited layer's direction, `Irandl` to its own layer's; same step and signs as `Istep`), `carried_steps`, `--sizes_only`, `raw_part`. `run_all.sh` line 246 now runs (tested on a scratch copy; result identical).

## 5. Minor points

- Ranges over the tabulated layers given without saying so: 2463–2464 (0.98 to 1.04 and 1.00 to 1.07; all layers 0.98 to 1.07 and 1.00 to 1.10); 3022–3023 (0.66 to 0.71; 0.65 at layer 19); 3059–3060 (0.84 to 0.96; 0.83 at layer 29); 2925–2926 (AUC 0.95 and share 0.47 at layer 16).
- 3039–3040 "The four coordinate edits were run a second time": these are three of Phi-4's four and the 14B model's. The last token over layers 12 to 21 was run once. 3552–3553 "each in a new process": there were two processes.
- 3062–3064: the sum compares the two tokens' 0.198 over layers 15 to 21 with an edit that writes them over 12 to 21. By form, the excess is with an AND only (0.217 + 0.124 against 0.559); with an OR the parts add up (0.175 + 0.328 against 0.511).
- 3033–3034 "about three fifths": net of the left-alone part it is 0.59 at the `:` and 0.53 at `answer`.

## 6. What I checked and found right

All of the following is from my own code unless marked.

- **Input edit (2626–2640, 2670–2714):** every measure and standard error, the margins, the leak, both controls' rows, measures and answers, the write-back figures and the per-flip overlap, from the per-flip entries of the five result files. `carried_steps` (1.27, 1, 2.22, 4.07) from my own directions and gaps.
- **Table 2961–2972 and text 2974–3077:** every part of the way, standard error, count, split by gate and direction and per-assignment shift, from the per-pair logit differences; the value edit's shifts and cells from `ld_edit`.
- **Read-offs under edits (2455–2469, 3010–3013, 3019–3060):** equal to the stored arrays; the unedited parts recomputed from the saved states.
- **Phi-4's read-offs (2897–2947):** nothing wrong, from the saved states with my own directions.
- **Summaries (112–159, 1810–1823, 1851–1867, 3264–3278, 3351–3359, 3383–3401, 3549–3554):** the numbers agree with the sections, apart from the points above.
- **"Referee L" and "no referee has read" (3749–3773, 3830–3843):** the counts agree with `verification/referee_L_report.md`, apart from 2.2.
- **Responses (`verification/responses.md` 1528–1685):** each does what it says, apart from 2.2, 3.4 and the number behind minor point 11.

## 7. What I did not check

- Values from edited runs (the ratios, `on_end_dir` numerators, read-offs after the value edit) are as stored; no run was repeated.
- Read-offs split by direction of the edit are not stored.
- I did not execute `src/report_tables.py`; I compared its output in `verification/tables.md` with my numbers for the quantities above, not line by line. I did not run `src/check_readme.py`.
- Unchanged sentences inside the scoped ranges (for example 0.135, the 7B model's 0.87 against 0.88, the chain numbers).
- For when runs were chosen, the only evidence is file times, logs and scripts.

My scripts and their outputs are in `/tmp/claude-0/s/147155282820/scratchpad/referee_M/`: `m_cross.py`, `m_cross2.py`, `m_overlap.py`, `m_swap.py`, `m_gl.py`, `m_onend.py`, `m_carried.py`, `m_read.py`, `m_outpass.py`, `m_outpass2.py`, `m_randsum.py`, `m_dirsum.py`, each with its `.out` file(s).
