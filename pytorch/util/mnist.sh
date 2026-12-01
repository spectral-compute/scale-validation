#!/usr/bin/env bash
# Put MNIST where torchvision's datasets.MNIST(<root>, download=True) looks
# for it, so it uses our copy instead of downloading from its own mirrors.

# Usage: fetch_mnist <root>...
fetch_mnist() {
    local url=https://data.spectralcompute.co.uk/pytorch
    local f root
    mkdir -p mnist-cache
    for f in train-images-idx3-ubyte train-labels-idx1-ubyte \
        t10k-images-idx3-ubyte t10k-labels-idx1-ubyte; do
        if [[ ! -f "mnist-cache/$f" ]]; then
            wget -nv -O "mnist-cache/$f.gz" "$url/$f.gz"
            gunzip -f "mnist-cache/$f.gz"
        fi
    done
    for root; do
        mkdir -p "$root/MNIST/raw"
        cp mnist-cache/*-ubyte "$root/MNIST/raw/"
    done
}
