#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone FusedKernelLibrary https://github.com/Libraries-Openly-Fused/FusedKernelLibrary.git "$(get_version FusedKernelLibrary)"
