# shellcheck shell=bash
# SCALE impersonates CUDA 13.0 by default, which takes CUTLASS onto CUDA 13's
# <cccl/...> header layout, which SCALE lacks. Impersonate 12.9 instead,
# everywhere SGLang compiles CUDA, including its JIT kernels at runtime. Other
# toolchains ignore this.
# Source after anything that sets CFLAGS/CXXFLAGS.
export SCALE_CUDA_VERSION="12.9"

# Host compilers don't read SCALE_CUDA_VERSION, so tell SCALE's headers
# directly (torch's configure checks they agree with nvcc).
_scale_cuda_ver="-D__SCALE_CUDA_VER_MAJOR__=12 -D__SCALE_CUDA_VER_MINOR__=9"
# Flatten newlines (pytorch/util/build-env.sh's flags end with one): CMake
# drops whatever follows a newline in CFLAGS/CXXFLAGS.
CFLAGS="${CFLAGS-} ${_scale_cuda_ver}"
CXXFLAGS="${CXXFLAGS-} ${_scale_cuda_ver}"
export CFLAGS="${CFLAGS//$'\n'/ }"
export CXXFLAGS="${CXXFLAGS//$'\n'/ }"
unset _scale_cuda_ver
