#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

# EKAT's own submodules use SSH URLs, which need GitHub credentials.
export GIT_CONFIG_COUNT=1
export GIT_CONFIG_KEY_0=url.https://github.com/.insteadOf
export GIT_CONFIG_VALUE_0=git@github.com:

do_clone ERF https://github.com/erf-model/ERF.git "$(get_version ERF)"
