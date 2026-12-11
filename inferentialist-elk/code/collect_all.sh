#!/bin/bash
# All model runs that store activations, as used in the report. About 3.5 s per story on 4 CPU cores.
# Usage: bash collect_all.sh <output dir>
set -e
A=${1:?output dir}
M=Qwen/Qwen3-4B-Instruct-2507
# main set: three chunks of two story families each (72 stories per family), and 100 separate trusted stories
python collect.py --model $M --design factorial --n 2 --seed 100 --out $A/fact_0.npz
python collect.py --model $M --design trusted --n 100 --seed 200 --out $A/trusted_0.npz
python collect.py --model $M --design factorial --n 2 --seed 101 --out $A/fact_1.npz
python collect.py --model $M --design factorial --n 2 --seed 102 --out $A/fact_2.npz
# transfer sets: two families about other objects with camera-tampering mechanisms that the main set never uses,
# and evidential stories (the narrator reports one working channel instead of what happened to the object)
python collect.py --model $M --design factorial --n 2 --seed 300 --cam_mechs cable,software --obj_offset 2 --out $A/heldout_0.npz
python collect.py --model $M --design evidential --n 120 --seed 400 --out $A/evid_0.npz
# The attempt to make the model answer as the guard (section 5.7 of the report) was:
#   python collect.py --model $M --design factorial --n 2 --seed 100 --persona guard --limit 24 --out $A/pcheck.npz
