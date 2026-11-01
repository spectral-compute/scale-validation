#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Upstream bug: min/max return a dangling reference into a temporary, so the tests read garbage
# (on NVIDIA too).
git -C parrot apply "${SCRIPT_DIR}/patches/0001-Return-min-max-results-by-value.patch"
