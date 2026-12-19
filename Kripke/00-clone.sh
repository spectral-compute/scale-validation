#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# The LLNL ATS-6 benchmark release; RAJA, CHAI, Umpire and camp come in as submodules.
do_clone Kripke https://github.com/LLNL/Kripke.git "$(get_version Kripke)"
