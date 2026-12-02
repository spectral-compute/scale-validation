#!/usr/bin/env bash
# Build an OCI image with buildah, and push it if PUSH_IMAGE=1.
# Usage: mkImage.sh <dockerfile> [--] [extra args to buildah build]
# The image is named after the dockerfile, without the `.dockerfile` suffix, and the
# directory containing the dockerfile is the build context.
. "$(dirname "$0")"/prelude.sh

# Parse our arguments
DOCKERFILE="$1"
shift
if [[ "${1:-}" == "--" ]]; then
    shift
fi
IMAGE="$(basename "$DOCKERFILE" .dockerfile)"
CONTEXT="$(dirname "$DOCKERFILE")"

# The docker tag is latest in CI, otherwise the current username.
if [[ -z "${DOCKER_TAG:-}" ]]; then
    if [[ -n "${CI:-}" ]]; then
        DOCKER_TAG="latest"
    else
        DOCKER_TAG="$(whoami)"
    fi
fi

# Usually, the images we're basing things off of should be the same tag we're building now.
BASE_DOCKER_TAG="${BASE_DOCKER_TAG:-$DOCKER_TAG}"

# Our docker registry
DOCKER_REGISTRY="${DOCKER_REGISTRY:-registry.spectral.biz}"
PRIVATE_DOCKER_REGISTRY="${DOCKER_PUSH:-$DOCKER_REGISTRY}/"

EXTRA_ARGS=()
if [[ "${CI:-0}${NO_CACHE:-0}" != "00" ]]; then
    EXTRA_ARGS+=(--no-cache)
fi

# --layers: one layer per instruction plus layer caching, like docker
# --pull=missing: use a local image if present, like docker.
echo >&2 -e "::group::{\033[1mBuilding image ${IMAGE}:${DOCKER_TAG}\033[0m}"
buildah build \
    --format oci \
    --layers \
    --pull=missing \
    --build-arg BASE_DOCKER_TAG="$BASE_DOCKER_TAG" \
    --build-arg PRIVATE_DOCKER_REGISTRY="$PRIVATE_DOCKER_REGISTRY" \
    -f "$DOCKERFILE" \
    -t "spectral/$IMAGE:$DOCKER_TAG" \
    "${EXTRA_ARGS[@]}" \
    "$@" \
    "$CONTEXT"
echo >&2 "::endgroup::"

# Also tag for the registry, so images based on this one can find it.
log "Adding additional tag $DOCKER_REGISTRY/spectral/$IMAGE:$DOCKER_TAG"
buildah tag "spectral/$IMAGE:$DOCKER_TAG" "$DOCKER_REGISTRY/spectral/$IMAGE:$DOCKER_TAG"

if [[ "${PUSH_IMAGE:-}" == "1" ]]; then
    echo >&2 -e "::group::{\033[1mPushing to $DOCKER_REGISTRY/spectral/$IMAGE:$DOCKER_TAG\033[0m}"

    # Log in with REGISTRY_USERNAME/REGISTRY_PASSWORD if given, into a throwaway auth file so the
    # credentials don't outlive this script. Without usable credentials, warn and push anyway.
    PUSH_ARGS=()
    if [[ -n "${REGISTRY_USERNAME:-}" && -n "${REGISTRY_PASSWORD:-}" ]]; then
        AUTH_DIR="$(mktemp -d)"
        trap 'rm -rf "$AUTH_DIR"' EXIT
        if buildah login --authfile "$AUTH_DIR/auth.json" --username "$REGISTRY_USERNAME" --password-stdin \
            "$DOCKER_REGISTRY" <<<"$REGISTRY_PASSWORD"; then
            PUSH_ARGS+=(--authfile "$AUTH_DIR/auth.json")
        else
            log "Logging in to $DOCKER_REGISTRY as $REGISTRY_USERNAME failed, pushing without credentials"
        fi
    else
        log "REGISTRY_USERNAME and/or REGISTRY_PASSWORD not set, pushing without credentials"
    fi

    buildah push --format oci "${PUSH_ARGS[@]}" "$DOCKER_REGISTRY/spectral/$IMAGE:$DOCKER_TAG"
    echo >&2 "::endgroup::"
fi
