---
description: Use when drafting, writing up, or opening a GitHub issue, bug report, feature request, or discussion in any repository, including one the user has no local checkout of.
---

# GitHub Issue

## Check It Isn't Already Handled

Search both, since a repository that routes features to discussions won't have them among its issues:

```bash
gh issue list --repo <owner>/<repo> --search "<terms>" --state all
gh discussion list --repo <owner>/<repo> --search "<terms>" --state all
```

Then confirm the thing being asked for doesn't already exist, which is a different question from whether it's been reported. Check the README, the changelog, and the tool's own `--help`.

Any hit ends the task. Tell the user what you found, with a link where there is one, and let them decide.

## Follow The Repository's Template

Maintainers wrote the template so reports arrive in a shape they can triage, and inventing a structure instead is the fastest way to get an issue closed. Before writing anything, find out what the repository expects, using `gh api repos/<owner>/<repo>/contents/<path>` when there's no local checkout:

- List `.github/ISSUE_TEMPLATE/` for issue forms and Markdown templates, and check the legacy `.github/ISSUE_TEMPLATE.md`.
- Read `.github/ISSUE_TEMPLATE/config.yml`. `blank_issues_enabled: false` means the maintainers expect one of the listed templates, and `contact_links` may route this kind of report somewhere else entirely.
- Check whether the repository routes this kind of report to discussions instead. The deciding evidence is `contact_links` or `CONTRIBUTING.md`, not `gh repo view <owner>/<repo> --json hasDiscussionsEnabled` on its own, since plenty of repositories enable discussions and still take feature requests as issues. When they do route it, look for a matching form in `.github/DISCUSSION_TEMPLATE/`, draft a discussion, and say so when presenting it for review.
- Read `CONTRIBUTING.md`.

Fill in every field the chosen template asks for, and delete nothing but its instructional comments. A Markdown template keeps its headings and their order. A YAML issue form has no headings of its own: each field's `label` becomes a `### <label>` heading, in the file's order, and every `required: true` field must be answered. When several templates could fit, ask the user which one.

## Write The Draft

Shape the draft as a bare title on the first line, a blank line, then the body, so the line maintainers read first goes through review too. The title is plain text, not a Markdown heading.

Keep the title to five words or fewer, not counting any prefix the template sets. It names the problem or request and leaves the explanation to the body, so write "Crash on empty config", not "The app crashes on startup when the config file exists but is empty".

Use the `ls-writing:format` skill on the prose inside the fields. The template owns the headings; never restyle them.

Never hard-wrap. In every field, write each paragraph and each list item as one unbroken line, however long, with blank lines only between blocks. GitHub renders every newline in an issue as a line break, so a wrap shows up as a ragged break mid-sentence. Fenced code blocks and quoted log output keep their own line breaks.

A person reads this. Include what a maintainer needs to act, and stop:

- Only the sections the template asks for. No extra headings.
- Give the shortest reproduction that triggers the problem, not a transcript of how it was found.
- Quote the relevant log or stack trace lines, not the whole output.
- Leave out speculation about the cause unless it was actually verified, and leave out the fix unless the user asked to propose one.
- No AI attribution, no emoji, no offers to submit a pull request the user didn't make.

## Include Screenshots

When the user mentions or provides screenshots, copy each one next to the draft and put a placeholder for it in the body where it belongs, as `<!-- TODO: Add screenshot. -->`. Read each image to place it and to write alt text that describes what it shows. Keep a list of the screenshots in placeholder order, each with its alt text, since the upload replaces the placeholders in that order. When the user mentions screenshots without giving paths, take as many of the newest files in `~/Screenshots` as they mentioned. Name the ones you picked when presenting the draft.

## Get Approval

Write the draft to a scratch file, plus an empty file to diff it against. Use the `ls-interactivity:interactive-review` skill in `diff <empty file> <draft>` mode.

When the user approves, create the issue, first making any small fixes their comments ask for. When they deny, revise the draft using their comments and review it again.

Submit the issue only after the user explicitly approves the draft. A review that closes without an approval hasn't approved anything, so reopen it as the `ls-interactivity:interactive-review` skill describes.

## Create It

Split the approved draft with `head -n 1 <draft>` for the title and `tail -n +3 <draft> > <body>` for the body. Keep the body file next to the screenshots. Run `gh` from that directory, because `--attach` resolves its paths against the working directory.

When the body has screenshot placeholders, check whether the user can push to the repository with `gh api repos/<owner>/<repo> --jq .permissions.push`. `--attach` fails without push access. Then upload them one of two ways:

- **Issue with push access:** Replace each placeholder in the body file with `![<alt text>](./<file>.png)`, then add `--attach ./<file>.png` to `gh issue create` for each screenshot. `gh` uploads them and rewrites the body's references to point at the uploads. When an upload fails, `gh` still creates the issue and prints its URL. Upload the rest through the browser.
- **Anything else:** Create it as below, then upload the screenshots by following [Browser Upload](references/browser-upload.md).

Run whichever one applies:

```bash
# An issue
gh issue create --repo <owner>/<repo> --title "<title>" --body-file <body>

# Or a discussion, which needs gh 2.100 or newer
gh discussion create --repo <owner>/<repo> --category "<category>" --title "<title>" --body-file <body>
```

Give the user the resulting URL.

## Rationalizations

| Thought                                          | Reality                                                            |
| ------------------------------------------------ | ------------------------------------------------------------------ |
| "They said the draft looks good in chat"         | Approval in chat doesn't count. Wait for the review's decision.    |
| "This repository's template doesn't fit"         | It's the maintainer's call, not yours. Use it or ask the user.     |
| "More context helps the maintainer"              | It buries the report. Include what they need to act, and stop.     |
| "A quick issue doesn't need the whole process"   | Every issue is drafted, reviewed and approved before it's created. |
| "The search found something, but file it anyway" | A hit ends the task. Report the link instead of drafting.          |
| "Long lines are hard to read, so I'll wrap them" | GitHub keeps every line break. One paragraph, one line.            |
| "A full sentence makes the title precise"        | Five words at most. Name the problem; the body explains it.        |
| "The user can drag the screenshot in later"      | You upload every screenshot. Each gets a placeholder.              |
