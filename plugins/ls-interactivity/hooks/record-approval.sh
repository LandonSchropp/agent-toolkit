#!/usr/bin/env bash

set -euo pipefail

# SQLite database of approved checkouts.
DATABASE="${XDG_STATE_HOME:-$HOME/.local/state}/agent-toolkit/ls-interactivity/reviews.db"

function print_help() {
  echo "Usage: record-approval.sh --directory <path>"
  echo
  echo "Records that the user approved the pending changes in a checkout, so the"
  echo "commit hook allows a commit in that checkout built on its current HEAD. Does"
  echo "nothing before the first commit, or for the temporary repository of a 'diff'"
  echo "review."
  echo
  echo "Options:"
  echo
  echo "  --directory <path>  The checkout the user approved."
  echo "  --help              Show this help message and exit."
}

directory=""

while [[ $# -gt 0 ]]; do
  case "$1" in
  --help)
    print_help
    exit 0
    ;;
  --directory)
    directory="$2"
    shift 2
    ;;
  *)
    echo "Error: The option $1 is invalid." >&2
    echo >&2
    print_help >&2
    exit 1
    ;;
  esac
done

if [[ -z "$directory" ]]; then
  echo "Error: The --directory flag is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

cd "$directory"

if ! head="$(git rev-parse --verify --quiet HEAD)"; then
  exit 0
fi

if [[ "$(git config --get --local review.ephemeral)" == "true" ]]; then
  exit 0
fi

# Escape single quotes for SQL.
checkout="$(git rev-parse --show-toplevel)"
checkout="${checkout//\'/\'\'}"

mkdir -p "$(dirname "$DATABASE")"

sqlite3 "$DATABASE" "
  DROP TABLE IF EXISTS reviews;

  CREATE TABLE IF NOT EXISTS approvals (
    checkout TEXT NOT NULL,
    head     TEXT NOT NULL,
    PRIMARY KEY (checkout, head)
  );

  CREATE TABLE IF NOT EXISTS overrides (
    workspace   TEXT PRIMARY KEY NOT NULL,
    disabled_at INTEGER NOT NULL
  );

  INSERT OR IGNORE INTO approvals (checkout, head) VALUES ('$checkout', '$head');
"
