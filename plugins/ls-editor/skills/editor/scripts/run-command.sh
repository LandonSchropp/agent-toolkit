#!/usr/bin/env bash

set -euo pipefail

source "$(dirname "$0")/../lib/editor.sh"

function print_help() {
  echo "Usage: run-command.sh --command '<command>' --name <name> [--background]"
  echo
  echo "Opens '<command>' in a new herdr tab named <name>, in the calling pane's"
  echo "workspace, then blocks until the tab closes. The command runs as the tab's"
  echo "only process, so the tab closes as soon as it exits, and the command"
  echo "persists its own result. The tab opens in the background. Must run inside"
  echo "herdr."
  echo
  echo "Exits with <command>'s own exit code once the tab closes, or 1 if the tab"
  echo "is closed before <command> finishes."
  echo
  echo "With --background, prints the tab's ID and exits 0 immediately, which says"
  echo "nothing about how <command> went. The tab still closes when it exits."
  echo
  echo "Options:"
  echo
  echo "  --command '<command>'   Command to run, given as a single string."
  echo "  --name <name>           Name for the new tab's label."
  echo "  --background            Return the tab's ID without waiting for the tab to close."
  echo "  --help                  Show this help message and exit."
}

command=""
name=""
background=false

while [[ $# -gt 0 ]]; do
  case "$1" in
  --help)
    print_help
    exit 0
    ;;
  --command)
    command="$2"
    shift 2
    ;;
  --name)
    name="$2"
    shift 2
    ;;
  --background)
    background=true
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

if [[ -z "$command" ]]; then
  echo "Error: The --command flag is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

if [[ -z "$name" ]]; then
  echo "Error: The --name flag is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

# Convert the name to kebab case.
name=$(printf '%s' "$name" | tr '[:upper:] _' '[:lower:]-')

if [[ "$background" == true ]]; then
  editor_open_tab "$name" "$PWD" "$command"
  exit 0
fi

# The command's exit code, or 1 if the tab closes first.
exit_code_file="$(mktemp)"
echo 1 >"$exit_code_file"

# Close the tab when this script stops first.
tab=""
trap '[[ -z "$tab" ]] || editor_close_tab "$tab" 2>/dev/null || true' EXIT INT TERM HUP

tab="$(editor_open_tab "$name" "$PWD" "$command; echo \$? > $(printf '%q' "$exit_code_file")")"

while editor_tab_exists "$tab"; do
  sleep 0.5
done

exit "$(cat -- "$exit_code_file")"
