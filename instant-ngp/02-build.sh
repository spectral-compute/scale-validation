#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# The upstream instructions, minus the GUI: the test machines are headless (no GLFW/GLEW).
cd instant-ngp
cmake . -B build -DCMAKE_BUILD_TYPE=RelWithDebInfo -DNGP_BUILD_WITH_GUI=OFF
cmake --build build --config RelWithDebInfo -j"$(nproc)"
