# shellcheck shell=bash

# Functions for the editor the agent runs in.

# Prints the ID of the agent's workspace, or nothing outside one.
function editor_workspace() {
  echo "${HERDR_WORKSPACE_ID:-}"
}

# Exits with an error outside a workspace.
function editor_require_workspace() {
  if [[ -z "$(editor_workspace)" ]]; then
    echo "Error: Not inside a herdr workspace." >&2
    exit 1
  fi
}
