#!/bin/bash
# Start the stopped worker VM. It gets a new public address each time.
#
# Usage: start.sh
set -euo pipefail

here=$(dirname "$(realpath "$0")")
source "$here/common.sh"

instance=$(require_instance_id)
aws ec2 start-instances --instance-ids "$instance" >/dev/null
aws ec2 wait instance-running --instance-ids "$instance"
ip=$(public_ip "$instance")
wait_for_ssh "$ip"

echo "The worker is running at $ip. Log in with:"
echo "  $here/ssh.sh"
