#!/usr/bin/env bash
# Do setup that most scripts should do. Sets some bash flags.
# If SPECTRAL_TRACE=1, log every command executed
set -ETeuo pipefail
if [[ "${SPECTRAL_TRACE:-}" == "1" ]]; then
    set -x
fi

SCALE_VALIDATION="$(dirname "${BASH_SOURCE[0]}")/.." # When this is sourced, BASH_SOURCE[0] is what you'd expect $0 to be
SCRIPT_DIR="$(realpath "$(dirname "$0")")"           # and $0 is the top-level: the thing sourcing this script
export SCALE_VALIDATION
export SCRIPT_DIR

# SCALE only (scaleenv sets SCALE_ENV): never apply these to NVIDIA's nvcc.
if [[ -n "${SCALE_ENV:-}" ]]; then
    # This also serves to conveniently explode if we accidentially end up using nvidia nvcc.
    export NVCC_PREPEND_FLAGS="-fdiagnostics-color=always"
    export CXXFLAGS="-fdiagnostics-color=always"
    export CFLAGS="-fdiagnostics-color=always"
    export CMAKE_COLOR_DIAGNOSTICS=ON

    # A buildsystem-independent way of avoiding warning spam.
    # These warnings matter, but nvidia ignores them and the torrent makes CI runs
    # overflow the output limit.
    export NVCC_APPEND_FLAGS="-Wno-deprecated-literal-operator -Wno-format -Wno-unknown-warning-option -Wno-ignored-qualifiers -Wno-cuda-wrong-side -Wno-unused-function -Wno-unused-local-typedef -Wno-unused-parameter -Wno-int-conversion -Wno-sign-conversion -Wno-shorten-64-to-32 -Wno-template-id-cdtor -Wno-switch -Wno-vla-cxx-extension -Wno-missing-template-arg-list-after-template-kw -Wno-deprecated-declarations -Wno-c++11-narrowing-const-reference -Wno-typename-missing -Wno-unknown-pragmas -Wno-inconsistent-missing-override -Wno-unused-private-field -Wno-sign-compare -Wno-pessimizing-move -Wno-unused-result -Wno-invalid-constexpr -Wno-unused-but-set-variable -Wno-unused-variable -Wno-unused-value -Wno-implicit-const-int-float-conversion -Wno-pass-failed"
fi

# Other helper functions
source "$SCALE_VALIDATION/util/git.sh"

# Print some informational output to stderr
function log() {
    echo >&2 -e "$@"
}

# CUDAARCHS (from scaleenv, or test.sh/benchmark.py on NVIDIA) is in CMake's format: one
# compute capability ("86"), a ;-separated list ("86;89"), or "all".

# Print each compute capability in CUDAARCHS on its own line. "all" is expanded to every
# real architecture nvcc can build for.
function cuda_archs() {
    local codes
    if [[ "${CUDAARCHS}" == all ]]; then
        codes="$(nvcc --list-gpu-code)"
        sed -nE 's/^sm_([0-9]+)$/\1/p' <<<"${codes}"
    else
        tr ';' '\n' <<<"${CUDAARCHS}"
    fi
}

# Print space-separated nvcc flags building SASS and PTX for every architecture in
# CUDAARCHS.
function cuda_gencode_flags() {
    if [[ "${CUDAARCHS}" == all ]]; then
        echo "-arch=all"
        return
    fi
    local archs arch flags=()
    archs="$(cuda_archs)"
    for arch in ${archs}; do
        flags+=("-gencode=arch=compute_${arch},code=sm_${arch}" "-gencode=arch=compute_${arch},code=compute_${arch}")
    done
    echo "${flags[*]}"
}

# Print space-separated nvcc flags building only SASS (no PTX) for every architecture in
# CUDAARCHS, for -fatbin under SCALE (see gpu-burn/02-build.sh).
function cuda_sass_gencode_flags() {
    local archs arch flags=()
    archs="$(cuda_archs)"
    for arch in ${archs}; do
        flags+=("-gencode=arch=compute_${arch},code=sm_${arch}")
    done
    echo "${flags[*]}"
}

# Print CUDAARCHS as dotted compute capabilities joined by $1 (default ";"), e.g.
# "8.6;8.9".
function cuda_compute_capabilities() {
    local sep="${1:-;}" archs arch out=()
    archs="$(cuda_archs)"
    for arch in ${archs}; do
        out+=("${arch:0:-1}.${arch: -1}")
    done
    local IFS="${sep}"
    echo "${out[*]}"
}

# Print the oldest compute capability in CUDAARCHS, for builds that take one arch and
# only gate features on it being at least some version, so the oldest is safe for the
# rest.
function cuda_oldest_arch() {
    local archs oldest
    archs="$(cuda_archs)"
    oldest="$(sort -n <<<"${archs}")"
    echo "${oldest%%$'\n'*}"
}

# Print the one compute capability in CUDAARCHS, for builds that can only target one
# architecture. Fails if CUDAARCHS is a list or "all".
function cuda_single_arch() {
    if [[ "${CUDAARCHS}" == all || "${CUDAARCHS}" == *";"* ]]; then
        log "$0 can only build for one CUDA architecture, but CUDAARCHS=${CUDAARCHS}"
        return 1
    fi
    echo "${CUDAARCHS}"
}

# Print the Kokkos_ARCH_* name of the oldest architecture in CUDAARCHS. Kokkos takes one
# GPU arch, and only gates features on it being at least some version, so the oldest
# is safe for the rest. Add the rest with kokkos_extra_cuda_arch_flags.
function kokkos_cuda_arch() {
    local oldest
    oldest="$(cuda_oldest_arch)"
    case "${oldest}" in
    50) echo MAXWELL50 ;;
    52) echo MAXWELL52 ;;
    53) echo MAXWELL53 ;;
    60) echo PASCAL60 ;;
    61) echo PASCAL61 ;;
    70) echo VOLTA70 ;;
    72) echo VOLTA72 ;;
    75) echo TURING75 ;;
    80) echo AMPERE80 ;;
    86) echo AMPERE86 ;;
    87) echo AMPERE87 ;;
    89) echo ADA89 ;;
    90) echo HOPPER90 ;;
    100) echo BLACKWELL100 ;;
    103) echo BLACKWELL103 ;;
    120) echo BLACKWELL120 ;;
    121) echo BLACKWELL121 ;;
    *)
        log "No Kokkos_ARCH for compute capability '${oldest}' (CUDAARCHS=${CUDAARCHS})"
        return 1
        ;;
    esac
}

# Print clang flags adding a device pass for every architecture in CUDAARCHS except the
# oldest, which Kokkos adds itself (see kokkos_cuda_arch). Use with clang++ as the CUDA
# compiler, in the CXX flags of Kokkos and of everything built against it.
function kokkos_extra_cuda_arch_flags() {
    local archs arch flags=()
    archs="$(cuda_archs)"
    archs="$(sort -n <<<"${archs}")"
    for arch in $(tail -n +2 <<<"${archs}"); do
        flags+=("--cuda-gpu-arch=sm_${arch}")
    done
    echo "${flags[*]}"
}
