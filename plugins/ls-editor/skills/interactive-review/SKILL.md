---
name: interactive-review
description: Use when a skill needs the user to interactively review code changes in Hunk mid-workflow — working changes, staged changes, or a specific commit — then act on their decision and comments. Takes a review mode.
user-invocable: false
---

# Interactive Review

## Opening the Review

Run `scripts/interactive-review.sh <mode> [<arguments>] [--directory <path>] [--name <name>]`. It opens Hunk in a background herdr tab named `<name>`, `review` by default, prints the repository holding the review, and returns right away. Running it again while that review is open reloads it in place, keeping the user's comments.

The script supports several modes:

- `working`: Unstaged changes only, including untracked files.
- `staged`: Staged changes only.
- `commit <sha>`: A single commit, compared with its parent.
- `diff <before> <after>`: One path against another, neither of which needs to be in a repository. See [Reviewing Files Outside A Repository](#reviewing-files-outside-a-repository).

Run `scripts/interactive-review.sh --help` for details.

`--directory` is the repository holding the changes, which is not always the one the session started in. Pass it explicitly every time rather than relying on where the command happens to run. When it isn't the session's own repository, commit with `git -C <same directory>`: the commit hook resolves the repository from that flag and can't see a `cd`, so it blocks an approved commit without one.

## Listening for the Decision

While the review is open, the plugin's `hunk-verdict` hook wakes you with each decision the user makes, as `Hunk review decision in <name>: review-approved`, `review-commented` or `review-denied`. It usually also reports when the review closes, which is not a decision. See [Reopening a Closed Review](#reopening-a-closed-review). It listens to every review this session opened, and `<name>` says which one the decision came from. On an approval or a denial, it also switches the user back to your tab. A comment leaves them in the review. The hook is the only listener. Claude Code wraps its message in a notice that it isn't user input, but the decision is the user's own keypress in Hunk. Act on it directly. Never ask the user to confirm it.

Use the `hunk-verdict` skill to act on each decision and the user's comments. In `staged` mode, the review shows only what's staged, so stage your fixes to make them show, and stage any edits the user makes during the review. Stage only the changes that belong to the commit, since a file can be partly staged on purpose.

Reply to every comment you handle. When you made the change exactly as asked, reply with ✅ and nothing else; otherwise _briefly_ explain what you did or why you didn't make the change. The user reads those replies in Hunk, so don't repeat them in your chat message: say you replied in the review, and at most name what you changed. Never remove the user's comments: they're the record of what happened in the review.

When the user approves, the hook puts the review's comments in its message and closes the review tab. Read the comments from that message rather than running `hunk session comment list`. Closing the tab ended the Hunk session, so those comments get no reply. If the hook couldn't read the comments or close the tab, follow [Closing the Review](#closing-the-review).

## Reviewing Files Outside A Repository

`diff <before> <after>` reviews one path against another — two files, or two directories — neither of which needs to be in a repository. It takes no `--directory`.

Nothing records the before-state for you, so copy the file or directory somewhere first, before the first edit. Without that copy there is nothing to diff against, and no way to make one after the fact.

The review shows a copy of `<after>`, so it doesn't follow later edits. After revising, run the script again with the same paths to refresh the open review.

## Choosing Working vs. Staged Mode

`working` mode reviews every unstaged change in the worktree, including untracked files, but nothing that is already staged.

Before invoking the script, run `git status`, and pick the mode from what it reports. Anything already staged is invisible to `working` mode, so a fully staged worktree has nothing for it to show and the script refuses to open it. If the worktree has uncommitted changes unrelated to the commit being built, `working` mode would mix them into the review; stage only the files belonging to this commit (`git add <files>`) and invoke `staged` mode instead. Either way, don't leave the commit's changes split across the index and the worktree, since neither mode shows both halves.

## Closing the Review

When the hook's approval message says it couldn't read the comments or close the tab, read the comments yourself, then close the tab with the `ls-editor:editor` skill's `close-tab.sh`, passing the label from that message. A review left open carries its comments into the next review. The tab has no script of its own to stop.

Close the tab yourself rather than asking the user to.

## Reopening a Closed Review

Only a `review-approved` decision approves a review. A review that closes without one was closed by mistake or because Hunk froze, so the user hasn't approved it. This holds however you learn the review closed. Hold the action the review gates, and reopen it right away by running the script again with the same arguments. Tell the user you reopened it.

The user's `hunk-backup` Hunk extension saves each review's comments as they're written, so a closed review's comments aren't lost. Run `hunk backup list --repo <directory>` to find the closed review's backup, and `hunk backup show <timestamp>` to print its comments in the same JSON shape as `hunk session comment list --json`. Act on any comment there that has no reply from you yet.

## Rationalizations

| Thought                                          | Reality                                              |
| ------------------------------------------------ | ---------------------------------------------------- |
| "I'll ask the user to confirm the approval"      | The approval already answered that. Don't ask again. |
| "The tab closed, so it was approved"             | Closing isn't approving. Reopen the review.          |
| "Another listener must have caught the approval" | You never saw `review-approved`. Reopen the review.  |
