#!/bin/bash
set -eo pipefail

source ./.tools/init.sh

# The AppImage expects these system libraries even when running headless.
export DEBIAN_FRONTEND=noninteractive
aptget_update
aptget_install ca-certificates curl unzip libopengl0 libx11-xcb1 libasound2 \
    libgbm1 libharfbuzz0b libjack0 libwayland-client0

packages=$(mktemp -d)
trap 'rm -r "$packages"' EXIT
bash ./.tools/client-artifact.sh mana/mana master ubuntu-appimage "$packages"

# GitLab runners don't need FUSE to run the AppImage.
export APPIMAGE_EXTRACT_AND_RUN=1
mkdir -p logs
timeout 60 "$packages/Mana-x86_64.AppImage" --validate -d "$PWD" 2>&1 | tee logs/mana.log
