#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${1:-"$ROOT_DIR/.env"}"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Env file not found: $ENV_FILE" >&2
  exit 1
fi

set -a
source "$ENV_FILE"
set +a

TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_DIR="${POSTGRES_BACKUP_DIR:-$ROOT_DIR/backup-scripts/backups/postgres}"
mkdir -p "$BACKUP_DIR"

docker compose --env-file "$ENV_FILE" --project-directory "$ROOT_DIR" exec -T postgres \
  pg_dumpall -U "$POSTGRES_USER" > "$BACKUP_DIR/postgres_${TIMESTAMP}.sql"

echo "Postgres backup created at $BACKUP_DIR/postgres_${TIMESTAMP}.sql"
