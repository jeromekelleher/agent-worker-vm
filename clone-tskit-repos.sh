#!/bin/bash
# Run from the directory the repos should be cloned into (e.g. agents-work/tskit-dev).
here=$(dirname "$(realpath "$0")")

for repo in tskit msprime tstrait tsinfer pyslim tszip tsdate tscompare sc2ts .github kastore tskit-site; do
    echo "Cloning $repo"
    "$here/clone-repo.sh" "tskit-dev/$repo"
done

# Personal fork of tsbrowse still has its old name.
echo "Cloning tsbrowse"
"$here/clone-repo.sh" tskit-dev/tsbrowse tsinfer-qc
