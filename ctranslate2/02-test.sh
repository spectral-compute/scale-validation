#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

./build/tests/ctranslate2_test ./build/tests/data --gtest_filter="CUDA*"
