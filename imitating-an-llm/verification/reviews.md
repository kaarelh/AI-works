# Reviews

All reviewers were separate Claude sessions told to attack the text. No person has checked anything.

## Round 1, on `claim-draft1.md` (two attackers, two literature searches, three independent designs)

What was wrong in draft 1, and what changed:

| finding | what happened to it |
|---|---|
| "Nothing is left for a prior to decide" holds only with unlimited digits. At any fixed precision, a T with a part to spare has malign copies of the same size. Built in tiny nets (error 1e-7 on ordinary strings, 1 at the trigger) and in GPT-2 small. | Became the centre of the note: Proposition 7, beliefs 3 and 4 |
| Theorem 1 of the draft was about vectors, not token strings | `token-theorem.md`; blends in Theorem 5 |
| It counted questions, while the protocol counted numbers | The count is now Theorem 4, and a lower limit |
| The "no room" theorem is empty once answers are rounded | Dropped |
| The optimal-design theorem assumed independent noise, and small changes of the weights | First dropped, back as Theorem 6 with both conditions stated |
| "No smaller net fits" was assumed about T | The protocol now keeps all settings of the public size, so T is always a survivor and nothing is assumed |
| With sampled text, the cost grows with the length of the runs | Theorem 9 |
| The first theorem and the protocol's loop are known | Credited in section 9 |

The three designs were made without seeing the draft. All three arrived at: ask for numbers; keep every model that fits; before release, go through all contexts by computation and ask where survivors disagree. The note takes Theorem 5 and the phrase "no off switch" from one of them, the first form of Theorem 9 from another, and `text-fallback.md` from the third.

## Round 2, on the third draft of the note (five reviewers: proofs, red team, meaning, code and numbers, fresh reader)

| finding | what happened to it |
|---|---|
| **The best malign copies in the small text model are not swaps.** They nudge all weights a little: with T's own values back in every neuron, the malign answer stays. The draft said a swap is about the best one can do. | Section 4 now has two ways to hide, and belief 4 is about a third |
| "If T isn't of the form F, step 2 ends up empty, a loud failure" is false when T differs on rare contexts only. In a toy, 143 of 150 such cases were released silently. | Section 3, "What is taken on trust" |
| Theorem 3 of the draft (no off switch) needs exact real arithmetic. In 32-bit arithmetic a detector in GPT-2 small is silent bit for bit. | Said at Theorem 5 |
| The loop always ends, smooth or not. Hidden copies cost one question each, so only very many matter. | Lemma 3, Theorem 4 |
| Rounding hardly protects a malign copy; noise does | Section 5 |
| Hidden dice cost n times K, not only n | Theorem 9. The proof combines two reviewers' |
| The GPT-2 copy fires on most sentences with " bicycle", and its output weights are far longer than any in GPT-2 | Said in section 5 and `tests.md` |
| In 16-bit arithmetic ordinary text never shows that copy. Random strings do. | Section 5 |
| The same weights give other last digits with another number of threads or with a cache | Section 5, belief 2 |
| In the test of the whole protocol, 6 of the 56 questions did contain the trigger, because the survivors disagree there | `tests.md`, with two more seeds and a run where the trigger was forbidden |
| "12 questions, too few" was not too few by the count: a wrong setting fits all 12 answers to 4e-6 | `tests.md`, as a warning |
| Two literature claims were too broad | Corrected in section 9, after opening the four papers |
| Red team: nudges hide 10 to 500 times better than swaps in small nets. Asking at the worst places cures it, more random questions don't. | Section 4(a), section 7 |
| Red team: very wide nets have spare parts that cost next to nothing (2e-11 at 64 neurons for a state of size 4), and a malign swap was built there | Section 4(b), section 7, lower odds that the check passes for every string |
| A second check, among the smallest survivors only | Step 6 of the protocol |
| The draft hid its catch until section 4, and contradicted itself in seven places | Rewritten from the reader's trial version |
| Odds too high: the five reviewers gave 80, 82, 83, 85 and 88% for the first row, where the draft had 90%, and 35 to 60% for the second, where it had 65% | Now 85% and 50%, and the last rows were cut a lot |


Scripts and logs of the tests cited: `reviewers/`. They are kept as the reviewers left them, with paths of the machine they ran on.

## Round 3, on the final text (one referee: proofs line by line, numbers against the logs)

The core proofs held. What changed:

| finding | what happened to it |
|---|---|
| A nudge may show only as 1/√(R·p) on a single number, p the numbers per question, not 1/√R. For 10¹² weights that is 3e-12, not 1e-6. | Sections 4 and 8, `proofs.md`. The odds stay: the count of numbers makes up for it (Theorem 6) |
| In the test of the whole protocol 700 of the 2,200 candidate strings held the trigger, which wasn't said | Rerun by the referee with evenly drawn candidates. It still finds the trigger (5, 8, 8 of 32 questions; 2 by chance). I recomputed the errors from the saved fits |
| The n·K bound is for a class made on purpose, not for LLM weights | Said wherever it is used |
| `text-fallback.md` needs a T whose replies repeat | Said |
| Theorem 4 needed a sharper a(w'); Theorem 6 whole numbers of questions; Proposition 7 large weights | Added |
| Digits with chosen dice: 3.3·(2d + log₁₀(1/p)), not 3.3·(d + log₁₀(1/p)) | Corrected, and the proof of K + 2m added |
| Several numbers in the summary tables didn't match `tests.md` or had no log | Corrected or marked |
