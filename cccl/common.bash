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

# CUDAARCHS is e.g. "86" under SCALE/NVIDIA; strip a "sm_" prefix just in case.
CCCL_ARCH="${CUDAARCHS#sm_}"

# configure_preset <preset> [extra cmake args...]
configure_preset() {
    local preset="$1"
    shift
    cmake -S cccl -B "cccl/build/${preset}" --preset "${preset}" \
        -DCMAKE_CUDA_COMPILER=nvcc \
        -DCMAKE_CUDA_ARCHITECTURES="${CCCL_ARCH}" \
        "$@"
}

# build_preset <preset> [ninja targets...]
# Keep going past failures (-k 0) to build as much as possible: more signal on
# what's unsupported.
build_preset() {
    local preset="$1"
    shift
    cmake --build "cccl/build/${preset}" -j"$(nproc)" -- -k 0 "$@"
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
ctest_preset() {
    local preset="$1"
    local exclude
    exclude="$(known_failures "${preset}")"
    if [[ -n "${2:-}" ]]; then
        exclude="${exclude:+${exclude}|}$2"
    fi
    ctest --test-dir "cccl/build/${preset}" \
        --output-on-failure \
        --output-junit "${PWD}/${preset}.xml" \
        --no-tests=error \
        ${exclude:+-E "${exclude}"}
}
