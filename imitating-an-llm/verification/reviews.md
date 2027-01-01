# Reviews

All reviewers were separate Claude sessions told to attack the text. No person has checked anything.

## Round 1, on `claim-draft1.md` (two attackers, two literature searches, three independent designs)

What was wrong in draft 1, and what changed:

| finding | what happened to it |
|---|---|
| "Nothing is left for a prior to decide" holds only with unlimited digits. At any fixed precision, a T with a part to spare has malign copies of the same size. Built in tiny nets (error 1e-7 on ordinary strings, 1 at the trigger) and in GPT-2 small. | Became the centre of the note: Proposition 5, hiding price, beliefs 3 and 4 |
| Theorem 1 of the draft was about vectors, not token strings | `token-theorem.md`; blends in Theorem 3 |
| It counted questions, while the protocol counted numbers | The count is now Theorem 4. "R/p is enough" is stated only as what small tests show |
| The "no room" theorem is empty once answers are rounded | Dropped |
| The optimal-design theorem assumed independent noise, and small changes of the weights | Dropped |
| "No smaller net fits" was assumed about T | The protocol now keeps all settings of the public size, so T is always a survivor and nothing is assumed. The number of spare parts is reported |
| With sampled text, the cost grows with the length of the runs | Stated as Theorem 7 |
| The first theorem and the protocol's loop are known | Credited in section 9 |

The three designs were made without seeing the draft. All three arrived at: ask for numbers; keep every model that fits; before release, go through all contexts by computation and ask where survivors disagree. The note takes Theorem 3 and the phrase "no off switch" from one of them, Theorem 7 from another, and `text-fallback.md` from the third.
