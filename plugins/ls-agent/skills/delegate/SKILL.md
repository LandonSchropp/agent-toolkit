---
name: delegate
description: Use when work belongs in a different session, such as a task in another repository or one that needs its own worktree. Also use before creating or changing a skill, to decide which repository it lives in.
---

# Delegate

Hand a task to another Claude Code session, running inside herdr on the user's Mac.

## Choosing the Target

Pick the project the task belongs to. When that isn't clear, ask the user.

Default to a fresh worktree so the work lands on its own branch. Use the `ls-editor:open-workspace` skill, which returns the workspace ID.

Send to an already-running agent only when the user asks, or when the task needs that session's state. Find its workspace with the `ls-editor:editor` skill's `list-workspaces.sh`, matching an agent's `path`: the project path for its main checkout, or `~/.herdr/worktrees/<project>/` for a worktree, whose last segment is the branch name slugified. When the task names the workspace by its project, match its `project` instead. Look the workspace up each time, since workspace IDs change. The script works from any terminal on the Mac, inside herdr or not.

## Skills

A skill goes to the repository it is already in. A new one goes to `personal-agent-toolkit` when it's about managing the user's personal life or shouldn't be in a public repository, `agent-toolkit` when it's the user's own engineering tooling, and `babylist/claude-plugins` when it's for work.

## Writing the Prompt

The receiving agent has none of this conversation, and you won't see its replies. A prompt saying "turn what we just did into a skill" is worthless to it. State, in the task's own terms:

- What the task is, in full. Where it came from a Linear issue, give the issue's URL rather than repeating its contents.
- What already happened that the agent needs to know, and where: repository, files, commits.
- What you have and have not already changed yourself, so it doesn't redo or undo work.

Pass the task through as the user gave it. Don't reinterpret it, improve it, or decide it needs less than it asks for.

Then tell the agent:

- That the user did not read the prompt and that it should proceed on its best judgment, or it stalls waiting on an answer. Leave this out of a prompt the user carries over, since they will have read it.
- To follow its own repository's conventions and review process rather than anything inferred from your prompt.
- To run `ls-agent:plan` before starting on the task, unless the task would fit in a single commit. Skip planning for those and implement directly.
- To message its parent session right before it closes its own workspace. The message names the workspace by its label, says it's closing and how the work ended, and says no reply is needed. The agent looks the parent up at that point, since the user can move workspaces. `herdr-group list --json` gives the `parent` of `$HERDR_WORKSPACE_ID`, the `ls-editor:editor` skill's `list-workspaces.sh` gives the session there, and the `ls-agent:delegate` skill's `session-name.sh` gives the name to send to. When there's no parent or its session can't be reached, the agent closes without sending.

## Sending

Send the prompt with the `SendMessage` tool. It arrives labeled with this session's name, so the receiver knows another agent sent it. Get the receiving session's name from its agent's `session` in that workspace, then confirm `ListAgents` shows it:

```bash
scripts/session-name.sh --session <id>
```

The send returns as soon as the message is delivered. A delegated task usually outlasts the turn that sent it, so waiting strands this session for nothing. `notify_when_idle` is for the rare short task whose result decides what you do next.

A session in a different permission mode holds cross-session messages until the user approves them, and they can expire. When the send result or a later `[Cross-session delivery notice]` says the message was held, tell the user to approve it in that workspace.

When `session-name.sh` fails, `ListAgents` doesn't show its name, or the session refuses the message, print the prompt as a fenced code block for the user to carry over instead.

## Telling the User

Delegation is final. Say what was sent and where, then stop — never tell the user the agent will "report back" or "let you know" when it's done. The agent sends only a closing message, and only to its parent session. The user checks its progress by watching its workspace directly.

## Rationalizations

| Thought                                        | Reality                                                                           |
| ---------------------------------------------- | --------------------------------------------------------------------------------- |
| "It's a two-line change, I'll just do it here" | Then it lands without the target's conventions. Delegate it.                      |
| "I'll wait for the agent's turn to finish"     | The turn is the agent's, and its reply is the user's. Send it and move on.        |
| "I'll reference what we just did"              | The receiving agent was not here. Spell it out.                                   |
| "I'll reuse the running agent, it's faster"    | A fresh worktree keeps the work on its own branch. Reuse only when asked.         |
| "I'll paste in the Linear issue's description" | Give the URL. The agent reads the issue itself; the issue is the source of truth. |
| "I'll say it'll report back when it's done"    | Delegation is final. The agent sends only a closing message, to its parent.       |
