#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

YOLO_UTILS_DIR="$(realpath ./yolo_utils)"
mkdir -p "$YOLO_UTILS_DIR"

wget -nc -nv https://data.spectralcompute.co.uk/ggml/yolov3-tiny.gguf -O "$YOLO_UTILS_DIR/yolov3-tiny.gguf"
wget -nc -nv https://data.spectralcompute.co.uk/ggml/dog.jpg -O "$YOLO_UTILS_DIR/dog.jpg"

# Run it
cd ./ggml/examples/yolo
../../../build_ggml/bin/yolov3-tiny -m "$YOLO_UTILS_DIR/yolov3-tiny.gguf" -i "$YOLO_UTILS_DIR/dog.jpg" -o "$YOLO_UTILS_DIR/predictions.jpg"
