#!/usr/bin/env bash

set -euo pipefail

source "$(dirname "$0")/../../editor/lib/editor.sh"

function print_help() {
  echo "Usage: close-workspace.sh [--dry-run]"
  echo
  echo "Closes the agent's workspace. When the workspace is open on a linked Git worktree,"
  echo "removes the worktree first, and stops without closing anything if it's dirty."
  echo
  echo "Options:"
  echo
  echo "  --dry-run   Print the worktree that would be removed, if any, and exit."
  echo "  --help      Show this help message and exit."
}

dry_run=false

while [[ $# -gt 0 ]]; do
  case "$1" in
  --help)
    print_help
    exit 0
    ;;
  --dry-run)
    dry_run=true
    shift
    ;;
  *)
    echo "Error: The option $1 is invalid." >&2
    echo >&2
    print_help >&2
    exit 1
    ;;
  esac
done

editor_require_workspace

if [[ "$dry_run" == true ]]; then
  editor_worktree
else
  editor_close_workspace
fi
