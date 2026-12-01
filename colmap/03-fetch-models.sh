#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

mkdir -p .cache/colmap

# prefetch models into cache since we build with -DDOWNLOAD_ENABLED=false
wget -nc -nv -O .cache/colmap/aliked-n16rot.onnx \
    https://data.spectralcompute.co.uk/colmap/aliked-n16rot.onnx
wget -nc -nv -O .cache/colmap/aliked-n32.onnx \
    https://data.spectralcompute.co.uk/colmap/aliked-n32.onnx
wget -nc -nv -O .cache/colmap/aliked-lightglue.onnx \
    https://data.spectralcompute.co.uk/colmap/aliked-lightglue.onnx
wget -nc -nv -O .cache/colmap/bruteforce-matcher.onnx \
    https://data.spectralcompute.co.uk/colmap/bruteforce-matcher.onnx
wget -nc -nv -O .cache/colmap/sift-lightglue.onnx \
    https://data.spectralcompute.co.uk/colmap/sift-lightglue.onnx
