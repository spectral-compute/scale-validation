#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Work around SCALE bugs that break NCCL's build or its collectives; each
# patch says which.
for patch in "${SCRIPT_DIR}"/patches/*.patch; do
    git -C nccl apply "${patch}"
done
