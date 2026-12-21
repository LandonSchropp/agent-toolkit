---
name: editor
description: Use when a skill needs to run a command in its own tab and wait for it, such as an editor or a TUI the user works in, to list the open workspaces and the agents in them, or to show the user a page such as an HTML file, an artifact or a Devin session.
user-invocable: false
---

# Editor

## Running a Command in a Tab

Run `scripts/run-command.sh --command '<command>' --name <name>`. It opens the command in a new background tab in the agent's workspace and blocks until that tab closes. The command persists its own result: an editor saves the file it was given, so write a scratch file first and read it back after.

The script exits with the command's own exit code. Read it only when the command's success matters.

Run the script with the Bash tool's `run_in_background` and no timeout, never with `&`. Only `run_in_background` gives you a task ID to stop and a notification when the tab closes. Once it starts, tell the user in a line what opened.

### Closing the Tab

The tab you opened is yours. You put it on the user's screen, so you take it off again, and never end a turn asking them to close a window you opened.

On the normal path, the user closes the tab and the script exits with the command's result. Close it yourself as soon as you stop waiting on that result, such as when the user redirects the session or the workflow it belongs to is abandoned.

The script closes its own tab when it's stopped, so stop the script rather than closing the tab: use `TaskStop` with the task ID `run_in_background` returned.

Stop it by task ID, never by process search. `pkill -f`, `killall` and `ps | grep | xargs kill` match every workspace and session on the machine, so they kill other sessions' tabs and the user's editors too. A filter that looks scoped, like `grep "name review"`, is the worst, because that label is identical in every workspace.

A tab left over from an earlier session has no task ID. Close that one by tab ID, scoped to this workspace, since labels aren't unique across workspaces:

```bash
tab_id=$(herdr tab list --workspace "$HERDR_WORKSPACE_ID" | jq -r --arg label "<label>" '.result.tabs[] | select(.label == $label) | .tab_id')
[[ -n "$tab_id" ]] && herdr tab close "$tab_id"
```

## Listing Workspaces

Run `scripts/list-workspaces.sh`. It prints one JSON object per open workspace, with its ID, label, project and each agent's Claude Code session and working directory.

## Opening a Page

Run `scripts/open-page.sh --page <path-or-url>` to show the user a local HTML or Markdown file, or a web address, in a background tab. Tell the user in a line what you opened.
