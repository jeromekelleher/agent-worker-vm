#!/bin/bash
# Destroy the worker VM and its disk. Everything on it is lost, so push any
# work first. To keep the disk and just stop paying for the VM, use stop.sh.
#
# Usage: destroy.sh
set -euo pipefail

here=$(dirname "$(realpath "$0")")
source "$here/common.sh"

instance=$(require_instance_id)
state=$(instance_state "$instance")
read -r -p "Destroy $instance ($state) and its disk? Type 'destroy' to confirm: " answer
if [ "$answer" != "destroy" ]; then
  echo "Not destroyed."
  exit 1
fi
aws ec2 terminate-instances --instance-ids "$instance" >/dev/null
aws ec2 wait instance-terminated --instance-ids "$instance"
ssh-keygen -R "$VM_NAME" >/dev/null 2>&1 || true
echo "The worker is destroyed."
