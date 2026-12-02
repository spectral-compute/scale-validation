#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

patch -p0 -d "GPUJPEG" <"${SCRIPT_DIR}/ld.patch"
# 0x80000000 >> 32 is UB; NVIDIA happens to give 0, AMD doesn't.
patch -p0 -d "GPUJPEG" <"${SCRIPT_DIR}/shift-by-32.patch"
