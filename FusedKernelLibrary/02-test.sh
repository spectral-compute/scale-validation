#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

ctest --test-dir build --build-config Release --output-on-failure --no-tests=error
