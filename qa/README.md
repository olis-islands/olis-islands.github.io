# Manual QA — Oli's Islands

Files in this folder:

| File | What it is |
|---|---|
| `test-map.csv` | One row per game (about 276), in the order a child meets them. **Generated** from the code with `npm run qa:map`; never edit by hand. A unit test fails if it is stale |
| `apps-script/` | The Google Apps Script that receives problem reports (setup in its README) |
| `routine.md` | The prompt of the scheduled routine |
| `cross-cutting.csv` | Checks that are not a single game (profiles, parents page, backup, dark mode, audio, PWA…). Hand-written |

Google Sheet (the QA working copy): https://docs.google.com/spreadsheets/d/1TGPPsVp8Rb4yRjLqTzwiyzd4M20a25XQJkkkZh2CGn4/edit
Tabs: `README`, `Tests` (the map in columns A to P plus the tester columns Q to AB, one row per key), `Cross-cutting`.

## How to test a game

1. Open https://olis-islands.github.io/ and create a profile (pick the grade you want to test as).
2. Use the `deep_link` column (a `HYPERLINK` formula built from the island and the key, so it is clickable and ends in `?qa=1`) to jump straight to a game. Nothing is locked, so any game opens. A link without a profile sends you to `#/profiles`.
3. Play a full round (about 6 questions) and check:
   - the instruction is spoken and can be replayed by clicking the owl;
   - a wrong answer gives a hint and another try, with no negative message;
   - the round ends with stars, and mastering a skill (2 good rounds) gives a sticker;
   - it works with the keyboard only, and buttons are at least 64px;
   - it looks right on desktop (1280px) and phone width (390px); dark mode is checked once per screen in `cross-cutting.csv`, not per game;
   - audio: listen to every spoken instruction; if one is missing, cut off, wrong or read by the browser voice instead of a recording, set `audio_ok` to Problem and write the sentence or question in `audio_problem_where`;
   - `needs_oli_help`: Yes or Maybe if a child could get stuck and would benefit from a text-only help menu like the clock-setting pilot (`docs/specs/oli-help.md`);
   - Hebrew has correct nikud; the English island is left-to-right and spoken by the browser voice.
4. Questions are drawn at random each round. Links in `deep_link` end in `?qa=1`, which shows a badge like `QA 3/6 · clock.half/read#h:3:30` under each question (click to copy). Paste that id in `question_seen` and in every bug report. If the link sent you to the profile screen, create a profile once and open the link again.
5. To report a problem, press **Report a problem** under the question (it exists only with `?qa=1` in a build that has the report script). Write what went wrong in a sentence or two; the game, the exact question and your device are added for you, and a row appears in the `Reports` tab.
6. Record the result in the `Tests` tab on the game's row (`<skill>/<game>`). Statuses: Not run, Pass, Fail, Blocked. For a bug, put the key, the browser or device and what you saw in the notes or the bug link.

## Keeping it current (developers)

- Adding, removing or renaming a game or skill → run `npm run qa:map` and commit `qa/test-map.csv`. `npm run check` fails until you do.
- Git shows the added and removed keys. Append new keys to the sheet's `Tests` tab and update only the changed map columns (A to P) of existing rows, so the tester columns (Q to AB) are never overwritten.

## Automation

A scheduled routine keeps the sheet in sync and turns reports into BACKLOG items and draft fix PRs: see `docs/specs/qa-automation.md`. Its prompt is `qa/routine.md`. The report script and its one-time setup are in `qa/apps-script/`.
