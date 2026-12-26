#!/usr/bin/env bash

set -euo pipefail

source "$(dirname "$0")/../../editor/lib/editor.sh"

DATABASE="${XDG_STATE_HOME:-$HOME/.local/state}/agent-toolkit/ls-editor/reviews.db"

editor_require_workspace

mkdir -p "$(dirname "$DATABASE")"

sqlite3 "$DATABASE" <<SQL
DROP TABLE IF EXISTS overrides;

CREATE TABLE IF NOT EXISTS disabled_reviews (
  workspace  TEXT PRIMARY KEY NOT NULL,
  expires_at INTEGER NOT NULL
);

INSERT INTO disabled_reviews (workspace, expires_at)
VALUES ('$(editor_workspace)', strftime('%s', 'now') + 3600)
ON CONFLICT (workspace) DO UPDATE SET expires_at = excluded.expires_at;
SQL
