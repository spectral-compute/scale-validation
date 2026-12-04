#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

./build/EngineTests
./build/NetworkTests
