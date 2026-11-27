#!/bin/bash
#
# This script builds the LibreELEC build image using Podman, or Docker where Podman isn't installed.
# Usage: ./build-librelec-build-image.sh [codename]
#
# https://wiki.libreelec.tv/development/build-docker#build-container
#
set -euo pipefail

codename=${1:-jammy}

case ${codename} in
  (jammy|noble|bookworm) context=tools/docker/${codename} ;;
  (*)
    echo "Unknown codename '${codename}'" >&2
    exit 1
    ;;
esac

engine=$(command -v podman || command -v docker) || {
  echo "Neither podman nor docker is installed" >&2
  exit 1
}

# per tools/docker/README.md
"${engine}" build --pull -t libreelec "${context}"
