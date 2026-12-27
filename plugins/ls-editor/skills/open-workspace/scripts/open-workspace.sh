#!/usr/bin/env bash

set -euo pipefail

source "$(dirname "$0")/../../editor/lib/editor.sh"

readonly MAX_LABEL_LENGTH=16

function print_help() {
  echo "Usage: open-workspace.sh --project <name> --branch <branch> --label <label> --parent <parent>"
  echo
  echo "Opens a project's Git worktree as a herdr workspace, labels the workspace, waits for"
  echo "its agent to become ready, and prints the workspace id."
  echo
  echo "Options:"
  echo
  echo "  --project <name>   Project to open, as named by 'herdr-project list'."
  echo "  --branch <branch>  Branch to open or create the worktree on."
  echo "  --label <label>    Workspace label, at most $MAX_LABEL_LENGTH characters."
  echo "  --parent <parent>  Label or ID of the open workspace to nest it under, or 'none' to open"
  echo "                     it at the root."
  echo "  --help             Show this help message and exit."
}

# Parse arguments
project=""
branch=""
label=""
parent=""

while [[ $# -gt 0 ]]; do
  case "$1" in
  --help)
    print_help
    exit 0
    ;;
  --project)
    project="$2"
    shift 2
    ;;
  --branch)
    branch="$2"
    shift 2
    ;;
  --label)
    label="$2"
    shift 2
    ;;
  --parent)
    parent="$2"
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
if [[ -z "$project" ]]; then
  echo "Error: The --project flag is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

if [[ -z "$branch" ]]; then
  echo "Error: The --branch flag is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

if [[ -z "$label" ]]; then
  echo "Error: The --label flag is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

if [[ -z "$parent" ]]; then
  echo "Error: The --parent flag is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

if [[ "${#label}" -gt "$MAX_LABEL_LENGTH" ]]; then
  echo "Error: The label $label is longer than $MAX_LABEL_LENGTH characters." >&2
  echo >&2
  print_help >&2
  exit 1
fi

editor_open_workspace "$project" "$branch" "$label" "$parent"
