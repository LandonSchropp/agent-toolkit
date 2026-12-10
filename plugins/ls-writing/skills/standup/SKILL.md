---
name: standup
description: Use when the user wants to write their standup update.
---

# Standup

Draft the user's reply to their team's standup threads from their last standup and their daily notes.

1. Search Slack for the user's standup replies from the past week, newest first. The user may post in more than one standup thread, so read the most recent reply in each.
2. Invoke the `ls-notes:daily-note` skill. Read today's note and every note since those replies.
3. List the candidates for Yesterday. Start with the Today items from those replies, then add the Work tasks from the notes since then that they don't cover. Personal tasks never go in the standup.
4. Ask the user which candidates they finished, which they only worked on and which they didn't get to. The user doesn't always check tasks off, so the notes alone can't answer this. In the same message, ask for blockers and live-time requests, since the daily notes don't record them.
5. Build Yesterday from the candidates the user finished or worked on. Build Today from today's Work tasks and the candidates the user didn't finish.
6. Rewrite each item as a short phrase. Use the past tense for finished items and the "-ing" form for the rest. Summarize a task's subtasks into its one line.
7. When a task has a Linear issue, end its line with the issue ID in parentheses, linked to the issue, as in `([ABC-123](https://linear.app/...))`.
8. Invoke the `ls-writing:slack-message` skill to show the draft and copy it.

The thread asks four questions: what the user did yesterday, what they're focused on today, whether they're blocked or need clarification and from whom, and whether they want live time for a demo, technical plan, AI workflow learning or decision. The reply answers them as a numbered list. Yesterday and Today hold nested items, which Slack shows as letters. Leave out any section with nothing in it.

```markdown
1. Yesterday
   1. <Finished task> ([ABC-123](https://linear.app/...))
   2. <Task worked on>
2. Today
   1. <Task in progress>
3. <Blocker>
4. <Live-time request>
```

## Rationalizations

| Thought                                    | Reality                                                                     |
| ------------------------------------------ | --------------------------------------------------------------------------- |
| "The checked-off tasks show what got done" | The user doesn't always check tasks off. Start from the last reply and ask. |
| "A personal task shows what I got done"    | The standup is for work. Leave personal tasks out.                          |
| "I can guess the blockers from the notes"  | The notes don't record them. Ask the user.                                  |
