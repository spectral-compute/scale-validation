#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh
. "${SCALE_VALIDATION}/util/checks.sh"
# shellcheck source=common.bash
. "${SCRIPT_DIR}/common.bash"

# Every test suite CCCL's own CI runs (ci/test_*.sh) for the components built
# by 01-build.sh, each as its own check. Tests known to fail under SCALE are
# listed (one ctest/lit regex per line) in known-failures/<name>.txt.

# libcudacxx_lit <preset>
# libcudacxx's lit suite: thousands of small programs, each compiled and run.
# lit parallelises itself; LIT_FILTER_OUT and LIT_OPTS are read by lit. Known
# failures are in known-failures/<preset>-lit.txt.
# shellcheck disable=SC2329 # Invoked via check.
libcudacxx_lit() {
    local preset="$1"
    # lit treats an empty LIT_FILTER_OUT as matching every test, so only set it
    # when there's something to skip (and don't leak it into the next call).
    local filter_out
    filter_out="$(known_failures "${preset}-lit")"
    local -a lit_env=()
    if [[ -n "${filter_out}" ]]; then
        lit_env+=(LIT_FILTER_OUT="${filter_out}")
    fi
    env "${lit_env[@]}" LIT_OPTS="--xunit-xml-output=${PWD}/${preset}-lit.xml" \
        ctest --test-dir "cccl/build/${preset}" \
        --output-on-failure \
        --no-tests=error \
        -R '^libcudacxx\.test\.lit$'
}

check "libcudacxx (ctest)" ctest_preset libcudacxx '^libcudacxx\.test\.lit$'
check "libcudacxx (lit)" libcudacxx_lit libcudacxx
# Upstream's libcudacxx-nvrtc test preset runs only the lit suite.
check "libcudacxx-nvrtc (lit)" libcudacxx_lit libcudacxx-nvrtc
check "cub" ctest_preset cub
check "thrust" ctest_preset thrust
# Upstream's cudax test preset skips these too.
check "cudax" ctest_preset cudax '^cudax\.test\.(cufile|stf\.stress)'
check "cccl-c-parallel" ctest_preset cccl-c-parallel
check "cccl-c-stf" ctest_preset cccl-c-stf
check "nvbench-helper" ctest_preset nvbench-helper
check "packaging" ctest_preset packaging

check_exit
