#!/bin/bash
set -e

client_repo="https://git.themanaworld.org/$1"
client_branch="$2"
client_job_name="$3"
destination="$4"
# One cache directory per client, branch and job, e.g. mana_verse_master_pkg_deb
dl_dir="../${1//\//_}_${client_branch}_${client_job_name}"
mkdir -p "$dl_dir"
cd "$dl_dir"

# GitLab sends neither Last-Modified nor ETag for artifacts, so downloads
# can't be skipped based on timestamps. The artifact URL does redirect to
# the job that produced it though, so cache the zip under that job id.
artifact_url="$client_repo/-/jobs/artifacts/$client_branch/download?job=$client_job_name"
printf "Checking for latest artifact at %s...\n" "$artifact_url"
job_url=$(curl --silent --show-error --fail --output /dev/null \
    --retry 10 --retry-connrefused \
    --write-out '%{redirect_url}' "$artifact_url")
job_id="${job_url##*/jobs/}"
job_id="${job_id%%/*}"
if [[ ! $job_id =~ ^[0-9]+$ ]]; then
    printf 'Unable to determine job id from %s, aborting!\n' "$job_url"
    exit 1
fi
zip_path="$job_id.zip"

if [[ -f $zip_path ]]; then
    printf 'Using cached %s\n' "$zip_path"
else
    printf 'Downloading artifacts of job %s\n' "$job_id"
    # Only the latest job is of any use, so drop older downloads.
    rm -f ./*.zip ./*.zip.part
    curl --silent --show-error --fail --location \
        --retry 10 --retry-connrefused \
        --output "$zip_path.part" "$job_url"
    mv "$zip_path.part" "$zip_path"
fi

unzip -o "$zip_path" -d "$destination"
