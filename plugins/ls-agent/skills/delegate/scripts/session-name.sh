#!/usr/bin/env bash

set -euo pipefail

readonly SESSIONS_DIRECTORY="$HOME/.claude/sessions"

function print_help() {
  echo "Usage: session-name.sh --session <id>"
  echo
  echo "Prints the name that ListAgents and SendMessage use for a Claude Code session."
  echo
  echo "Options:"
  echo
  echo "  --session <id>   Claude Code session ID to name."
  echo "  --help           Show this help message and exit."
  echo
  echo "Exits non-zero when Claude Code has not registered the session."
}

# Parse arguments
session=""

while [[ $# -gt 0 ]]; do
  case "$1" in
  --help)
    print_help
    exit 0
    ;;
  --session)
    session="$2"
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

# Validate required arguments
if [[ -z "$session" ]]; then
  echo "Error: The --session flag is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

name=$(jq --raw-output --arg id "$session" \
  'select(.sessionId == $id and .name) | .name' "$SESSIONS_DIRECTORY"/*.json)

if [[ -z "$name" ]]; then
  echo "Error: Claude Code has not registered session $session." >&2
  exit 1
fi

echo "$name"
