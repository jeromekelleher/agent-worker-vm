#!/bin/bash
# Log in to the running worker VM, or run a command on it.
#
# Usage: ssh.sh [ssh arguments]
set -euo pipefail

here=$(dirname "$(realpath "$0")")
source "$here/common.sh"

instance=$(require_instance_id)
state=$(instance_state "$instance")
if [ "$state" != "running" ]; then
  echo "The worker is $state. Start it with $here/start.sh" >&2
  exit 1
fi
ip=$(public_ip "$instance")
exec ssh "${SSH_OPTS[@]}" "ubuntu@$ip" "$@"
