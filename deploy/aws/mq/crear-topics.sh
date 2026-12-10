#!/usr/bin/env bash
set -euo pipefail

BROKER="vidalstore-kafka-broker-1"
BOOTSTRAP_SERVER="${KAFKA_BOOTSTRAP_SERVER:-10.0.21.10:9092}"
KAFKA_TOPICS="/opt/kafka/bin/kafka-topics.sh"

create_topic() {
  local topic="$1"
  shift
  docker exec "$BROKER" "$KAFKA_TOPICS" \
    --bootstrap-server "$BOOTSTRAP_SERVER" \
    --create --if-not-exists --topic "$topic" "$@"
}

create_topic vidalstore.compras \
  --partitions 3 --replication-factor 3 \
  --config min.insync.replicas=2 \
  --config retention.ms=604800000

create_topic vidalstore.actividad \
  --partitions 3 --replication-factor 3 \
  --config min.insync.replicas=2 \
  --config retention.ms=604800000

create_topic vidalstore.compras.dlt \
  --partitions 3 --replication-factor 3 \
  --config min.insync.replicas=2 \
  --config retention.ms=2592000000

create_topic vidalstore.actividad.dlt \
  --partitions 3 --replication-factor 3 \
  --config min.insync.replicas=2 \
  --config retention.ms=2592000000

create_topic vidalstore.catalogo \
  --partitions 3 --replication-factor 3 \
  --config min.insync.replicas=2 \
  --config cleanup.policy=compact \
  --config retention.ms=2592000000

echo "Topics Kafka creados o ya existentes."
