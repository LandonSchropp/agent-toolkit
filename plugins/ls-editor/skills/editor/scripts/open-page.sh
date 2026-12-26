#!/usr/bin/env bash

set -euo pipefail

source "$(dirname "$0")/../lib/editor.sh"

function print_help() {
  echo "Usage: open-page.sh --page <path-or-url>"
  echo
  echo "Opens a local HTML or Markdown file, or a web address, in a background browser"
  echo "tab of the caller's workspace. Opening the same page again reloads its tab."
  echo
  echo "Options:"
  echo
  echo "  --page <path-or-url>   File path or http(s) address to open."
  echo "  --help                 Show this help message and exit."
}

page=""

while [[ $# -gt 0 ]]; do
  case "$1" in
  --help)
    print_help
    exit 0
    ;;
  --page)
    page="$2"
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

if [[ -z "$page" ]]; then
  echo "Error: The --page flag is required." >&2
  echo >&2
  print_help >&2
  exit 1
fi

editor_open_page "$page"
