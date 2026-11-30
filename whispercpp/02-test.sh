#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

cd "whispercpp"

# Do the moral equivalent of make base.en -j10 | tee output.txt

# Download the base model. Not with upstream's download-ggml-model.sh: it uses
# curl --retry-all-errors, which the rocky8 images' curl (7.61) is too old for.
curl -fsSL --retry 3 -o models/ggml-base.en.bin https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.en.bin

# Download the samples too
mkdir -p samples
wget -nc -nv -O samples/a13.wav https://data.spectralcompute.co.uk/whispercpp/a13.wav
wget -nc -nv -O samples/diffusion2023-07-03.wav https://data.spectralcompute.co.uk/whispercpp/diffusion2023-07-03.wav
wget -nc -nv -O samples/gb0.wav https://data.spectralcompute.co.uk/whispercpp/gb0.wav
wget -nc -nv -O samples/gb1.wav https://data.spectralcompute.co.uk/whispercpp/gb1.wav
wget -nc -nv -O samples/hp0.wav https://data.spectralcompute.co.uk/whispercpp/hp0.wav
wget -nc -nv -O samples/mm1.wav https://data.spectralcompute.co.uk/whispercpp/mm0.wav

# Like the `make base.en target`, except run the sample on the GPU build
for f in samples/*.wav; do
    echo "Processing $f..."
    ../build/bin/whisper-cli -m ./models/ggml-base.en.bin -f "$f" &>"$f.out"
done

cat samples/jfk.wav.out | grep "And so my fellow Americans, ask not what your country can do for you, ask what you can do for your country."
