#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

do_clone RabbitCT https://github.com/spectral-compute/RabbitCT "$(get_version RabbitCT)"

wget -nv -O- https://data.spectralcompute.co.uk/RabbitCT/RabbitInput.tar.gz |
    tar -xz -C RabbitCT
