#!/usr/bin/env bash
set -euo pipefail

NODE_NUMBER="${NODE_NUMBER:?NODE_NUMBER requerido}"
ROOT=/opt/vidalstore/infra/deploy/aws/mq
cd "$ROOT"

docker compose --env-file node.env --env-file .env up -d --wait broker
case "$NODE_NUMBER" in
  1)
    docker compose --profile rabbit1 --env-file node.env --env-file .env pull rabbit1
    docker compose --profile rabbit1 --env-file node.env --env-file .env up -d --wait rabbit1
    ;;
  2)
    docker compose --profile rabbit2 --env-file node.env --env-file .env pull rabbit2
    docker compose --profile rabbit2 --env-file node.env --env-file .env up -d --wait rabbit2
    ;;
  3) ;;
  *) echo "NODE_NUMBER fuera de rango: $NODE_NUMBER" >&2; exit 1 ;;
esac
