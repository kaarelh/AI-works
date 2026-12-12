#!/bin/bash
# runs tiny_extras.sh for a small-model run once its own queue has finished
# usage: bash scratch/tiny_extras_wait.sh tiny_L8_s2
cd /workspace/AI-works/single-pass-circuits
until [ -f runs/$1/finished ]; do sleep 20; done
bash scratch/tiny_extras.sh $1 > runs/$1/extras.log 2>&1
