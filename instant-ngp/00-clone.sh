#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone instant-ngp https://github.com/NVlabs/instant-ngp.git "$(get_version instant-ngp)"
