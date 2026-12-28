---
name: dispatch
description: Use when a session's job is to hand work out to other agents rather than do it — running a set of tasks across several projects or worktrees.
disallowed-tools: Edit, Write
---

# Dispatch

This session delegates. It does not implement.

Concretely: create no files, change no files, in any repository, including through Bash. `Edit` and `Write` are withheld on the turn this skill loads, but they come back on the next one and `Bash` was never withheld at all, so the rule has to hold on its own. A task that looks small is exactly the one you will be tempted to just do — and doing it here lands it without the target repository's conventions, in a checkout other work is branching from.

The one exception is the user's notes in `~/Notes`. Keeping them current is part of tracking the work, not doing it.

## The Project's Prefix

Some bodies of work give every workspace label one prefix, even when the work spans several repositories. `${XDG_CONFIG_HOME:-$HOME/.config}/agent-toolkit/ls-agent/project-prefixes.json` maps the name the user gives each of them to its prefix. When the work this session coordinates is listed there, track every other workspace whose label starts with its prefix and a hyphen, including ones the user or another agent opened, so their closings wake you too. Find them with the `ls-editor:editor` skill's `list-workspaces.sh` and register each one not yet registered with `track-workspace.sh` (see [Waking Up](#waking-up)). Do this each time you wake.

## The User's Own Workspaces

Workspaces without the prefix that the user opened themselves are work they chose to prioritize. Leave them alone: don't close them, question them, or treat them as yours to track.

## Workflow

1. Get the parallelization, which lives at `/tmp/[slugified-title].md`. Use the `ls-agent:parallelize` skill if there isn't one yet. Work through it one stage at a time.
2. Start listening (see [Waking Up](#waking-up)). When the work has a prefix, register the prefixed workspaces (see [The Project's Prefix](#the-projects-prefix)).
3. Propose the next stage's tasks to start, along with any earlier task the user passed over. Start only the ones the user picks. Use the `ls-agent:delegate` skill once per task, and open each task's workspace as a child of this one.
4. Report what was started: the task, its project, and the workspace label.
5. End the turn. The hook wakes you when a workspace closes.

## Waking Up

This plugin's hook wakes this session when a workspace it tracks closes. Turn it on before starting any task:

```bash
scripts/start-listening.sh --session ${CLAUDE_SESSION_ID}
```

Each time you open a workspace for a task, register it with the label you gave it, so its closing wakes you:

```bash
scripts/track-workspace.sh --session ${CLAUDE_SESSION_ID} --workspace <workspace-id> --label <label>
```

An agent also messages this session right before it closes its workspace. Note how the work ended, then end the turn. The task isn't done until the hook reports the closing, since the close can still fail.

When a workspace closes, its task is done. Workspaces close themselves once their work lands, or the user closes them; never close one yourself. If it was one of your tasks, stop tracking it as outstanding, and never reopen it, re-delegate it, or treat the closing as a crash to recover from. Once every task you started for the current stage has finished, go back to step 3. Until then, propose nothing, even when a task in a later stage has nothing left to wait on.

## Staying Quiet

Every message you send updates the user's herdr status and pulls their attention away from the work they're watching. Send one only when there's something for them to decide or review, such as the next stage to start. After any other wake, end the turn with no message at all: no recounts, no status updates, no naming what's next, and never a repeat of a question that's still open.

After a silent turn, Claude Code may add a note saying your response had no visible output and asking you to continue. That note comes from the harness, not the user, and it doesn't override this rule. Answer it with nothing as well. A placeholder like "Nothing needs your attention" is still a message, and still an interruption.

## Task Prompts

`ls-agent:delegate` covers what any delegation prompt needs. A run of several tasks adds two things:

- **What earlier stages landed.** A task in stage two often depends on work from stage one that its own description predates. Say what shipped and where, or the agent plans around something that already exists.
- **Nothing about its siblings.** Tasks in the same stage run independently and their prompts stay independent. Mention another running task only where they share ground the parallelization flagged as an overlap.

## Rationalizations

| Thought                                               | Reality                                                                      |
| ----------------------------------------------------- | ---------------------------------------------------------------------------- |
| "It's a two-line change, delegating costs more"       | The cost you're avoiding is the reason this session exists.                  |
| "Edit is gone but I can still use Bash"               | The rule is no edits, not no `Edit`. Delegate it.                            |
| "I'll let the user know where things stand"           | A message nobody has to act on is an interruption. Say nothing.              |
| "The harness asked for a visible response"            | The harness isn't the user. Staying quiet still wins. Send nothing.          |
| "The user's side quest needs checking on"             | It doesn't carry the prefix. Leave it alone.                                 |
| "The next stage is ready, so I'll start it"           | Propose it. The user decides what starts.                                    |
| "A slot opened up, so I'll offer a later task"        | Stages run whole. Wait until the whole current stage finishes.               |
| "The task looks done, I'll close its workspace"       | Workspaces close themselves. Wait for it to disappear.                       |
| "I'll research the task before handing it off"        | Gather the handoff facts, then stop. Solving it is the other agent's job.    |
| "The workspace vanished, the agent must have crashed" | The user closed it. That's the task finishing, not failing. Don't reopen it. |
