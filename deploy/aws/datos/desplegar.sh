#!/usr/bin/env bash
set -euo pipefail

ROOT=/opt/vidalstore/infra
WORKDIR="$ROOT/deploy/aws/datos"
install -d -m 700 "$WORKDIR"
cd "$WORKDIR"

umask 077
aws ssm get-parameter --name /vidalstore/servicios.env --with-decryption \
  --query Parameter.Value --output text > .env

docker compose --env-file .env config --quiet
docker compose --env-file .env pull
docker compose --env-file .env up -d --wait --remove-orphans
