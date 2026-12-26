#!/usr/bin/env bash

set -euo pipefail

source "$(dirname "$0")/../lib/editor.sh"

function print_help() {
  echo "Usage: list-workspaces.sh"
  echo
  echo "Prints one JSON object per open herdr workspace: its ID, label and project,"
  echo "and the Claude Code session ID and working directory of each agent in it."
  echo
  echo "Options:"
  echo
  echo "  --help   Show this help message and exit."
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

editor_list_workspaces
