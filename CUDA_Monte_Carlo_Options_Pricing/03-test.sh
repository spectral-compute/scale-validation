#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Upstream's GoogleTest suite: CPU and GPU prices against closed forms and against each other,
# variance reduction, Greeks.
ctest --test-dir build --output-on-failure --timeout 1800
