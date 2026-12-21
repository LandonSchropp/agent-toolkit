#!/usr/bin/env bash

set -euo pipefail

DATABASE="${XDG_STATE_HOME:-$HOME/.local/state}/agent-toolkit/ls-editor/reviews.db"

function print_help() {
  echo "Usage: hands-on.sh"
  echo
  echo "Restores the commit review requirement for the current herdr workspace."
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

# No database means review was never lifted, so it's already required.
if [[ ! -f "$DATABASE" ]]; then
  exit 0
fi

sqlite3 "$DATABASE" <<SQL
DELETE FROM disabled_reviews
WHERE workspace = '$HERDR_WORKSPACE_ID';
SQL
