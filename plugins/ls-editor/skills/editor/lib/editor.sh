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

# Opens a background tab named <name> in the agent's workspace, runs the shell command <command> in
# <directory> there, and prints the tab's ID. The tab closes when the command exits.
#
# Usage: editor_open_tab <name> <directory> <command>
function editor_open_tab() {
  local name="$1" directory="$2" command="$3" tab pane

  read -r tab pane < <(
    herdr tab create --workspace "$(editor_workspace)" --label "$name" --no-focus |
      jq --raw-output '.result.tab.tab_id + " " + .result.root_pane.pane_id'
  ) || return 1

  if ! herdr pane run "$pane" "cd $(printf '%q' "$directory") && $command; exit" >/dev/null; then
    editor_close_tab "$tab"
    return 1
  fi

  echo "$tab"
}

# Checks whether the tab with the ID <tab> is open.
function editor_tab_exists() {
  herdr tab get "$1" >/dev/null 2>&1
}

# Closes the tab with the ID <tab>.
function editor_close_tab() {
  herdr tab close "$1" >/dev/null
}

# Prints the label of the tab with the ID <tab>, or nothing when it's closed.
function editor_tab_label() {
  herdr tab get "$1" 2>/dev/null | jq --raw-output '.result.tab.label // empty' || true
}

# Moves the user to the agent's tab when they're on the tab with the ID <tab>.
function editor_return_focus() {
  if [[ "$(herdr tab get "$1" | jq --raw-output '.result.tab.focused')" == "true" ]]; then
    herdr tab focus "$HERDR_TAB_ID" >/dev/null
  fi
}

# Prints the ID of each tab labeled <label> in the agent's workspace.
function editor_find_tabs() {
  herdr tab list --workspace "$(editor_workspace)" |
    jq --raw-output --arg label "$1" '.result.tabs[] | select(.label == $label) | .tab_id'
}

# Prints one JSON object per open workspace, with its ID, label and project, and the Claude Code
# session ID and working directory of each agent in it. Works outside a workspace.
function editor_list_workspaces() {
  local agents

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
}

# Closes the agent's workspace, removing its worktree first when it owns one.
function editor_close_workspace() {
  local workspace_json

  workspace_json="$(herdr workspace get "$(editor_workspace)")"

  if jq --exit-status '.result.workspace.worktree.is_linked_worktree == true' <<<"$workspace_json" >/dev/null; then
    herdr worktree remove --workspace "$(editor_workspace)"
  else
    herdr workspace close "$(editor_workspace)"
  fi
}

# Opens <page>, a local file or web address, in a background browser tab, or reloads the tab showing
# it.
function editor_open_page() {
  /Applications/Sheprd.app/Contents/MacOS/sheprd browser open "$1"
}
