#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone qiskit-aer https://github.com/Qiskit/qiskit-aer.git "$(get_version qiskit-aer)"
