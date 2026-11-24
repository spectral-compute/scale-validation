#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh
. "${SCALE_VALIDATION}/util/checks.sh"
# shellcheck source=common.bash
. "${SCRIPT_DIR}/common.bash"

# Every test suite CCCL's own CI runs (ci/test_*.sh) for the components built
# by 01-build.sh, each as its own check. Tests known to fail under SCALE are
# listed (one ctest/lit regex per line) in known-failures/<name>.txt.

# libcudacxx's lit suite: thousands of small programs, each compiled and run.
# lit parallelises itself; LIT_FILTER_OUT and LIT_OPTS are read by lit.
# shellcheck disable=SC2329 # Invoked via check.
libcudacxx_lit() {
    # lit treats an empty LIT_FILTER_OUT as matching every test, so only set it
    # when there's something to skip.
    local filter_out
    filter_out="$(known_failures libcudacxx-lit)"
    if [[ -n "${filter_out}" ]]; then
        export LIT_FILTER_OUT="${filter_out}"
    fi
    LIT_OPTS="--xunit-xml-output=${PWD}/libcudacxx-lit.xml" \
        ctest --test-dir cccl/build/libcudacxx \
        --output-on-failure \
        --no-tests=error \
        -R '^libcudacxx\.test\.lit$'
}

check "libcudacxx (ctest)" ctest_preset libcudacxx '^libcudacxx\.test\.lit$'
check "libcudacxx (lit)" libcudacxx_lit
check "cub" ctest_preset cub
check "thrust" ctest_preset thrust
# Upstream's cudax test preset skips these too.
check "cudax" ctest_preset cudax '^cudax\.test\.(cufile|stf\.stress)'
check "cccl-c-parallel" ctest_preset cccl-c-parallel
check "cccl-c-stf" ctest_preset cccl-c-stf
check "nvbench-helper" ctest_preset nvbench-helper
check "packaging" ctest_preset packaging

check_exit
