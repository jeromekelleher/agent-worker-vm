#!/bin/bash
# Stop the worker VM. Its disk is kept, and is all that is billed while it
# is stopped. Running processes are killed: this is a shutdown, not a pause.
#
# Usage: stop.sh
set -euo pipefail

here=$(dirname "$(realpath "$0")")
source "$here/common.sh"

instance=$(require_instance_id)
aws ec2 stop-instances --instance-ids "$instance" >/dev/null
echo "Stopping $instance..."
aws ec2 wait instance-stopped --instance-ids "$instance"
echo "The worker is stopped."
