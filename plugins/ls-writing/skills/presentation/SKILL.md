---
name: presentation
description: Use when the user wants to make a talk, presentation or slide deck.
---

# Presentation

The user writes or dictates what goes into the talk, and you turn it into the outline and then the deck. Don't add points, slides or content they didn't give you. Work through the stages in order, one piece at a time: the outline section by section, and the slide plan and the deck slide by slide. Show the user each piece and wait for them to finish with it before starting the next, so they never have to review everything at once.

## Outline

1. Ask for the time limit if it isn't clear. Have the user write or dictate what the talk should say, then write it up as full-sentence speaker notes they'll say out loud, keeping their points and their order. Use exact numbers from the source material rather than rounded ones. When it runs past the limit at about 130 spoken words a minute, tell them by how much and suggest what to cut.
2. Once the outline is settled, have the user dictate what goes on each slide, then rewrite the file as a second version organized by slide. Give each slide a numbered H2 title, such as `## 1. <Slide Title>`, with two H3 sections:
   - `Slide`: What the user asked for on the slide, listed in the order it appears, one click at a time.
   - `Notes`: The part of the speaker notes said over that slide.
3. After each section or slide, show the user the change with the `ls-interactivity:interactive-review` skill. Act on their comments, and move on once they approve it.

## Build

Build the deck as a Claude Slides artifact, starting from the Slides type and following its instructions. Build each slide from its `Slide` section in the outline, and put its notes in its `<aside>`.

Keep the slides minimal. They're a visual that supports what's spoken, not a replacement for it, so leave the details to the speaker notes. Put nothing on a slide beyond what its `Slide` section asks for.

## Iterate

- After every change, screenshot every slide and look at the screenshots before reporting, since layout problems only show up rendered. The Slides type's `artifact-type/reference/viewer.md` says how to preview.
- The user edits slides in the page between rounds, so treat each round as a revision of a deck they've changed and build on their edits.
- Apply every piece of feedback, including earlier requests that were interrupted.
- Keep the outline and the deck in sync both ways. When a slide changes, whether you changed it or the user did, update its `Slide` and `Notes` sections in the outline. When a slide's `Notes` section changes, copy it into that slide's `<aside>`.

## Reveals

Add click-by-click reveals with the Slides type's fragments to slides split into separate parts, such as a list of three points. The title shows on arrival. Each part then appears on its own click, and any footer or disclaimer comes last. A slide that says one thing shows everything at once. Something that points at a number, such as an arrow, a highlight or a label, appears on the same click as that number.

## Finish

Reduce the outline file to the H2 slide titles and their speaker notes, and keep it in sync with the deck from then on.
