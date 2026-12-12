# Verification record

This is how the drafts behind the first two notes were reviewed. All agents ran on Claude Fable 5 (`claude-fable-5`), in two workflows that ended on 24 and 25 August 2026 (UTC). No human checked any of it. The notes are the versions repaired after the reviews. Note 3 had no review round.

The records were recovered on 11 December 2026 from the session's saved workflow journals. The rounds' own labels can mislead: round 1 numbers its *claims* C1 to C7, and round 2 numbers its *guarantees* G1 to G4. Neither is the note labels C1 to C3.

## Round 1 (note 1)

A workflow of nine agents.

1. **Sweep.** Five agents each searched one part of the literature: testing of experts; conformal prediction; delegation, PAC verification and debate; betting, e-processes and MDL; grue and Occam bounds. A sixth carried the theorems of two earlier reports (RI and RII, published in [`model-wise-thinking/`](../../model-wise-thinking/)) over to sequence prediction.
2. **Claim sheet.** From the six reports Claude drafted an answer in seven claims: [`round-1-claim-sheet.md`](round-1-claim-sheet.md).
3. **Verify.** Three agents received the claim sheet and the reports:
   * a *mathematical verifier*, told to check the mathematics of every claim;
   * an *attack verifier*, told to break each proposed protocol;
   * a *citation verifier*, told to check every attribution against the sources, with web access.

   Their verdicts are in [`round-1-verdicts.md`](round-1-verdicts.md).

| claim of the sheet | mathematical verifier | attack verifier | in note 1 |
|---|---|---|---|
| C1 evidence ceiling | SOUND-WITH-FIXES | SOUND-WITH-FIXES | §2.1; the odds bound of the sheet was false and was replaced (patch every consistent program, not only the best) |
| C2 certificate asymmetry | SOUND | SOUND | §2.3 |
| C3 conformal, commit then calibrate | SOUND-WITH-FIXES | SOUND-WITH-FIXES | §3.2; "a hostile score only inflates the set" was false |
| C4 check the computation | SOUND | SOUND-WITH-FIXES | §3.1; conditions on who owns the encoding and who picks the claims were added |
| C5 betting | SOUND-WITH-FIXES | SOUND-WITH-FIXES | §3.3; two slogans of the sheet were false (a lifetime count of foolings; one bit per exception) |
| C6 minimality licensing | SOUND | SOUND-WITH-FIXES | §3.4; scope limits added |
| C7 justification by a law | SOUND-WITH-FIXES | SOUND-WITH-FIXES | §3.2; conditions added (exchangeable positions; the bound covers the law's cell, not the revealed point) |

The citation verifier checked 19 items: 16 SOUND and 3 SOUND-WITH-FIXES (the constants of Blumer–Ehrenfeucht–Haussler–Warmuth are quoted from Kearns and Vazirani; the wording of an erratum to the prover-estimator debate paper; the convention of a constant in the betting claims). It also confirmed that Rathmanner and Hutter's paper does not discuss grue, to which the claim sheet had attributed the pricing of grue by code length. The replacement attribution, to Solomonoff's 1996 paper, rests on the sweep report.

## Round 2 (note 2)

A workflow of three agents on Claude's draft of the exhibited-posterior protocol, [`round-2-draft.md`](round-2-draft.md):

* an *attacker*, told to play a malicious coalition of polynomial-time provers with excellent model search and no enumeration;
* a *mathematical verifier*, told to check the guarantees G1 to G4 line by line. It wrote and ran [`code/verify_exhibited_posterior.py`](../code/verify_exhibited_posterior.py);
* a *prior-art scout*, with web access.

Their verdicts are in [`round-2-verdicts.md`](round-2-verdicts.md).

| item of the draft | attacker | mathematical verifier | in note 2 |
|---|---|---|---|
| G1 the pool is as good as the best submitted model | SOUND-WITH-FIXES | BROKEN | false with raw weights (13.03 bits against 10); repaired by entry scaling (G1′) |
| G2 the verifier adds the exceptions itself | SOUND-WITH-FIXES | SOUND-WITH-FIXES | exact only in the closed form of §2.3; the one-pass version misses the constant (4097 against 4095) |
| G3 soundness of a licensed claim | BROKEN | SOUND-WITH-FIXES | restated as a dichotomy under the assumption ledger (G3′) |
| G4 lower bounds on true mass | BROKEN (as a two-sided bridge) | SOUND-WITH-FIXES (lower-bound half), BROKEN (bridge half) | one-sided only (G4′) |
| structure: closure, wealth accounting, verifier cost | SOUND-WITH-FIXES | SOUND-WITH-FIXES | closure moved to claim time; slashed stakes burned |
| fit to the prover model and incentives | UNVERIFIABLE | not asked | stated as assumption (α) and open problem (i) |

The prior-art scout returned 11 verdicts: 4 SOUND, 5 SOUND-WITH-FIXES and 2 UNVERIFIABLE. It found no published mechanism that combines the protocol's parts, and listed the nearest ones (note 2 §4).

## What was not done

* **No second round on the repairs.** The repaired statements of notes 1 and 2 come from the verifiers' own fixes. Nobody attacked the repaired versions.
* **No review of note 3.** Its statements marked [N] have been checked by nobody but their author.
* **Citations left unverified** are listed in note 1 §8 and note 2 §6. They include the original text of Sandroni's 2003 paper, which was read only through three later renderings.
* **The corrections of 11 December 2026** (the dated updates at the end of each note) were made by Claude Fable 5.2 while publishing, by reading the notes against later notes in the thread. One AI agent (also Fable 5.2) then read them, and the two READMEs of this folder, against the notes and this record. It found the verdict counts and tables correct and three errors in the new text, which were corrected. No second agent and no human checked the result.

## Files

* [`review-record.json`](review-record.json): the structured output of the review agents of both rounds, with the two drafts they were given. The four markdown files render it.
* **Not published:** the six sweep reports of round 1 (about 200,000 characters). The citation verifier's verdicts check the attributions taken from them.
* **Paths were rewritten.** `vault/` is Hänni's notes folder, `scratch/` is the session's temporary folder, and `code/` is this project's [`code/`](../code/). The reports named under `vault/` are RI, RII and a note on Occam learning under adversarial orderings. RI and RII are published in [`model-wise-thinking/`](../../model-wise-thinking/).
* The agents' text is otherwise unedited. Markdown characters that GitHub would read as formatting were escaped in the four markdown files; `review-record.json` has the text as returned.
