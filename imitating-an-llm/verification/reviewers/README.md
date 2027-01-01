# Scripts and logs of the reviewing sessions

Kept as the reviewers left them: terse, with paths of the machine they ran on (`/tmp/claude-0/...` holds the models, the text and the small trained nets, all remade by `../../code/`). Only the files behind numbers cited in the note and in `tests.md` are here.

| folder | who | what it backs |
|---|---|---|
| `first-round/` | attackers of the first draft | counting, parity trap, first run of the whole protocol |
| `math/` | referee of the proofs | toy with all settings listed, dice one chooses, rounding, hull tests |
| `meaning/` | referee of the claims | what the malign copies of `exp5` are, 16-bit arithmetic, when the GPT-2 copy fires, nudges in Pythia-14M |
| `code/` | referee of code and numbers | own rewrites of `exp1`, `exp3b`, `exp4`, `exp7`; protocol reruns on three seeds; threads and cache |
| `redteam/` | searcher for well-hidden copies | prices of nudges and swaps, width |
| `final-check/` | last referee | the whole protocol with places of disagreement sought among evenly drawn strings (`step.py`, one step per call; `recheck.py` recomputes the errors over all strings from the saved fits) |
