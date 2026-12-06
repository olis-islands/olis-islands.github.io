# Backlog

Open work that is not a roadmap stage, so any agent (or the user, another day) can pick it up.
`CLAUDE.md` "Next steps" lists what comes first; this file holds the details. Remove an item when it is done.

## Waiting for the user

- **Approve the classroom spec** (`docs/specs/classroom.md`): groups as profiles on one local computer, daily report. Answer its open questions (roster entry, Hebrew name of the area).
- **Supabase (home accounts):** send the Project URL and the publishable key (never the secret key); merge PR #42 when its checks are green; decide before real families: Pro plan (backups, no pause), a custom email sender, and a legal check (D27).
- **Play-test Oli's clock-setting help pilot** before expanding help to other games (`docs/specs/oli-help.md`).
- **Manual QA:** a QA tester now plays every game from `qa/test-map.csv` (see `qa/README.md`) and records results in the Google Sheet. Share the Google Sheet (linked in `qa/README.md`) with them.
- **Play-test and approve** the clock, letters, reading, numbers, thinking, English and coding islands.
- **Record in the studio** (`npm run dev` → `#/studio`):
  - **The mascot is now אוֹלִי (D21).** Re-record the 25 phrases that say his name: `app.hello`, `clock.day.wake`, and the read-along books (titles, pages and questions of butterfly, elephant, winter, kindergarten and key). They show as missing in the studio.
  - Re-record these: `hebrew.word.afroax` (אֶפְרוֹחַ), `hebrew.word.anav` (עֵנָב) and `hebrew.word.axavish` (עַכָּבִישׁ, said "akavish"). Their old takes were removed. Also the winter book's page 3 and its first question (`reading.book.winter.2` and `.q0`: "חָבַשׁ כּוֹבַע וְכָרַךְ צָעִיף"). Also `hebrew.word.nora` (now נוּרָה), `hebrew.word.sear` (שֵׂעָר, not שַׂעַר), the letter ק if it was said "kof" (now קוּף), the kangaroo syllables (קֶנְ־גּוּ־רוּ), and דְּלַעַת if it was said "dal'at".
  - Coding island phrases rewritten on 2026-11-10: every story caption now says what its picture shows, plus story titles (`code.story.*`), new instructions, `code.ui.add`, `code.ui.program` and `code.ui.pickArrow`. Record these after the stories changed, not before.
  - Re-record `reading.q.seeUnit` (now "אֵיךְ קוֹרְאִים אֶת זֶה? שִׁמְעוּ כָּל רַמְקוֹל וּבַחֲרוּ."); the old take was removed.
  - New phrases: `app.pickSkillStar`, `app.startHere`, `app.challengeTag`, `app.challenge`, `app.tryEasier`, `app.oneMore`, `hebrew.ui.reset` ("סוֹפְרִים מֵחָדָשׁ"), the 7 island names (`app.island.*`), and the coding island (about 90).
  - English sounds and blends are optional. They are in their own studio tab.
  - **Math grade 3 (Stage 5a):** the 18 number blocks to 10,000 (`math.k.2–9`, `math.andh.1–9`, `math.n.10000`), about 40 grade 3 instructions, hints, angle and triangle names (`math.q.*`, `math.hint.*`, `math.angle.*`, `math.ui.*`), and the arena lines (`app.sprint.*`). Word problems and the arena's score sentence are read by the browser voice; nothing to record for them.
- **Question for the user:** the coding island's hand-washing story opens with 👆 for "open the tap". Check it is clear to a child.

## Nikud audit against the Academy of the Hebrew Language: done 2026-11-10

All 738 lemmas in the four groups (letters, reading and English, numbers and clock, thinking) were searched on hebrew-academy.org.il. The files are in `docs/audit/nikud/`, and `count.sh` prints the status. Every finding was applied.

Words left as they are by choice, flagged for the user:
- **אַרְנָב:** the Academy prefers אַרְנָבוֹן for a rabbit.
- **בָּאג:** the Academy's word is תֶּקֶל.

When content changes, check new words the same way: WebSearch with `allowed_domains: ["hebrew-academy.org.il"]`. The page title shows the pointed form.

## Small follow-ups

- **Global dark-mode toggle:** one app-wide switch (system / light / dark) in the top bar or parents page, not per game. Today dark mode follows only the OS (`src/ui/theme.css`). QA tests it once per screen until then.
- **Finish the QA reporting loop** (`qa/apps-script/README.md`): deploy the script, set the repository variables `QA_REPORT_URL` and `QA_REPORT_TOKEN`, share the sheet with the tester, then schedule the routine (`qa/routine.md`) with the `schedule` skill.
- **Oli help beyond clock and firewall:** the QA sheet collects `needs_oli_help` per game; decide from it (`docs/specs/oli-help.md`).

- **Clock island, `clock.digital` (grade 3, user's choice 2026-11-10):** digital 12- and 24-hour time and durations in whole hours and minutes (new curriculum G3 p.18–19, docs/RESEARCH.md). A small spec addendum to `docs/specs/clock.md`, then one builder.
- **Link preview image:** `public/og.png` is rendered from `scripts/og.html` with `node scripts/make-og.mjs`. Re-render after changing the owl or the title.
- `src/subjects/coding/board.tsx` `RoboOli`: the eye colors `#fff` and `#1f2a5c` are hard-coded, the same as in `Mascot.tsx`. Move both to theme tokens.
- **Coding island, Stage 8b (grades 3–6):** conditions, functions, variables, binary numbers, sorting and searching. Plan it after the user plays 8a.
- **Later stage:** Stage 2b (letter tracing, print first).

## QA reports triaged 2026-12-05

- **design:** `math.count-10/how-many#count:3` (Reports row 3): objects (eggs) are laid out diagonally and are hard to count. Check the layout in `src/ui/pick/Objects.tsx` (planner area) for small counts.
- Reports row 2 (`clock.hands/hands#hour@4:30`) was a tester's trial message, not a bug: no action.

## QA reports triaged 2026-12-06

Reports rows 4–16. No code bugs; nothing fixed automatically.

- **audio:** `clock.hands/hands#hour@2:30` (row 4): the recording of the hour hand's phrase is cut off, the end ("את השעות") is not heard. Re-record in the studio.
- **audio:** `clock.quarter/match#11:45|4:15|4:30|7:15` (row 6): after a match the tester saw only a green screen and heard no sound (unsure if a sound is expected). Check whether a success sound or phrase should play.
- **audio:** `math.count-10/how-many#count:2` (row 8) and `#count:1` (row 9): the "how many" phrase is unclear for the cows and the ice cream; the tester suggests clearer wording. One phrase covers the whole game, so re-record once.
- **audio / content:** `math.numerals-10/match#num:5` (row 11): the number 5 is not read aloud; the tester suggests "press the picture with the same amount as shown here", then say "5". Decide whether this is intended.
- **content:** `clock.day/day#day.sleep` (row 5): at 8:30 the small hand sits between 8 and 9, which may confuse a young child when asked to set 8:30. For the user to decide.
- **content:** `hebrew.rhyme/rhyme#ner` (row 7): נמר and נשר as options are confusing next to נר. Review the distractors.
- **content:** `math.numerals-10/hear-number#num:0` (row 10): suggested wording "לחצו על המספר" instead of "איפה המספר".
- **content:** `math.stories-10/story#story:7-4` (row 12): suggested title "בואו נחשב כמה נשאר עכשיו".
- **content:** `math.number-line/misplaced#mis:20:6:1` (row 13): add "not in the right place" to the instruction.
- **design:** `math.splits-10/hidden#hide:7` (row 14): the tester did not understand the "hidden under the cup" game (pressed 7, answer was 3). The same game family is unclear to her. Needs a clearer instruction or an example.
- **design:** `math.tens/tens#tens:90+10` (row 15): the spoken question is 90+10 but the screen shows the unit analogy 9+1 and nine coins, which is confusing. The generator shows this on purpose (`tensQuestion` in `src/subjects/math/generators.ts`); decide whether to keep the analogy line.
- **design:** `math.divide/share#share:20÷4` (row 16): after a correct answer the exercise disappears too fast; suggest a few more seconds or a "continue" button.
- **design:** `math.count-10/how-many#count:1` (row 9): a single ice cream looks bad on screen (layout in `src/ui/pick/Objects.tsx`, planner area).
