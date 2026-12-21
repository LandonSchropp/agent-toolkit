---
name: hands-off
description: Use when the user wants a scoped change carried all the way to draft pull requests with their feedback addressed, without stopping for review along the way.
disable-model-invocation: true
---

# Hands-Off

Carry an agreed scope to draft pull requests whose feedback is all addressed, without stopping for the user. The user reviews the finished pull requests at the end, so ask them something only when the scope doesn't answer it.

## Start

1. Run `scripts/hands-off.sh`. It lifts the commit review requirement for this workspace for four hours. If the commit hook blocks a commit later, run it again.
2. Use the plan the user approved in this session as the scope. When there isn't one, create it with the `ls-agent:plan` skill. Its review is the only approval before hands-on.

## Scope

The approved plan's commits and pull requests are the scope. Make every change they call for without asking, including fixes for CI failures and feedback within the plan's files. When the work needs something the plan doesn't cover, such as new behavior or a file the plan never touches, ask the user. Keep working on the rest of the scope while you wait for their answer.

## Commits

Follow the commit process from `ls-agent:instructions` without the interactive review, since invoking this skill lifted it.

## Pull Requests

Open the plan's pull requests as drafts, using the `ls-git:stacked-pull-requests` skill when there's more than one. Start each description with a visual overview that GitHub renders, such as a Mermaid diagram of the flow or a before-and-after table, followed by a few sentences on what changed and why. When a later fix changes what a pull request does, update its description.

## Feedback

Once the pull requests are open, babysit them with the `ls-git:babysit` skill. Handle everything it reports, deciding each comment yourself through the `ls-git:pull-request-feedback` skill. Log each comment and what you did about it for the hands-on reply.

## Hands-On

Switch to hands-on once every pull request's checks pass and none has unanswered feedback.

1. Run `scripts/hands-on.sh`.
2. End your reply with a link to each pull request, followed by its log of feedback and what you did about each item.

From then on, keep babysitting the pull requests, and work through any feedback that arrives with the user. Leave them as drafts, and offer to post them for review only after the user has reviewed them.
