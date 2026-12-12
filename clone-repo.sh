#!/bin/bash
# Clone a repo into the current directory with the agent remote layout:
#
#   origin          https://github.com/jeromekelleher-bot/<repo>  agents push here
#   jeromekelleher  git@github.com:jeromekelleher/<fork>          personal fork (ssh)
#   upstream        https://github.com/<owner>/<repo>             project repo, PR target
#
# Usage: clone-repo.sh <owner/repo> [personal-fork-name] [dir]
#
# The bot fork must already exist; create it on the VM (logged in as the bot) with
#   gh repo fork <owner/repo> --clone=false --remote=false
set -euo pipefail

BOT=jeromekelleher-bot
upstream=$1
name=${upstream#*/}
fork=${2:-$name}
dir=${3:-$name}

git clone --recurse-submodules --origin upstream "https://github.com/$upstream.git" "$dir"
cd "$dir"
git remote add origin "https://github.com/$BOT/$name.git"
git remote add jeromekelleher "git@github.com:jeromekelleher/$fork.git"
# Plain `git push` goes to the bot fork, and gh opens PRs against upstream.
git config remote.pushDefault origin
git config remote.upstream.gh-resolved base

git fetch origin ||
  echo "WARNING: no bot fork $BOT/$name yet; run: gh repo fork $upstream --clone=false --remote=false"
# Only works where your SSH key is available (e.g. on the host).
git fetch jeromekelleher ||
  echo "WARNING: couldn't fetch jeromekelleher/$fork over ssh"
git remote -v
