# Design

Split the design into topics, and show variations of each one side by side on a Claude Design canvas. Number the topics and letter their variations, so every variation has a code, such as "7B".

Work on the canvas from the first mockup. Create it from the Design type and follow that type's instructions, except where this reference differs.

## The Canvas

- **Full versions:** The top row shows variations of the whole design, each combining the key ideas and decisions so far in a different way. Number and letter it like any other row. Use the description in each one's title to list the variations it uses, such as "1B. Quietest: 4B + 5C + 6C". When they don't all fit, list only the ones that differ between the full versions. Update every full version with each pick.
- **Topics:** Each row below it is one topic, titled with its number and a short name or question, such as "7. Where do archived items go?". A topic is often a decision to make, but it can also be an area to explore.
- **Variations:** Each artboard in a row is one variation, and it contains only the design. Label it through the `title` of its entry in `boards` in `project/canvas.json`, written as a code, a name and a short description, such as "7B. Drawer: Slides in from the left". Keep every artboard's whole title to about 40 characters, and shorter on a narrow artboard, because the canvas cuts it off at the artboard's width when the user zooms out.

Variations in a topic's row differ only in that topic. Give them the same realistic data, and show an excerpt when the topic is small. For a detail such as an icon, show it at real size in place, plus an enlarged copy.

A code means the same thing for the whole project. Never reuse a number or letter, even after its artboard is gone. New variations in a row continue its letters, so 15C is followed by 15D. Record every code and pick in the script that generates the artboards, since settled rows leave the canvas.

## Source Material

Take sizes, fonts, colors and labels from the user's design system, theme files, configuration and real screenshots. Use a value that's already there, such as a theme color, instead of inventing one. When nothing there fits, make something up that matches the theme. Add only elements the user asked for or the current design already has.

## Each Round

1. Read the live `project/canvas.json` and carry the user's changes into the script, as described in [Deleting and Reordering](#deleting-and-reordering).
2. Generate all the artboards from one script with shared data and components, so a change reaches every variation. Keep the script in a folder that outlasts the session.
3. Have the script also write the artboards' markup to a plain HTML page, and screenshot it with the `ls-browser:browser` skill. Fix clipped artboards, overlaps and misalignment before publishing. This replaces the Design type's reading-only check and its one-file-at-a-time publishing.
4. Publish the round together, then describe what each variation does and its tradeoffs in neutral terms. Leave out which one you would pick, because the user wants to judge for themselves.

Animations stay frozen on the canvas. For an artboard with one, set `"is_interactive": true` on its entry in `canvas.json`, and tell the user to press Play.

## Acting on Answers

- **A pick:** Apply it to the full versions and to every open row, then remove the settled row. Keep any variations the user asks to hold on to, and mark the one in use in its title, such as "7B. Drawer (in use): Slides in from the left".
- **A mix, such as "the concept of 14A with the treatment in 14C":** Replace the row with a new numbered row that combines what they liked. When the answer raises two separate questions, make two rows.
- **"Anything else along those lines?":** Add variations close to the one they liked to the same row, and keep that one for comparison.

## Deleting and Reordering

The user deletes variations they don't like, either in chat or directly on the canvas, often without saying so. They also move artboards around. What's left in a row is still in play, so wait for a pick before settling it.

- **Close the gap:** Whenever a variation goes, move the rest of its row together in the same update, without being asked. Codes stay the same, so a row can read 21B, 21D.
- **Keep deletions deleted:** Remove the variation from the script's output too, or the next update restores it. Keep its code in the record.
- **Keep the user's order:** Lay out each row in the order the user left it or asked for, even when the letters are out of sequence.
- **Handle an undo:** An artboard the user restores returns to its old position and can land on another one. Lay the row out again.

Write `canvas.json` with sorted keys and the spacing the canvas saved it with, to avoid false conflicts.
