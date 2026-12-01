#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone llama.cpp https://github.com/ggerganov/llama.cpp "$(get_version llama.cpp)"

mkdir -p models
(cd models && wget -nc -nv https://data.spectralcompute.co.uk/llama.cpp/llama-2-7b.Q4_0.gguf)
