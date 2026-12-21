#!/usr/bin/env bash

set -euo pipefail

DATABASE="${XDG_STATE_HOME:-$HOME/.local/state}/agent-toolkit/ls-editor/reviews.db"

function print_help() {
  echo "Usage: hands-off.sh"
  echo
  echo "Lifts the commit review requirement for the current herdr workspace for four"
  echo "hours. Running it again restarts the four hours."
  echo
  echo "Options:"
  echo
  echo "  --help    Show this help message and exit."
}

while [[ $# -gt 0 ]]; do
  case "$1" in
  --help)
    print_help
    exit 0
    ;;
  *)
    echo "Error: The option $1 is invalid." >&2
    echo >&2
    print_help >&2
    exit 1
    ;;
  esac
done

if [[ -z "${HERDR_WORKSPACE_ID:-}" ]]; then
  echo "Error: Not inside a herdr workspace." >&2
  exit 1
fi

mkdir -p "$(dirname "$DATABASE")"

sqlite3 "$DATABASE" <<SQL
CREATE TABLE IF NOT EXISTS disabled_reviews (
  workspace  TEXT PRIMARY KEY NOT NULL,
  expires_at INTEGER NOT NULL
);

INSERT INTO disabled_reviews (workspace, expires_at)
VALUES ('$HERDR_WORKSPACE_ID', strftime('%s', 'now') + 4 * 3600)
ON CONFLICT (workspace) DO UPDATE SET expires_at = excluded.expires_at;
SQL
