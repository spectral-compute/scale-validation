#!/usr/bin/env bash
. "$(dirname "$0")"/../util/prelude.sh

source pytorch/.venv/bin/activate
source "$(dirname "$0")"/util/mnist.sh

# TODO(#1144): Kill each of these.
#
# Pytorch tries to use and other GPUs leading to errors.
export CUDA_VISIBLE_DEVICES="${CUDA_VISIBLE_DEVICES:-0}"

# Every example trains for this many epochs.
EPOCHS="${EPOCHS:-5}"

# If not writing to a terminal, make sure we still get all the logs despite
# abnormal sudden exit.
export PYTHONUNBUFFERED=1

# The MNIST examples download into ../data, except forward_forward (./data).
fetch_mnist examples/data examples/mnist_forward_forward/data

echo "=== mnist ==="
(
    cd examples/mnist
    python main.py --epochs "$EPOCHS"
)

echo "=== mnist_rnn ==="
(
    cd examples/mnist_rnn
    # Unlike most of the examples, the GPU is opt-in here, not opt-out.
    python main.py --accel --epochs "$EPOCHS"
)

echo "=== mnist_forward_forward ==="
(
    cd examples/mnist_forward_forward
    python main.py --epochs "$EPOCHS"
)

echo "=== siamese_network ==="
(
    cd examples/siamese_network
    python main.py --epochs "$EPOCHS"
)

# Train each language model type on the bundled wikitext-2 corpus, then
# generate text from the model.pt checkpoint that training leaves behind.

# RNN_RELU's default learning rate of 20 is far too high and sends the weights
# to inf/nan.
# Transformer's mem-efficient attention kernel with head_dim=128 requires >64kB
# smem, but most AMD GPUs max out at 64kB per workgroup. Use head_dim=64.
declare -A EXTRA=(
    [RNN_RELU]="--lr 1"
    [Transformer]="--emsize 256 --nhead 4"
)
for model in RNN_TANH RNN_RELU LSTM GRU Transformer; do
    echo "=== word_language_model ($model) ==="
    (
        cd examples/word_language_model
        # The GPU is opt-in here too.
        # shellcheck disable=SC2086
        python main.py --accel --model "$model" --epochs "$EPOCHS" ${EXTRA[$model]:-}
        python generate.py --accel
    )
done
