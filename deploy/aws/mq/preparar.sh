#!/usr/bin/env bash
set -euo pipefail

NODE_NUMBER="${NODE_NUMBER:?NODE_NUMBER requerido}"
PRIVATE_IP="${PRIVATE_IP:?PRIVATE_IP requerido}"
ROOT=/opt/vidalstore/infra
WORKDIR="$ROOT/deploy/aws/mq"
install -d -m 700 "$WORKDIR"
cd "$WORKDIR"

umask 077
aws ssm get-parameter --name /vidalstore/gestion.env --with-decryption \
  --query Parameter.Value --output text > .env
COOKIE="$(aws ssm get-parameter --name /vidalstore/rabbitmq-cookie --with-decryption \
  --query Parameter.Value --output text)"
printf '\nRABBITMQ_ERLANG_COOKIE=%s\n' "$COOKIE" >> .env
unset COOKIE

{
  printf 'NODE_NUMBER=%s\n' "$NODE_NUMBER"
  printf 'CONTROLLER_ID=%s\n' "$NODE_NUMBER"
  printf 'BROKER_ID=%s\n' "$((NODE_NUMBER + 3))"
  printf 'PRIVATE_IP=%s\n' "$PRIVATE_IP"
} > node.env
chmod 600 .env node.env

docker compose --env-file node.env --env-file .env config --quiet
docker compose --env-file node.env --env-file .env pull controller broker
docker compose --env-file node.env --env-file .env up -d controller
