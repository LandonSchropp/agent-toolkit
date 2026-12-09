---
name: standup
description: Use when the user wants to write their standup update.
---

# Standup

Draft the user's reply to their team's standup thread from their daily notes.

1. Invoke the `ls-notes:daily-note` skill. Read today's note and the previous weekday's note. On a Monday, the previous weekday is Friday.
2. Build Yesterday from the previous weekday's Work tasks marked `[x]` or `[/]`, and Today from today's Work tasks. Today's note may not have its carried-forward tasks yet, so also include the previous weekday's Work tasks marked `[>]`, `[/]` or `[<]` that today's note doesn't list. Personal tasks never go in the standup.
3. Rewrite each task as a short phrase, in the past tense under Yesterday and the "-ing" form under Today. Summarize a task's subtasks into its one line.
4. When a task has a Linear issue, end its line with the issue ID in parentheses, linked to the issue, as in `([ABC-123](https://linear.app/...))`.
5. Ask the user for the blockers and live-time items, since the daily notes don't record them.
6. Invoke the `ls-writing:slack-message` skill to show the draft and copy it.

The thread asks four questions: what the user did yesterday, what they're focused on today, whether they're blocked or need clarification and from whom, and whether they want live time for a demo, technical plan, AI workflow learning or decision. The reply answers them as a numbered list. Yesterday and Today hold nested items, which Slack shows as letters. Leave out any section with nothing in it.

```markdown
1. Yesterday
   1. <Finished task> ([ABC-123](https://linear.app/...))
2. Today
   1. <Task in progress>
3. <Blocker>
4. <Live-time request>
```

## Rationalizations

| Thought                                   | Reality                                                         |
| ----------------------------------------- | --------------------------------------------------------------- |
| "Yesterday means the day before today"    | It means the previous weekday. On a Monday, read Friday's note. |
| "A personal task shows what I got done"   | The standup is for work. Leave personal tasks out.              |
| "I can guess the blockers from the notes" | The notes don't record them. Ask the user.                      |
