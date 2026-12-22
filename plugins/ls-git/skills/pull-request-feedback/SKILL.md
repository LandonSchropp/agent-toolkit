---
name: pull-request-feedback
description: Use when working through review feedback on a GitHub pull request or a stack of them — reading review and inline comments one by one, discussing and making changes, replying or reacting, then pushing and re-requesting review. Trigger on "review the PR feedback", "go through the comments", "address review feedback".
---

# Pull Request Feedback

## Stacks

When the pull request is part of a stack, walk the stack from the bottom up: check out each branch in turn and run every section below for it. Before starting on a branch's comments, sync it onto its updated parent so it picks up the fixes made lower in the stack, and run the relevant tests after resolving any conflicts, before continuing the sync. Fix any conflicts or breakages the sync surfaces, from the parent or `main`, through the normal commit-and-review flow already in effect for this session, then resume the walk. Use the `ls-git:stacked-pull-requests` skill to find the stack and sync it.

No step may be skipped silently. When a step, such as checking out or syncing a branch, would disrupt running work like tests or simulations, say so and defer it until that work finishes. Before moving on to the next comment or pull request, name any step you deferred or skipped.

## Context

Resolve the pull request and repository coordinates, and read the pull request's own title and description for context before looking at any feedback:

```bash
NUMBER=$(gh pr view --json number --jq '.number')
REPO=$(gh repo view --json owner,name --jq '"\(.owner.login)/\(.name)"')
gh pr view "$NUMBER" --json title,url,body
```

## Collect the comments

Merge inline review comments and general conversation comments into one chronological list, sorted by `created_at`, tagging bot authorship:

```bash
gh api "repos/$REPO/pulls/$NUMBER/comments" --paginate --jq '[.[] | select(.in_reply_to_id == null) | {kind: "review", id, path, line, body, bot: (.user.type == "Bot"), url: .html_url, created_at}]'
gh api "repos/$REPO/issues/$NUMBER/comments" --paginate --jq '[.[] | {kind: "general", id, body, bot: (.user.type == "Bot"), url: .html_url, created_at}]'
```

Drop threads the user already resolved or answered.

## Summary

Once the branch is synced, the summary line is the first thing the user sees for the pull request, before any other output about it. Print the review status and the comment count that survived the filters above:

```bash
gh pr view "$NUMBER" --json latestReviews --jq '.latestReviews[] | "\(.author.login): \(.state)"'
```

Format it like `✅ 2 approved · ❌ 1 changes requested · 💬 9 comments`: ✅ per approving reviewer, ❌ per reviewer who requested changes, 💬 for the total comment count (inline plus general, after the filters).

## Walk the comments

The walk covers every comment that arrives while this skill is in effect, including feedback reported later by a monitor such as the `ls-git:babysit` skill's pull request monitor. Add those comments to the walk rather than handling them free-form. There's no need to re-invoke the skill, unless a compaction dropped it.

Decide each comment when the walk reaches it: with the user, or by yourself while the `ls-editor:hands-off` skill is running and hasn't switched to hands-on. Never decide or batch comments ahead of time, and never fold them into a plan, including one from `ls-agent:plan`.

For each comment, in order:

1. Print the comment in this format. Brevity instructions, such as a concise output style, never override it.

   ```markdown
   <summary line, the first time the walk reaches this pull request>

   Comment <index> / <total> (<pull request>):

   > <comment body>

   <short recommendation>

   <proposed change>
   ```

   - **Person's comment:** Quote the body verbatim. When it's long or complex and the user wants brevity, the blockquote may hold a summary instead, starting with "(summarized)" and ending with a link to the full comment.
   - **Bot's comment:** Reformat the body as clean, readable Markdown in place of the blockquote. If it opens with a title, print the title as a bold heading, then the rest as plain paragraphs and lists. Strip HTML tags such as `<details>` and `<summary>` but keep their contents, so a collapsed section becomes a bold label from its `<summary>` followed by its contents. Keep every point the bot made, in its own words.

   Keep the recommendation and proposed change short, and leave out how it affects pull requests higher in the stack.

2. Decide what to do about it, discussing it with the user unless hands-off is running, and make any needed changes. Changes follow the normal commit-and-review flow already in effect for this session.
3. Draft a reply for the user to approve or edit, or ask whether to react or move on. While hands-off is running, choose the reply, reaction or move-on yourself and post it without asking:
   - **Reply has any text in it** (even alongside an emoji): post it as a reply, not a reaction. If it refers to a code change, push that change first.
     - Review comment: `gh api "repos/$REPO/pulls/$NUMBER/comments/<id>/replies" -f body="..."`
     - General comment: `gh pr comment "$NUMBER" --body "..."`
   - **Reply is only an emoji**: post it as a reaction. Map to GitHub's fixed reaction set: 👍 → `+1`, 👎 → `-1`, 😄/😆/😂 → `laugh`, 😕/😐 → `confused`, ❤️/😍 → `heart`, 🎉/🥳 → `hooray`, 🚀 → `rocket`, 👀 → `eyes`. If it doesn't map, say so and ask for a supported emoji or a text reply instead.
     - Review comment: `gh api "repos/$REPO/pulls/comments/<id>/reactions" -f content="..."`
     - General comment: `gh api "repos/$REPO/issues/comments/<id>/reactions" -f content="..."`
   - **Move on**: no action, continue to the next comment.

4. When you replied or reacted to a bot's review comment, resolve its thread. Never resolve a person's thread. The reply is enough.

   ```bash
   THREAD=$(gh api graphql \
     -F owner="${REPO%/*}" \
     -F name="${REPO#*/}" \
     -F number="$NUMBER" \
     -f query='
       query($owner: String!, $name: String!, $number: Int!) {
         repository(owner: $owner, name: $name) {
           pullRequest(number: $number) {
             reviewThreads(first: 100) {
               nodes {
                 id
                 comments(first: 1) { nodes { databaseId } }
               }
             }
           }
         }
       }' \
     --jq '.data.repository.pullRequest.reviewThreads.nodes[]
       | select(.comments.nodes[0].databaseId == <id>)
       | .id')

   gh api graphql \
     -f id="$THREAD" \
     -f query='
       mutation($id: ID!) {
         resolveReviewThread(input: {threadId: $id}) {
           thread { isResolved }
         }
       }'
   ```

## Wrap up

1. `git push`.
2. Check CI with `gh pr checks "$NUMBER"`. Before fixing a failing check, make sure it isn't a cancelled run with a passing sibling on the same commit.
3. Re-request review only from reviewers whose latest review state (from the Summary step) isn't `APPROVED`: `gh pr edit "$NUMBER" --add-reviewer <login>`.
4. Unless hands-off is running, find the Slack thread where this pull request was posted for review: search for the pull request's URL with the `slack:slack-search` skill. If found, offer to post a reply there — using the `slack:slack-messaging` skill's conventions — letting the reviewer know it's ready for re-review. If no thread turns up, say so and move on.

## Rationalizations

| Thought                                                   | Reality                                                                           |
| --------------------------------------------------------- | --------------------------------------------------------------------------------- |
| "The reply has an emoji in it, react instead"             | Only pure-emoji replies become reactions. Any text goes in the reply body.        |
| "I'll re-request from everyone"                           | Only reviewers who haven't approved need another look.                            |
| "I'll paraphrase the comment to save space"               | Quote a person's comment verbatim, or mark a summary "(summarized)" with a link.  |
| "The concise style outranks the quoting rule"             | Brevity never overrides the format. Summarize inside it, marked and linked.       |
| "The monitor reported a new comment, I'll just handle it" | It joins the walk, in the same format. The skill is still in effect.              |
| "Syncing would disrupt the running sims, I'll skip it"    | Say so and defer it until they finish. Name every deferred step before moving on. |
| "I'll use my own layout for this comment"                 | Use the template, header and summary line included.                               |
| "The bot's comment should be quoted verbatim too"         | Raw HTML and dense text are unreadable. Reformat it so it reads cleanly.          |
| "Reformatting the bot's comment means I can trim it"      | Change only the layout. Keep every point the bot made, in its own words.          |
| "General comments can be replied to like review comments" | GitHub has no reply endpoint for general comments — post a new comment instead.   |
| "I'll decide them all up front and put them in the plan"  | Each comment is decided when the walk reaches it.                                 |
| "I'll describe the pull request first"                    | The summary line is the first thing the user sees for each pull request.          |
| "This rebase conflict is a detour from the walk"          | Fix it through the commit-and-review flow, then resume the walk.                  |
| "I replied to the bot, so the thread is done"             | Resolve its thread too, or it stays open as unanswered feedback.                  |
