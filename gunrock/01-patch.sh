#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

if [[ -n "${SCALE_ENV:-}" ]]; then
    # Thrust copies this experiment's lambda on the GPU, which calls a copy constructor that only
    # exists on the host. nvcc warns about it; SCALE reports an error. Upstream's comments say that
    # this case fails, and how to fix it. Gunrock itself doesn't use it.
    F=gunrock/examples/experiments/CMakeLists.txt
    grep -q '^  copy_ctor.cu$' "${F}"
    sed -i '/^  copy_ctor.cu$/d' "${F}"
fi
