# Helpers shared by the cccl scripts. Not a *.sh, so test.sh doesn't run it.
#
# Each CCCL component is configured from its upstream CMake preset (the same
# ones CCCL's own CI uses, see cccl/CMakePresets.json) into its own build dir,
# cccl/build/<preset>, so one component failing to configure doesn't stop the
# others from building.

# libcudacxx's lit tests need LLVM's `lit` on PATH (at configure time, too).
if [[ -x "$PWD/venv/bin/lit" ]]; then
    export PATH="$PWD/venv/bin:$PATH"
fi

# libcudacxx's gdb/lldb pretty-printer tests have a 60s timeout. Ubuntu sets
# DEBUGINFOD_URLS, so the debuggers try to fetch symbols for every library over
# the network, which stalls for minutes where it's slow or blocked.
unset DEBUGINFOD_URLS

# CUDAARCHS is e.g. "86" under SCALE/NVIDIA; strip a "sm_" prefix just in case.
CCCL_ARCH="${CUDAARCHS#sm_}"

CCCL_CMAKE_ARGS=(
    -DCMAKE_CUDA_COMPILER=nvcc
    -DCMAKE_CUDA_ARCHITECTURES="${CCCL_ARCH}"
    # nvbench-helper fetches all of Boost 1.83, and Boost.Locale's CMake fails
    # to configure on trill (CMake 4.5: "source_group ... is not a prefix of
    # file"). Nothing in CCCL uses it.
    -DBOOST_EXCLUDE_LIBRARIES=locale
)
if [[ -n "${SCALE_ENV:-}" ]]; then
    # CCCL's developer builds insist the C++ compiler matches nvcc's host
    # compiler, which for SCALE is its own clang.
    scale_clang="$(realpath "$(command -v nvcc)")"
    CCCL_CMAKE_ARGS+=(
        -DCMAKE_C_COMPILER="${scale_clang}"
        -DCMAKE_CXX_COMPILER="${scale_clang}++"
        # CCCL builds everything with -Werror, which turns clang-only warnings
        # (e.g. -Wmissing-template-keyword) into errors. Failures that matter
        # still show up as real errors or failing tests.
        -DCCCL_ENABLE_WERROR=OFF
        # SCALE has no CUPTI. NVBench uses it only for optional hardware
        # counter metrics, so its timings are unaffected.
        -DNVBench_ENABLE_CUPTI=OFF
    )
fi

# configure_preset <preset> [extra cmake args...]
configure_preset() {
    local preset="$1"
    shift
    cmake -S cccl -B "cccl/build/${preset}" --preset "${preset}" \
        "${CCCL_CMAKE_ARGS[@]}" "$@"
}

# build_preset <preset> [ninja targets...]
# Keep going past failures (-k 0) to build as much as possible: more signal on
# what's unsupported.
#
# CUB and Thrust test translation units can each take several GB of memory, so
# cap the jobs at one per 4 GB available as well as one per CPU.
build_preset() {
    local preset="$1"
    shift
    local jobs mem_jobs
    jobs="$(nproc)"
    mem_jobs="$(awk '/^MemAvailable:/ { print int($2 / (4 * 1024 * 1024)) }' \
        /proc/meminfo)"
    if ((mem_jobs >= 1 && mem_jobs < jobs)); then
        jobs="${mem_jobs}"
    fi
    cmake --build "cccl/build/${preset}" -j"${jobs}" -- -k 0 "$@"
}

# known_failures <name>
# Prints a ctest/lit regex (lines joined with |) of tests known to fail under
# SCALE, from known-failures/<name>.txt. Empty when not using SCALE, so NVIDIA
# CUDA runs everything.
known_failures() {
    local file="${SCRIPT_DIR}/known-failures/$1.txt"
    if [[ -z "${SCALE_ENV:-}" || ! -f "$file" ]]; then
        return 0
    fi
    grep -v -E '^[[:space:]]*(#|$)' "$file" | paste -sd'|' || true
}

# ctest_preset <preset> [exclude regex]
# Runs a preset's tests serially (CCCL's CI uses CTEST_PARALLEL_LEVEL=1: the
# GPU tests assume they have the device to themselves), skipping known
# failures and anything matching the optional regex (ctest only honours one
# -E). Writes a JUnit report to <preset>.xml.
#
# Also skips the "<test>.clean" tests CCCL adds before each expected compile
# failure (CUB and cudax). They only delete the test's output from an earlier
# run, but CMake 4.5's ctest won't run a test whose command references a target
# that isn't built, and these targets never are (the compile is meant to fail),
# so they'd all be "Not Run" failures.
ctest_preset() {
    local preset="$1"
    local exclude
    exclude="$(known_failures "${preset}")"
    exclude="${exclude:+${exclude}|}\\.clean\$"
    if [[ -n "${2:-}" ]]; then
        exclude="${exclude}|$2"
    fi
    ctest --test-dir "cccl/build/${preset}" \
        --output-on-failure \
        --output-junit "${PWD}/${preset}.xml" \
        --no-tests=error \
        ${exclude:+-E "${exclude}"}
}
