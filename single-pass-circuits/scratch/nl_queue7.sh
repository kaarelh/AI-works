#!/bin/bash
# Part 4: the runs still wanted after the main chat run (whose process id is the first argument), in the order of their
# weight for the write-up.  It replaces what was left of scratch/nl_queue2.sh to nl_queue6.sh: the same commands, put
# in another order, without the two write-ins of a given input's code (inp, inpa), which the review showed cannot be
# read one way.  One large model fits in memory at a time, so the runs wait for each other.
cd "$(dirname "$0")/.."
source /workspace/venv/bin/activate
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=4 MKL_NUM_THREADS=1
M=/workspace/gguf/Qwen2.5-Coder-14B-Instruct-Q5_K_M.gguf
A=runs/acts/coder14b_q5_depth2.npz
T=runs/acts/coder14b_q5_tokens
S=runs/acts/coder14b_q5_chat
W=results/lm_depth2_write_coder14b_q5.json
R=results/lm_chat_report_coder14b_q5.json
while kill -0 "$1" 2>/dev/null; do sleep 15; done
date -u; echo "chat run ended"
# 1. free text after the edit and after none
python src/lm_chat_report.py --model $M --acts $A --states $S --stage write --conds none,flip --gen_pairs 8 --gen_tokens 60 \
    --out $R > runs/logs/chat_write.log 2>&1
date -u; echo "chat free text done"
# 2. the model told before it reads the circuit
python src/lm_chat_warn.py --model $M --acts $A --notices kept,warned,told --check $R \
    --out results/lm_chat_warn_coder14b_q5.json > runs/logs/chat_warn.log 2>&1
date -u; echo "notices done"
# 3. all moves of the open cells with the three tokens split in two: the second operand's own token alone, and the two
#    tokens that are not an operand's (the newline of the middle line and the token naming the middle gate in the last line)
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --out $W \
    --conds 'own@m_b:26,own@m_nl+use:26,dd@m_nl+use:26,xdd@m_nl+use:26' > runs/logs/write_split.log 2>&1
date -u; echo "token split on all moves done"
# 4. the hidden cells: the last gate hides the middle gate, so a write-in of the gate's value should leave the answer alone
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --moves pairs --cells hidden --out $W \
    --conds 'own@three:26,cell@three:26,xcell@three:26,val@three:26,dd@three:26,xdd@three:26' > runs/logs/write_hidden.log 2>&1
date -u; echo "hidden cells done"
# 5. the pairs: doses along the line between two real states; each word's own vector doubled, reversed, at two thirds,
#    and from the cells with the other value of c; the other word's vector reversed, from its own open cells, and at
#    the doses that give it the own vector's length; the context-free mean difference and the value vector doubled
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --moves pairs --out $W \
    --conds 'own*0.25@three:26,own*0.5@three:26,own*0.75@three:26,own@three:26,own*1.5@three:26,dd@three:26,dd*2@three:26,dd*-1@three:26,dd*0.66@three:26,ddc@three:26,xdd@three:26,xdd*-1@three:26,xddc@three:26,xdd*0.75@three:26,xdd*1.15@three:26,cell@three:26,cell*2@three:26,val@three:26,val*2@three:26' \
    > runs/logs/write_pairs.log 2>&1
date -u; echo "write-ins on the pairs done"
# 6. Phi-4: the main write-ins, from the layer at which Part 3 moved Phi-4's value coordinate
python src/lm_depth2_write.py --model /workspace/gguf/phi-4-Q5_K_M.gguf --acts runs/acts/phi4_q5_depth2.npz \
    --tokens_acts runs/acts/phi4_q5_tokens --moves pairs --out results/lm_depth2_write_phi4_q5.json \
    --conds 'none@three:15,own@three:15,cell@three:15,xcell@three:15,val@three:15,dd@three:15,xdd@three:15' \
    > runs/logs/write_phi4.log 2>&1
date -u; echo "Phi-4 write-ins done"
# 7. the pairs, the rest: sources with the other gate word and the other value of c, all tokens of the two gate lines,
#    and single tokens
python src/lm_depth2_write.py --model $M --acts $A --tokens_acts $T --moves pairs --out $W \
    --conds 'xcell@three:26,cellc@three:26,xcellc@three:26,own@lines:26,cell@lines:26,xcell@lines:26,val@lines:26,dd@lines:26,own@use:26,dd@use:26,xdd@use:26,own@m_nl:26,dd@m_nl:26' \
    > runs/logs/write_pairs_b.log 2>&1
date -u; echo "queue 7 done"
