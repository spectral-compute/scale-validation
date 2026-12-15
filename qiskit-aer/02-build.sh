#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# Conan (1.x) fetches the C++ dependencies. Keep its cache in the working directory.
CONAN_USER_HOME="$(realpath .)"
export CONAN_USER_HOME

# Fixes loads of GitHub archive URLs by conan.
export NETRC=/dev/null

python3 -m venv venv
source venv/bin/activate
pip install -U pip wheel

# AER_CUDA_ARCH takes compute capabilities ("8.6"), CUDAARCHS has "86".
AER_CUDA_ARCH="$(echo "${CUDAARCHS}" | sed -E 's/([0-9]+)([0-9])/\1.\2/g; s/;/ /g')"
export AER_CUDA_ARCH
export AER_THRUST_BACKEND=CUDA

cd qiskit-aer
pip install -v -U -c constraints.txt -r requirements-dev.txt .
