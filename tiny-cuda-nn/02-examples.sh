#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# The sample reports exceptions on stdout and still exits 0.
./build/mlp_learning_an_image tiny-cuda-nn/data/images/albert.jpg tiny-cuda-nn/data/config_hash.json 10000 \
    | tee mlp_learning_an_image.log
! grep -q "Uncaught exception" mlp_learning_an_image.log
