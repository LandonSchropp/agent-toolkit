#!/usr/bin/env bash

set -euo pipefail

source "$(dirname "$0")/../lib/editor.sh"

function print_help() {
  echo "Usage: close-tab.sh --label <label>"
  echo
  echo "Closes the tab labeled <label> in the agent's workspace. Fails when no tab or"
  echo "more than one has that label."
  echo
  echo "Options:"
  echo
  echo "  --label <label>   Label of the tab to close, as the tab shows it."
  echo "  --help            Show this help message and exit."
}

label=""

while [[ $# -gt 0 ]]; do
  case "$1" in
  --help)
    print_help
    exit 0
    ;;
  --label)
    label="$2"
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

editor_require_workspace

if [[ -z "$label" ]]; then
  echo "Error: The --label flag is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

tabs="$(editor_find_tabs "$label")"

if [[ -z "$tabs" ]]; then
  echo "Error: No tab in this workspace is labeled $label." >&2
  exit 1
fi

if [[ "$tabs" == *$'\n'* ]]; then
  echo "Error: More than one tab in this workspace is labeled $label." >&2
  exit 1
fi

editor_close_tab "$tabs"
