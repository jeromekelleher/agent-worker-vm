#!/bin/bash
# Run from the directory the repos should be cloned into (e.g. agents-work/sgkit-dev).
here=$(dirname "$(realpath "$0")")

for repo in bio2zarr vcztools; do
    echo "Cloning $repo"
    "$here/clone-repo.sh" "sgkit-dev/$repo"
done
