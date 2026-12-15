#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Test setup fixtures run `python3` from PATH.
source venv/bin/activate

ctest --test-dir build --output-on-failure
