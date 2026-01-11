#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${1:-"$ROOT_DIR/.env"}"
BUCKET="${2:-}"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Env file not found: $ENV_FILE" >&2
  exit 1
fi

if [[ -z "$BUCKET" ]]; then
  echo "Usage: $0 [path/to/.env] <bucket-name>" >&2
  exit 1
fi

set -a
source "$ENV_FILE"
set +a

TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BASE_BACKUP_DIR="${MINIO_BACKUP_DIR:-$ROOT_DIR/backup-scripts/backups/minio}"
BACKUP_DIR="${BASE_BACKUP_DIR}/${BUCKET}/${TIMESTAMP}"
mkdir -p "$BACKUP_DIR"

NETWORK_NAME="${COMPOSE_NETWORK:-infra_net}"

docker run --rm \
  --network "$NETWORK_NAME" \
  -v "$BACKUP_DIR":/backup \
  -e "MINIO_ROOT_USER=$MINIO_ROOT_USER" \
  -e "MINIO_ROOT_PASSWORD=$MINIO_ROOT_PASSWORD" \
  minio/mc:latest \
  /bin/sh -c "\
    mc alias set local http://infra_minio:9000 \$MINIO_ROOT_USER \$MINIO_ROOT_PASSWORD >/dev/null && \
    mc mirror --overwrite local/${BUCKET} /backup"

echo "MinIO bucket '${BUCKET}' mirrored to $BACKUP_DIR"
