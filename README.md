# agent-worker-vm

Basic infrastructure for a personal worker VM: a single large AWS EC2
instance for long-running, agent-directed development tasks. It is stopped
when not in use, so that only its disk is billed.

## Setup

The scripts need the AWS CLI, with credentials for the account in a profile
called `agent-worker`, and an ssh key pair (`~/.ssh/id_ed25519.pub` by
default).

    aws login --profile agent-worker

## Usage

    ./provision.sh      # create the worker; settings are at the top of the script
    ./ssh.sh            # log in
    ./stop.sh           # shut down; only the disk is billed
    ./start.sh
    ./destroy.sh        # delete the worker and its disk

`provision.sh` doesn't give the worker any GitHub access. Log in, put the
`jeromekelleher-bot` token in `~/.bot-token` and run `setup-github-bot.sh`.

Clone repos on the worker with the bot-fork remote layout:

    mkdir -p ~/agents-work/tskit-dev && cd ~/agents-work/tskit-dev
    ~/agents-work/agent-worker-vm/clone-repo.sh tskit-dev/tsinfer

## Files

- `agent-worker.yaml`: cloud-init config. Installs the packages and tools, and
  configures the `ubuntu` user.
- `common.sh`: settings and helpers shared by the scripts above.
- `AGENTS.md`, `CLAUDE.md`: instructions for the agents, linked into
  `~/agents-work` on the worker so that they apply to every repo there.
- `clone-repo.sh`, `clone-tskit-repos.sh`, `clone-sgkit-repos.sh`: clone repos
  with the remote layout that `AGENTS.md` describes.
