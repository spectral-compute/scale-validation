#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# JBinaryData uses SIZE_MAX without including <cstdint>; GCC 13's libstdc++ no longer provides it
# transitively.
sed -i '0,/^#include/s//#include <cstdint>\n#include/' DualSPHysics/src/source/JBinaryData.h
