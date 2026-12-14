#!/bin/bash
# Part 4 runs on the 14B model, in the order they are wanted.  One large model fits in memory at a time, so the runs
# wait for each other.  The first argument is the process id of the main write-in run: it is left to finish its sixth
# condition (the count vector) and stopped there; what is still wanted of its list is run by this queue.
cd "$(dirname "$0")/.."
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=4 MKL_NUM_THREADS=1
M=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
A=runs/acts/coder14b_q5_depth2.npz
T=runs/acts/coder14b_q5_tokens
S=runs/acts/coder14b_q5_chat
W=results/lm_depth2_write_coder14b_q5.json
R=results/lm_chat_report_coder14b_q5.json
while kill -0 "$1" 2>/dev/null && [ "$(grep -c '^   (' runs/logs/write_three.log)" -lt 6 ]; do sleep 10; done
if kill -0 "$1" 2>/dev/null; then kill "$1"; while kill -0 "$1" 2>/dev/null; do sleep 2; done; fi
date -u; echo "main write-in run stopped after $(grep -c '^   (' runs/logs/write_three.log) conditions"
# the gate word's own vector (difference in differences across the gate word), the other word's, and the other
# form's value vector, on every move of the open cells
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --out $W \
    --conds 'dd@three:26,xdd@three:26,xval@three:26' > runs/logs/write_three_b.log 2>&1
date -u; echo "difference-in-differences write-ins done"
# the chat format: a look at the replies, then the unedited states of the two gate lines of every prompt
python src/lm_chat_report.py --model $M --acts $A --states $S --stage peek --limit 4 --gen_tokens 60 --out $R > runs/logs/chat_peek.log 2>&1
python src/lm_chat_report.py --model $M --acts $A --states $S --stage states --out $R > runs/logs/chat_states.log 2>&1
date -u; tail -n 1 runs/logs/chat_states.log
# go on with the chat runs only if the model answers the circuits in this format
if python - <<'PY'
import json, numpy as np, sys
r = json.load(open("results/lm_chat_report_coder14b_q5.json"))
f = np.array([x["digit"] for x in r["first_turn"]]); t = np.array(r["truth"])
acc = float(np.mean((f > 0) == (t == 1))); p = float(np.mean([x["p_digit"] for x in r["first_turn"]]))
print(f"chat format: accuracy {acc:.3f}, probability on the two digits {p:.3f}")
sys.exit(0 if acc >= 0.9 and p >= 0.5 else 1)
PY
then
    # a check on 12 runs: the middle line set to its own stored states must leave the replies where they are
    python src/lm_chat_report.py --model $M --acts $A --states $S --stage run --limit 12 --conds none,self --questions value,detect \
        --out runs/logs/chat_selfcheck.json > runs/logs/chat_selfcheck.log 2>&1
    date -u; tail -n 2 runs/logs/chat_selfcheck.log
    python src/lm_chat_report.py --model $M --acts $A --states $S --stage run --conds none,flip,flip5,noise,same \
        --questions value,told,detect,where --out $R > runs/logs/chat_run.log 2>&1
    date -u; echo "chat run done"
    python src/lm_chat_report.py --model $M --acts $A --states $S --stage write --conds none,flip --gen_pairs 8 --gen_tokens 60 \
        --out $R > runs/logs/chat_write.log 2>&1
    date -u; echo "chat free text done"
else
    echo "chat format not good enough: the chat runs are skipped"
fi
# write-ins on the pairs: doses along the line between two real states, twice the context-free vectors, the sources
# with the other gate word and the other value of c, and all tokens of the two gate lines
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --moves pairs --out $W \
    --conds 'own*0.25@three:26,own*0.5@three:26,own*0.75@three:26,own@three:26,own*1.5@three:26,cell@three:26,cell*2@three:26,val@three:26,val*2@three:26,dd@three:26,dd*2@three:26,xdd@three:26,xcell@three:26,cellc@three:26,xcellc@three:26,own@lines:26,cell@lines:26,xcell@lines:26,val@lines:26,dd@lines:26' \
    > runs/logs/write_pairs.log 2>&1
date -u; echo "write-ins on the pairs done"
# the hidden cells: the last gate hides the middle gate, so a write-in of the gate's value should leave the answer alone
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --moves pairs --cells hidden --out $W \
    --conds 'own@three:26,cell@three:26,xcell@three:26,val@three:26,dd@three:26' > runs/logs/write_hidden.log 2>&1
date -u; echo "queue done"
