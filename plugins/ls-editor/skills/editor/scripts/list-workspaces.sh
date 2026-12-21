#!/usr/bin/env bash

set -euo pipefail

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

agents="$(
  herdr agent list |
    jq --compact-output '[.result.agents[] | select(.agent == "claude") |
      {workspace: .workspace_id, session: .agent_session.value, path: .cwd}]'
)"

herdr workspace list | jq --raw-output '.result.workspaces[].workspace_id' |
  while read -r workspace; do
    herdr workspace get "$workspace" |
      jq --compact-output --argjson agents "$agents" '.result.workspace | {
        workspace: .workspace_id,
        label,
        project: .tokens.project,
        agents: [.workspace_id as $id | $agents[] | select(.workspace == $id) | {session, path}]
      }'
  done
