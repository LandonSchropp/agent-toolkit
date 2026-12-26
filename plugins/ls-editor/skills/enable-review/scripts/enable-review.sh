#!/usr/bin/env bash

set -euo pipefail

source "$(dirname "$0")/../../editor/lib/editor.sh"

DATABASE="${XDG_STATE_HOME:-$HOME/.local/state}/agent-toolkit/ls-editor/reviews.db"

editor_require_workspace

# No database means nothing was ever disabled, so review is already required.
if [[ ! -f "$DATABASE" ]]; then
  echo "Commit review is already enabled for this workspace."
  exit 0
fi

sqlite3 "$DATABASE" <<SQL
DELETE FROM disabled_reviews
WHERE workspace = '$(editor_workspace)';
SQL
