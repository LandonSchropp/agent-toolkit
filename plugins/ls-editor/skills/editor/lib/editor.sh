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

# Opens a workspace labeled <label> on the project's worktree for <branch>, creating either when it
# doesn't exist, waits for its agent to become ready, and prints the workspace's ID. It goes under
# the open workspace whose ID or label is <parent>, or at the root when <parent> is "none".
#
# Usage: editor_open_workspace <project> <branch> <label> <parent>
function editor_open_workspace() {
  local project="$1" branch="$2" label="$3" parent="$4"
  local timeout_seconds=30 repository second workspace="" pane=""

  repository="$(herdr-project list --json | jq --raw-output --arg name "$project" \
    'first(.[] | select(.name == $name) | .path) // empty')"

  if [[ -z "$repository" ]]; then
    echo "Error: The project $project is not configured. Run 'herdr-project list' to see the projects." >&2
    return 1
  fi

  if [[ "$parent" == "none" ]]; then
    parent=""
  else
    parent="$(herdr workspace list | jq --raw-output --arg parent "$parent" \
      '.result.workspaces[] | select(.workspace_id == $parent or .label == $parent) | .workspace_id')"

    if [[ -z "$parent" || "$parent" == *$'\n'* ]]; then
      echo "Error: The parent $4 doesn't match exactly one open workspace." >&2
      return 1
    fi
  fi

  herdr-project open --project "$project" --worktree "$branch" --no-focus

  for ((second = 0; second < timeout_seconds; second++)); do
    workspace="$(herdr worktree list --cwd "$repository" | jq --raw-output --arg branch "$branch" \
      'first(.result.worktrees[] | select(.branch == $branch) | .open_workspace_id // empty) // empty')"

    if [[ -n "$workspace" && -n "$parent" ]]; then
      herdr-group nest --workspace "$workspace" --parent "$parent" >&2 || true
      parent=""
    fi

    if [[ -n "$workspace" ]]; then
      pane="$(herdr agent list | jq --raw-output --arg id "$workspace" \
        'first(.result.agents[] | select(.workspace_id == $id) | .pane_id) // empty')"

      [[ -z "$pane" ]] || break
    fi

    sleep 1
  done

  if [[ -z "$workspace" ]]; then
    echo "Error: No workspace opened for $branch in $project within ${timeout_seconds}s." >&2
    return 1
  fi

  if [[ -z "$pane" ]]; then
    echo "Error: Workspace $workspace opened, but no agent started for $branch in $project within ${timeout_seconds}s." >&2
    return 1
  fi

  herdr workspace rename "$workspace" "$label" >/dev/null

  if ! herdr agent wait "$pane" --until idle --timeout "$((timeout_seconds * 1000))" >/dev/null; then
    echo "Error: The agent in pane $pane was not ready within ${timeout_seconds}s." >&2
    return 1
  fi

  # Wait for the idle agent to accept prompts.
  sleep 8

  echo "$workspace"
}

# Prints the path of the linked Git worktree the agent's workspace is open on, or nothing when it
# isn't on one.
function editor_worktree() {
  local response

  if ! response="$(herdr worktree list --workspace "$(editor_workspace)" 2>&1)"; then
    [[ "$response" == *'"not_git_worktree"'* ]] && return
    echo "$response" >&2
    return 1
  fi

  jq --raw-output --arg workspace "$(editor_workspace)" \
    '.result.worktrees[] | select(.open_workspace_id == $workspace and .is_linked_worktree) | .path' <<<"$response"
}

# Closes the agent's workspace, removing its linked worktree first when it's on one. Fails without
# closing the workspace when the worktree is dirty.
function editor_close_workspace() {
  local worktree

  worktree="$(editor_worktree)" || return 1

  if [[ -n "$worktree" ]]; then
    git -C "$worktree" worktree remove "$worktree" || return 1
  fi

  herdr workspace close "$(editor_workspace)"
}

# Opens <page>, a local file or web address, in a background browser tab, or reloads the tab showing
# it.
function editor_open_page() {
  /Applications/Sheprd.app/Contents/MacOS/sheprd browser open "$1"
}
