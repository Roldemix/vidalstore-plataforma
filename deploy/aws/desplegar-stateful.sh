#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
REGION="${AWS_DEFAULT_REGION:-us-east-1}"
ARCHIVE="$(mktemp)"
trap 'rm -f "$ARCHIVE"' EXIT

tar -czf "$ARCHIVE" -C "$ROOT_DIR" \
  deploy/aws/datos deploy/aws/mq postgres/init.sql \
  rabbitmq/cluster.conf rabbitmq/definiciones.conf rabbitmq/definitions.json
ARCHIVE_B64="$(base64 -w0 "$ARCHIVE")"

instance_id() {
  local id
  id="$(aws ec2 describe-instances --region "$REGION" \
    --filters "Name=tag:Name,Values=vidalstore-$1" "Name=instance-state-name,Values=running" \
    --query 'Reservations[0].Instances[0].InstanceId' --output text)"
  [[ -n "$id" && "$id" != "None" ]] || {
    echo "vidalstore-$1 no esta en ejecucion" >&2
    return 1
  }
  printf '%s' "$id"
}

run_on() {
  local host="$1" remote="$2" id command_id status
  id="$(instance_id "$host")"
  command_id="$(aws ssm send-command --region "$REGION" \
    --document-name AWS-RunShellScript --instance-ids "$id" \
    --comment "stateful deployment ${GITHUB_SHA:-local}" --timeout-seconds 900 \
    --parameters "{\"commands\":[\"$remote\"]}" \
    --query Command.CommandId --output text)"
  for _ in $(seq 1 180); do
    status="$(aws ssm get-command-invocation --region "$REGION" \
      --command-id "$command_id" --instance-id "$id" --query Status --output text 2>/dev/null || echo Pending)"
    case "$status" in Success|Failed|TimedOut|Cancelled) break;; esac
    sleep 5
  done
  aws ssm get-command-invocation --region "$REGION" \
    --command-id "$command_id" --instance-id "$id" \
    --query '[StandardOutputContent,StandardErrorContent]' --output text || true
  [[ "$status" == Success ]] || {
    echo "vidalstore-$host: $status" >&2
    return 1
  }
}

archive_command="install -d -m 700 /opt/vidalstore/infra && printf '%s' '$ARCHIVE_B64' | base64 -d | tar -xz -C /opt/vidalstore/infra"
for host in datos mq-1 mq-2 mq-3; do
  run_on "$host" "$archive_command"
done

run_on datos "bash /opt/vidalstore/infra/deploy/aws/datos/desplegar.sh"

for spec in "mq-1 1 10.0.21.10" "mq-2 2 10.0.22.10" "mq-3 3 10.0.21.11"; do
  read -r host number ip <<< "$spec"
  run_on "$host" "NODE_NUMBER=$number PRIVATE_IP=$ip bash /opt/vidalstore/infra/deploy/aws/mq/preparar.sh"
done

for spec in "mq-1 1" "mq-2 2" "mq-3 3"; do
  read -r host number <<< "$spec"
  run_on "$host" "NODE_NUMBER=$number bash /opt/vidalstore/infra/deploy/aws/mq/activar.sh"
done

run_on mq-1 "bash /opt/vidalstore/infra/deploy/aws/mq/crear-topics.sh"
