# shellcheck shell=bash
# Settings shared by the worker scripts. Sourced, not run.

# The worker lives in a personal AWS account. Always use that account's own
# profile, whatever AWS_PROFILE is set to for other work.
export AWS_PROFILE=${WORKER_AWS_PROFILE:-agent-worker}
export AWS_REGION=${WORKER_AWS_REGION:-eu-north-1}
export AWS_PAGER=""

VM_NAME=agent-worker
# The public address changes each time the instance is started, so the host
# key is recorded under the worker's name.
SSH_OPTS=(-o StrictHostKeyChecking=accept-new -o HostKeyAlias="$VM_NAME"
  -o ConnectTimeout=10)

# ID of the worker instance, or nothing if there isn't one.
instance_id() {
  aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=$VM_NAME" \
    "Name=instance-state-name,Values=pending,running,stopping,stopped" \
    --query "Reservations[].Instances[].InstanceId" --output text
}

# ID of the worker instance; exits if there isn't one.
require_instance_id() {
  local id
  id=$(instance_id)
  if [ -z "$id" ]; then
    echo "No worker instance in $AWS_REGION (profile $AWS_PROFILE)." >&2
    exit 1
  fi
  echo "$id"
}

instance_state() {
  aws ec2 describe-instances --instance-ids "$1" \
    --query "Reservations[0].Instances[0].State.Name" --output text
}

public_ip() {
  aws ec2 describe-instances --instance-ids "$1" \
    --query "Reservations[0].Instances[0].PublicIpAddress" --output text
}

wait_for_ssh() {
  local ip=$1
  local attempts=0
  echo "Waiting for ssh on $ip..."
  until ssh "${SSH_OPTS[@]}" "ubuntu@$ip" true 2>/dev/null; do
    attempts=$((attempts + 1))
    if [ "$attempts" -ge 30 ]; then
      echo "Can't ssh to ubuntu@$ip. The instance is still running and" \
        "being billed: stop it with stop.sh" >&2
      exit 1
    fi
    sleep 10
  done
}
