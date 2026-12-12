# Publishing this folder to `main` (not done)

This folder is on its working branch `claude/wizardly-hamilton-3ad08h` only. The session that made it was
not permitted to push to `main`. The steps are those of the repository's `CLAUDE.md`, with `scratch/` as
the one path that stays on the working branch (`runs/` is ignored by this folder's `.gitignore`):

```
git fetch origin main && git checkout -B main origin/main
git rm -r -q --ignore-unmatch single-pass-circuits
git checkout claude/wizardly-hamilton-3ad08h -- single-pass-circuits
git rm -r -q -f single-pass-circuits/scratch
# add the two rows below, then: git add README.md CLAUDE.md
git commit -m "single-pass-circuits: publish the report, with code, results and referee records"
git push origin main
git checkout claude/wizardly-hamilton-3ad08h
```

The `-f` is needed on a first publish, because the files of `scratch/` are then newly staged and git
refuses to remove them without it. The result is 192 files in the folder and one new line in each of
the two root files.

Row for the table of the root `README.md` (I had put it after the row of `compression-generalization/`):

```
| [`single-pass-circuits/`](single-pass-circuits/) | *How a transformer holds the variables of a circuit it evaluates in one forward pass*: interpretability experiments by Claude. A model reads a Boolean circuit as text, one variable per line, and has to give the last variable's value as its next token. Three training runs of a small transformer all hold an input's value at every token that names the input as an operand. One of the three holds gate values the same way, along one direction per layer, and an edit along that direction changes the gate that reads the token, and the output, as the circuit says; each such token holds its own copy, so one edit is do(edge). The other two runs store gate values elsewhere or nowhere. In a pretrained 3B language model the answer to one gate is built from directions that belong to an operand's role in the gate and not to the named variable; edits along them reproduce 0.40 to 0.65 of what really flipping the operand does for AND, OR and XOR. At two levels its answer is close to a weighted count of the inputs, and no token was found that holds the middle gate's value. A second language model agrees on the route and on the role directions. Checked by the AI that wrote it and by eight AI referees, not by a human. | [report](single-pass-circuits/README.md) |
```

Row for the table of working branches in `CLAUDE.md` (after its last row):

```
| `single-pass-circuits/` | `claude/wizardly-hamilton-3ad08h` |
```
