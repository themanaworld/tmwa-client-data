#!/bin/bash

logfile="$4"
clientdata_path="$PWD"

set -e

export HOME="$PWD/logs/home"
rm -rf "$PWD/logs/"
mkdir -p "$PWD/logs/"

source ./.tools/init.sh


# Stop tzdata from asking to pick a location, hanging the pipeline
export DEBIAN_FRONTEND=noninteractive

aptget_update
aptget_install ca-certificates curl unzip

packages=$(mktemp -d)
bash ./.tools/client-artifact.sh "$1" "$2" "$3" "$packages"
# Print package sums to troubleshoot docker caching
printf "Using debian packages with the following checksums:\n"
cat "$packages/deb-sha256checksum.txt"
ls -lah "$packages" # timestamps for rough idea of version..
# apt-get takes care of dependencies for us.
aptget_install "$packages"/*.deb
rm -r "$packages"
cd ..

PATH="$PATH:/usr/games"
export SDL_VIDEODRIVER=dummy
manaplus --version || exit 1
manaplus --validate -u -d "$clientdata_path" || exit 1

log_path="$HOME/.local/share/mana/$logfile"
if [[ ! -f "$log_path" ]]; then
    printf "Error: logfile %s not found\n" "$log_path"
    exit 1
fi

# grep exits 0 (OK) if it found matches, this condition inverts it
if grep -A 10 "Assert:" "$log_path"; then
    echo "Error: Asserts found"
    exit 1
fi
