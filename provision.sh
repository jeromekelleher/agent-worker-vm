#!/bin/bash
# Create the agent worker VM on AWS and set it up. There is one worker: a
# large EC2 instance that is stopped when not in use (stop.sh, start.sh), so
# that only its disk is billed.
#
# Usage: provision.sh
#
# Needs the aws CLI, with credentials for the account in a profile called
# agent-worker (see the README).
#
# Settings, overridable from the environment:
#   WORKER_AWS_PROFILE  AWS CLI profile (default agent-worker)
#   WORKER_AWS_REGION   region (default eu-north-1)
#   INSTANCE_TYPE       EC2 instance type
#   DISK_GB             size of the root disk
#   SSH_PUBLIC_KEY      public key allowed to log in
#   SSH_CIDR            addresses allowed to connect to ssh
#
# GitHub access is not set up here: do that by hand afterwards (see the
# README).
set -euo pipefail

here=$(dirname "$(realpath "$0")")
source "$here/common.sh"

# 128 cores (AMD, one core per vCPU) and 512GB of RAM.
INSTANCE_TYPE=${INSTANCE_TYPE:-m7a.32xlarge}
DISK_GB=${DISK_GB:-500}
SSH_PUBLIC_KEY=${SSH_PUBLIC_KEY:-$HOME/.ssh/id_ed25519.pub}
# Logins are by key only, so ssh is open to any address by default.
SSH_CIDR=${SSH_CIDR:-0.0.0.0/0}
# Canonical's current Ubuntu 24.04 image, looked up by EC2 at launch.
IMAGE="resolve:ssm:/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"

account=$(aws sts get-caller-identity --query Account --output text)
echo "Using AWS account $account (profile $AWS_PROFILE) in $AWS_REGION"

existing=$(instance_id)
if [ -n "$existing" ]; then
  echo "The worker already exists: $existing. Start it with $here/start.sh" \
    "or destroy it with $here/destroy.sh" >&2
  exit 1
fi

key_names=$(aws ec2 describe-key-pairs \
  --filters "Name=key-name,Values=$VM_NAME" \
  --query "KeyPairs[].KeyName" --output text)
if [ -z "$key_names" ]; then
  echo "Importing ssh key $SSH_PUBLIC_KEY"
  aws ec2 import-key-pair --key-name "$VM_NAME" \
    --public-key-material "fileb://$SSH_PUBLIC_KEY" >/dev/null
fi

group_id=$(aws ec2 describe-security-groups \
  --filters "Name=group-name,Values=$VM_NAME" \
  --query "SecurityGroups[].GroupId" --output text)
if [ -z "$group_id" ]; then
  echo "Creating security group allowing ssh from $SSH_CIDR"
  group_id=$(aws ec2 create-security-group --group-name "$VM_NAME" \
    --description "ssh access to the agent worker" \
    --query GroupId --output text)
  aws ec2 authorize-security-group-ingress --group-id "$group_id" \
    --protocol tcp --port 22 --cidr "$SSH_CIDR" >/dev/null
fi

echo "Launching $INSTANCE_TYPE with a ${DISK_GB}GB disk..."
disk="DeviceName=/dev/sda1,Ebs={VolumeSize=$DISK_GB,VolumeType=gp3}"
instance=$(aws ec2 run-instances \
  --image-id "$IMAGE" \
  --instance-type "$INSTANCE_TYPE" \
  --key-name "$VM_NAME" \
  --security-group-ids "$group_id" \
  --block-device-mappings "$disk" \
  --metadata-options "HttpTokens=required" \
  --user-data "file://$here/agent-worker.yaml" \
  --tag-specifications \
  "ResourceType=instance,Tags=[{Key=Name,Value=$VM_NAME}]" \
  "ResourceType=volume,Tags=[{Key=Name,Value=$VM_NAME}]" \
  --query "Instances[0].InstanceId" --output text)
aws ec2 wait instance-running --instance-ids "$instance"
ip=$(public_ip "$instance")
echo "Instance $instance is up at $ip"

wait_for_ssh "$ip"

echo "Waiting for cloud-init to finish (several minutes)..."
ssh "${SSH_OPTS[@]}" "ubuntu@$ip" "cloud-init status --wait" ||
  echo "WARNING: cloud-init reported a problem; see" \
    "/var/log/provision-agent-worker.log on the VM"

echo "Installing agent instructions:"
# AGENTS.md and CLAUDE.md apply to every repo under ~/agents-work.
rsync -a --exclude .git -e "ssh ${SSH_OPTS[*]}" \
  "$here/" "ubuntu@$ip:agents-work/agent-worker-vm/"
ssh "${SSH_OPTS[@]}" "ubuntu@$ip" \
  "cd agents-work && ln -sf agent-worker-vm/AGENTS.md agent-worker-vm/CLAUDE.md ."

echo
echo "The worker is ready and running. Log in with:"
echo "  $here/ssh.sh"
echo "It has no GitHub access yet; see the README for how to set that up."
echo "It is billed by the second while running. Stop it with:"
echo "  $here/stop.sh"
