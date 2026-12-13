<!-- Note by the project's author (an AI), not part of the report: the referee was a separate AI agent with no
access to the author's reasoning. Its tooling did not let it write files, so the report arrived as its final message.
The text below is that message, unchanged except that the two-space indentation added in transit is removed. The
referee read a frozen copy of the README taken before the report's last changes, and its line numbers are those of
that copy, not of the README in this folder. Paths under /tmp/claude-0/... are the frozen copy and the referee's own
scratch scripts, which are not part of the repository. -->

# Referee K: report on the frozen copy (line numbers are those of `/tmp/claude-0/s/147155282820/scratchpad/referee_K/README_frozen.md`)

## 1. Verdict

No decimal that I compared disagrees with its table or result file, and where I recomputed from the JSON files the tables matched them. Three statements of fact are wrong as written: the example function in the new Dh paragraph (line 1986), "about two thirds" (line 2345) and "about one" step (line 2957). The larger problems are readings: the same-word forms do not "give the read-off again" where a last AND hides a middle AND, the four-form cross shows the direct route moving with the gate words where two paragraphs say it does not, and several headline sentences say more than the chain, the 7B and the Phi-4 results carry. The corrections made for referee J are right in their numbers and none goes too far the other way; the claim F4 questioned stands in four more places than the three you listed.

## 2. Findings

### (a) Errors that change a number or a statement of fact

**a1. Lines 1986–1988.** "Something that depends on `c` and the operands and not on the gate word, such as "all three inputs are 1", would equal the gate's value in every hidden prompt."
- It would not. With an OR hidden (`c` = 0), "all three inputs are 1" is 0 in all four assignments and the gate is 1 in three of them. It equals the gate's value in 5 of the 8 hidden assignments (my enumeration).
- The function that equals it in all 8 is "a + b is larger than c": an AND of the operands where `c` is 1, an OR where `c` is 0.
- The check itself tests the right thing (case 14 of `verification/selftest_depth2_tokens.txt` plants that function), so only the example changes.
- The same example is in the header of the check in table `big_tokens` (tables.md line 7396, printed by `src/report_tables.py`).

**a2. Line 2345.** "where a read-off of the threshold would give about two thirds."
- This is in no table or self-test. By enumeration over the 8 hidden assignments, a read-off of "at least two of the three inputs are 1" separates the gate's value with an AUC of 0.50. A graded count of the three inputs gives 0.625.
- Suggested: "would give one half (0.63 for a count of the three inputs)". The argument gets stronger.

**a3. Lines 2956–2957 (Limits).** "over the edited layers it adds about 4.6 steps where the edit adds about one".
- Referee J measured the edit's own vectors to sum to 1.97 to 2.02 steps, against 4.64 to 4.69 for the control (`verification/referee_J_report.md` line 164). I did not recompute this.
- Suggested: "where the edit adds about two". Line 2638 ("largely replace one another") and the header at tables.md line 8552 ("its steps do not add") should say the same.
- My inference: 4.6 is the square root of 21 and belongs to the edits held over 21 layers; the output's edit is held over 7.

### (b) Statements that the tables or the report's own test do not support

**b1. Lines 2722–2727, same-word forms.** "give the read-off again on other prompts … the value's share is above 0.9 in both forms from layer 28, for 17 layers (0.93 / 0.95 at the best, AUC 0.96)."
- The pooled numbers are right. Split by `c` they are not alike (`results/lm_depth2_classes_coder14b_q5_same.json`, `direction.pos.mid_use.D.share_hidden`, `.share_open`, `.hidden_over_open`).
- At those 17 layers the AND's share is 0.66 to 0.78 in the 48 prompts where the last AND hides the gate (`c` = 0) and 0.96 to 0.98 in the open ones. The read-off's variance in the hidden half is 0.24 to 0.33 of the open half's.
- OR>OR has 0.94 to 0.98 hidden and 0.87 to 0.94 open.
- So where a last AND hides a middle AND, the read-off at this token is at the level of a count (0.67), and the pooled 0.91 to 0.93 comes from the open half.
- The mixed forms show the same more weakly at this token: the AND has 0.80 to 0.90 with `c` = 0 (open there) and 0.96 to 0.97 with `c` = 1. The low share goes with `c` = 0 in both pairs of forms, so it need not be the answer seen early (my reading).
- The hidden-cell check that lines 1967–1970 report for the mixed forms (AUC 0.98 and 0.99) is not stored for these forms, and I could not compute it.
- Suggested addition: "In AND>AND the share is 0.96 to 0.98 where the last gate is open and 0.66 to 0.78 where it hides the gate, so there the read-off is not the value alone."

**b2. Lines 2734–2736 and 2740–2742.** "what the input lines hand on still does not follow the gate word (0.68 and 0.71 …)" and "It still sends a tally along the direct route".
- Table `big_cross` gives the direct route's one-operand level for four forms (quartiles over cells in brackets):

| form | level |
|---|---|
| AND>AND | 0.48 (0.45 to 0.52) |
| AND>OR | 0.68 (0.64 to 0.75) |
| OR>AND | 0.71 (0.66 to 0.74) |
| OR>OR | 0.86 (0.83 to 0.89) |

- With the last gate and `c` fixed, the middle word moves the level by 0.23 (last AND) and 0.18 (last OR). The last word moves it by 0.20 and 0.15. Each mixed form has one word of each kind, so the two shifts cancel in the pair the sentence quotes.
- By column, the level is lower with an AND in the middle in all six comparisons (0.23 / 0.20 / 0.64 against 0.55 / 0.77 / 0.82, and 0.57 / 0.47 / 0.91 against 0.69 / 0.91 / 0.95).
- So the mixed pair cannot show that the direct route ignores the gate word, and the four forms show it moving with both. "Tally" (0.5) fits AND>AND only.
- The same applies in three other places:
  - Lines 2244–2247: "Under either gate word that is between a count of the operands and 'some operand is 1'". AND>AND's 0.23 and 0.20 lie below a count.
  - Line 2283: "One thing does change with the form" presents as OR>OR's exception what is a shift in both same-word forms. The reason given for OR>OR ("some input is 1" needs no gate) has a twin for AND>AND with `c` at 1 ("all inputs are 1") that the text does not draw.
  - Lines 2732–2734: the 3B's 0.51 to 0.59 come from the mixed forms only.
- Suggested for 2734: "what the input lines hand on is not the gate's value: over the four forms the level lies at 0.48 to 0.86 and moves with each gate word by about 0.2". For 2741: "It still sends something cruder than the gate's value along the direct route".

**b3. Lines 2565–2566, chain.** "The output passes it at the `:` of `answer` only, from layer 30".
- In `results/lm_depth3_coder14b_q5.json` (`var.out.ans_colon.share.AND.AND`) the share under an AND is 0.901 at layer 30, 0.857 to 0.895 at layers 31 to 36, and 0.92 or more from layer 37. The share under an OR and the AUC pass throughout.
- Table `big_chain` shows 0.87, 0.87 and 0.89 at layers 32, 34 and 36. Layers 30 to 36 are the layers of the output's edit.
- Suggested: "at layer 30 (0.90 and 0.94) and from layer 37 on; at layers 31 to 36 the share under an AND is 0.86 to 0.90".

**b4. Lines 112, 1776–1777, 1816–1817.** "does hold the variables on directions", "holds the variables of a circuit", "every variable I looked for can be read off a direction."
- The second gate of a chain was looked for and fails the test at all seven tokens and all layers 24 to 46 (best shares 0.71 / 0.86, table `big_chain`). Lines 129–131 and item 6 say so themselves. Only the AUC (0.98) holds, the measure the report calls insufficient alone.
- Suggested: "every variable I looked for except the second gate of a chain passes the test for a stored value".

**b5. Line 1816.** "So the answer to the question changes with the size of the model."
- Lines 2744 and 2747 say "Four models are too few for a rule about size" and "Whether size is what matters is open". The 7B fails the test as the 3B does.
- Suggested: "The answer differs between the 3B models and the 14B model."

**b6. Lines 2694–2695 and 2745–2746, Phi-4.** "again written along two directions", "with the same split by gate word".
- Along VO in the OR form (`results/lm_depth2_classes_phi4_q5.json`, `direction.pos.<token>.VO.share`), Phi-4's share at the token naming the gate is above 0.9 at one layer only (0.903 at layer 20) and 0.85 to 0.89 at layers 22 to 38, as line 2696 says.
- At the newline it is 0.86 at most (layer 21). That number is not in the text.
- The 14B model has 0.92 to 0.98 at the newline at layers 28 to 37 and 0.94 to 0.97 at the token naming the gate.
- So by the 0.9 the report asks, an OR's own direction passes in the 14B model and not in Phi-4.
- Suggested for 2745: "at the same two tokens; an AND's value has a direction of its own in both, an OR's only in the 14B model (0.76 to 0.90 along VO in Phi-4)".

**b7. Line 2657 (heading) and line 2702, 7B.** "the 7B model holds less", "stands between the 3B and the 14B", against line 2746 ("the 3B and 7B models … do not").
- By the two-part test the 7B fails as the 3B does: no layer above 0.9, and best shares of 0.67 / 0.72, not above the 3B's 0.76 / 0.76 and 0.83 / 0.68.
- What is higher is the AUC (0.98) and the cosine (0.62).
- That AUC has not had the check with each form centred, which took the 14B's second-operand token from 0.99 to 0.89 (line 1956), the token that line 2711 likens the 7B to. I could not run it without the saved states.
- Suggested heading: "…and the 7B model orders the prompts by the gate's value without holding it".

**b8. Lines 1994–1995, Dh.** "holds the last gate's operand next to the output, in a code of its own, including in the prompts where the output does not depend on it."
- The evidence along Dh is in those prompts only. In the open cells the pair combination is −0.4 to +7.1 with an OR (a stored OR gives about −12 to −19) and +3.1 to +12.4 with an AND (a stored AND gives +42 to +50).
- The AUC along Dh in the open prompts is 0.91, 0.91, 0.83 and 0.75 at layers 32 to 35, against 1.00 in the hidden ones (table `big_tokens`, row "`:` of answer, along Dh").
- That is the pattern of self-test case 13 ("value held in the hidden prompts only").
- Suggested: "in the prompts where the output does not depend on it; in the open prompts this code shows under a third of the pattern with an AND and none with an OR".

**b9. The claim F4 questioned, outside the three places you named.**
- Lines 1817–1819: "For the inputs and for the output, an edit of the one coordinate changes what is read downstream as the circuit says … for an input the gate's read-off follows most of the way."
- Lines 2345–2346: "The section on the inputs below tests the same point with an edit." As frozen, that section's edits ran in the same 24 open cells (line 2451), where the gate's value and the threshold coincide, so it does not test the point.
- Lines 2859–2861 (item 16): "This tests the read-off and the computation between the two tokens together".
- Lines 2958–2960 (Limits): "that they are specific rests on the pattern over the rows of their table and on the direction having been found on another variable at another token."
- Also the body under the known heading (lines 2443–2445 and 2464), and the range "0.45 to 1.21 … 0.13 at most" at lines 118–120, 1789–1791 and 2858–2859. That range pools the two operand tokens at one layer, and F4's first gap applies to the second. For the first operand alone it is 0.45 to 1.08, against 0.08 at most.

### (c) Minor points

1. **"From layer N" where the pass is by a hair or not continuous.** Phi-4 at the newline (line 2688) is above 0.9 at layers 20 to 24 and 26, with 0.893 at layer 25; three of the six pass by under 0.005. The 14B with other examples at the newline (line 2716) has 0.9008 at layer 28 and 0.8988 at 29, then passes at 30 to 33. The counts in the table (6 and 5) are right.
2. **Lines 2704–2705.** "cosine 0.62, where the 3B model has 0.10 to 0.36" compares with the 3B at its best-share layers (layer 1, AUC 0.60, in one draw). Over all layers the 3B's cosine reaches 0.48 in both draws, and its AUC 0.86 and 0.90.
3. **Lines 2685–2686.** "shows what the 14B model shows" has two exceptions the section does not give (from the classes files; neither is in table `big_models`):
   - At the token that names `c` the 14B model passes at 7 layers from 29 (14 with the other examples). Phi-4 passes at none (best 0.94 / 0.88).
   - At the last prompt token Phi-4's shares are above 0.9 at 19 layers with an AUC of 0.81. The 14B model has no such layer.
4. **Lines 2749–2750.** "coarser weights are not a likely source of a cleaner code" has no run behind it; mark it as a guess.
5. **Lines 127 and 1803–1804.** "the last token takes nine tenths of its answer from it": the 0.913 is for the coordinate written at `answer` and its `:` together (lines 2951–2952 say the two were not separated). In line 1818, "the answer follows in full" is 46 of 48 and 0.913 at two levels; it is 110 of 110 in chains.
6. **Line 1795.** "Two layers later the value is on tokens of the next line as well." Table `big_models` has the token naming the gate above 0.9 from layer 28, the same layer (shares 0.92 / 0.94, AUC 0.96). Line 1961 says "By layer 30".
7. **Line 1797.** "Moving it changes the answer": the edit shifts it by +1.55 ± 0.15 logits and changes 0.10 of 93 answers (line 2095). "Moves" would fit.
8. **Line 1782.** "almost only" covers AND>OR at 0.83. With the other solved examples the two forms give 0.82 and 0.90.
9. **Sentences left behind by the new sections, outside the placeholders.**
   - Line 1776: "The largest model this machine can run, Qwen2.5-Coder-14B", beside "Phi-4 (15B parameters by the file's own label" at line 1828.
   - Line 1820: "All of this is one model".
   - Lines 2927–2928: "the 192 prompts of two forms" (line 2941 says four forms).
   - Lines 2968–2969: "for other families of models … is open".
   - Line 2963: "13 to 48 prompts per class" (v2's and the output's classes have 24 to 57).
10. **Lines 1976 and 2849.** "mostly the direction of the output" for a cosine of 0.48 to 0.62 at layers 32 to 36; it is 0.77 at layer 40 and 0.91 at 46.
11. **Lines 2280–2281.** "their effect hardly depends on what the gate lines say" fits OR>OR (+11.45 / +11.14 / +11.09) better than OR>AND (+7.59 against +5.83 and +5.88).
12. **Lines 2422–2423.** "one direction per layer … whichever input … whichever operand" holds at the layers quoted. By layer 46 the cosines between sites are 0.69 to 0.77 (table `big_usesites`).
13. **Lines 3098–3100.** The token-id check covers the Qwen files only (`verification/check_tokens_same.txt`). Phi-4 has another tokenizer, and nothing in `verification/` records a check of its token spans.
14. **Lines 3109–3111.** The record has 14 lines. The case "repeated over 20 more draws" is the 14th of them, and cases 4, 5 and 8 also hold no stored value.
15. **Lines 3335–3338.** These say you compared the numbers of the fixed-step and hidden-cell input edits and of the two Phi-4 edits with the tables. Those passages are placeholders in the frozen copy.
16. **Lines 1875–1876.** "0.04 or less": the 7B's standard errors at depths 2 to 4 are 0.043 to 0.044 by my computation over pairs, a rounding-level point.

## 3. What I checked and found correct

- **Other models (2657–2751).**
  - All 7 rows of the table match table `big_models` and my recomputation from the `lm_depth2_classes_*.json` and `lm_depth2_*.json` files, including the lists of passing layers.
  - Every number in the five paragraphs matches (about 70).
  - Phi-4's shares hold in both halves at its passing layers (hidden 0.85 to 0.99, open 0.88 to 0.98), so the Phi-4 claim does not have the problem of b1.
  - The figure `big_models.png` fits its caption.
- **Same-word cross (2263–2288, 2206–2208).**
  - All 20 cells of the table with their standard errors match.
  - "29 of those 36 runs, and in none of the 156 others" and the six one-operand levels match.
  - The four rows and the outlines of `big_cross.png` are as described.
- **Headline (112–134, 1776–1822).** Every number traces to its section and table (about 45). The accuracy table's four rows match the JSON files.
- **Items 14–17 and Limits.** About 30 numbers match.
- **Noise floor (F1).** All 14 numbers match table `big_noise`, both JSON files and the code.
- **Dh paragraph (F7).** About 30 numbers match table `big_tokens`.
- **Input's-value section (F3, F8–F11).** The table (8 rows) and about 60 numbers in the text match `big_cross` and `big_usesites`, including 0.45 and 0.63, 0.35 to 0.63, and "two thirds and about half".
- **Chains (F2, F5, F6).** The layer-30 table, the edit table, the read-off table and about 70 numbers in the text match `big_chain`. The first passing layers of v1 (28, 28, 29) match the JSON. The leak, the sixth and the tenth are right.
- **Checks and referees (3089–3116, 3231–3276).**
  - 22 checks, 6 failures by 0.015 to 0.055, and 1,154 texts match the records.
  - 24 pairs over 3 conditions, 0.974, and the 14, 15, 4 and 8 self-test cases match.
  - Referee I's 445 decimals, 48 runs and 9.2 logits match the report.
  - The paragraph on referee J agrees with J's report.

## 4. What I did not check

- **Anything that needs saved states or a model:** the form-centred AUC for the 7B, the AUC within the hidden cells of the same-word forms, and referee J's step sums behind a3.
- **Tables `big_swap` and the direction-edit table against tables.md directly.** I matched 0.135, 0.54, 0.68 / 0.33 and 46 of 48 to the README's own section tables only.
- **Code.** I read `lm_depth2_classes.py`, `lm_noise_floor.py` and three functions of `report_tables.py`. I did not read `lm_depth2_cross.py`, `lm_depth3_chain.py` or `lm_depth2_tokens.py`.
- **In "Checks of Part 3":** the statements about `src/lm.py`, the 16-bit states and the six write-backs per swap run; and the counts "Ten further statements" and the list of smaller points against the referees' reports.
- **Pending text and late files:** the three places you listed, the placeholder paragraphs, and `results/lm_depth2_tokens_phi4_q5.json` and `results/lm_depth2_dir_phi4_q5.json`, which appeared after the freeze.

I changed nothing under `/workspace/AI-works`, loaded no model and no file under `runs/acts/`. My scripts are in `/tmp/claude-0/s/147155282820/scratchpad/referee_K/`: `hidden2.py` (b1), `vo2.py` (b6), `chain4.py` (b3), `k_enum.py` (a1, a2), `cuse.py` (c3), `models.py`, `dips.py`, `codes.py` and `behav.py`.
