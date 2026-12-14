#!/bin/bash
# Part 4, after the seventeenth review (referee Q): three controls for the chat runs, stored in a file of their own so
# that the reviewed result file stays as it is.  Waits for queue 8 (first argument: its process id), since one large
# model fits in memory at a time.
cd "$(dirname "$0")/.."
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=4 MKL_NUM_THREADS=1
M=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
A=runs/acts/coder14b_q5_depth2.npz
S=runs/acts/coder14b_q5_chat
C=results/lm_chat_controls_coder14b_q5.json
CH="python -u src/lm_chat_report.py --model $M --acts $A --states $S --threads 4"
while kill -0 "$1" 2>/dev/null; do sleep 15; done
date -u; echo "queue 8 ended"
# 0. the changed script gives the stored random-change runs again (4 runs, compared with the main result file)
rm -f runs/logs/chat_controls_check.json
$CH --stage run --limit 4 --conds none,noise --questions value,detect --out runs/logs/chat_controls_check.json > runs/logs/chat_controls_check.log 2>&1
python - <<'PY'
import json
a = json.load(open("runs/logs/chat_controls_check.json")); b = json.load(open("results/lm_chat_report_coder14b_q5.json"))
assert a["directed"] == b["directed"][:4]
d = max(abs(a["runs"][c][k][q][key] - b["runs"][c][k][q][key]) for c in ("none", "noise") for k in range(4)
        for q, key in (("first", "digit"), ("value", "digit"), ("detect", "yesno")))
print(f"check: 4 runs of none and noise against the stored ones, largest difference {d:.4f}")
assert d < 0.01
PY
date -u; echo "check done"
# 1. positive control for the yes-or-no reply: the random change of var4's line at 4 and 16 times the flip's length
$CH --stage run --conds noise4,noise16 --questions value,detect,where --out $C > runs/logs/chat_controls.log 2>&1
date -u; echo "larger random changes done"
# 2. no edit, the other digit in the transcript: what a mismatch with the model's own answer does to the replies about an edit
$CH --stage run --conds swapdigit --questions detect,where --out $C >> runs/logs/chat_controls.log 2>&1
date -u; echo "other digit in the transcript done"
# 3. the unedited replies of the prompts that `same` takes its states from
$CH --stage run --conds srcnone --questions value,told --out $C >> runs/logs/chat_controls.log 2>&1
date -u; echo "queue 9 done"
