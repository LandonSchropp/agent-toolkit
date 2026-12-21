#!/usr/bin/env bash

set -euo pipefail

DATABASE="${XDG_STATE_HOME:-$HOME/.local/state}/agent-toolkit/ls-editor/reviews.db"

if [[ -z "${HERDR_ENV:-}" ]]; then
  echo "Error: This command can only be run within herdr." >&2
  exit 1
fi

if [[ -z "${HERDR_WORKSPACE_ID:-}" ]]; then
  echo "Error: Not inside a herdr workspace." >&2
  exit 1
fi

mkdir -p "$(dirname "$DATABASE")"

sqlite3 "$DATABASE" <<SQL
DROP TABLE IF EXISTS overrides;

CREATE TABLE IF NOT EXISTS disabled_reviews (
  workspace  TEXT PRIMARY KEY NOT NULL,
  expires_at INTEGER NOT NULL
);

INSERT INTO disabled_reviews (workspace, expires_at)
VALUES ('$HERDR_WORKSPACE_ID', strftime('%s', 'now') + 3600)
ON CONFLICT (workspace) DO UPDATE SET expires_at = excluded.expires_at;
SQL
