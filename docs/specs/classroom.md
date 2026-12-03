# Spec: Classroom use (groups as profiles)

- **Status:** Draft, waiting for the owner's approval
- **Stage:** Classroom use (docs/ROADMAP.md)
- **Relies on:** D27 (home accounts stay as designed), D29 (this decision), D18 (adult gate), D19 (soft locks, "already knows this")

## Goal

A kindergarten (up to 45 children) runs the app on one shared computer. Children always work in fixed groups, so the
player is a **group**, not a child. The teacher sees what each group knows and achieved, and can open a daily report with
date and hours. Everything stays on that computer: no account, no cloud, no sync. The home design (parent account, cloud
sync, PR #42) does not change.

## Decisions taken by the owner (2026-12-03)

- One computer per kindergarten, local only.
- Children are always in the same group; a teacher changes group members in Settings, not during play.
- Progress belongs to the group. Editing the members keeps the group's progress. A new group starts fresh; an archived
  group is hidden but keeps its data.
- A daily report with date and hours is needed.

## Characterisation

1. **Group profile.** A profile with a picture, an optional group name and a list of children's first names (1 to 6).
   The picture comes from a built-in set (animals and objects), unique per group. No photos of children.
   At most 20 groups per computer.
2. **Set up once**, in the adult area ("הגדרות כיתה") behind a teacher PIN: add a group, choose a picture, type or paste
   the names, edit or archive at any time. The PIN is a number the teacher sets on first use.
3. **Every visit:** the children see the group pictures and tap their own. No sign-in. The play screens show the group's
   picture and names ("who is playing").
4. **Progress per group:** the existing engine is unchanged. A group is a profile with extra fields. Stars, stickers,
   mastery, review schedule and "already knows this" work as for a child.
5. **Daily report** (per date, with hours): the groups that played that day; for each group the rounds in time order
   (hour, skill, game, stars, misses). Each play event stores a snapshot of the members' names at that moment, so an old
   report stays correct after names change. Printable and CSV. Kept on the computer.
6. **Group summary** (the parents' page generalised into a teacher page): skills by status, what to practise, names,
   stickers. Evaluation data never appears on the children's screens; no rankings or comparisons.
7. **Local only.** Data stays in this browser. Backup by the existing export file, a weekly "close the week" export
   reminder, `navigator.storage.persist()`, a "wipe this device" action and a year-end reset. No weekly auto-reset:
   it would erase what the children know.
8. **Class device mode** (a local setting, Home or Class). Class mode: never reopens the last group, returns to the
   picker after a round and after about 60 seconds of idleness, uses a larger picker, and asks for the teacher PIN
   instead of the parent gate.

## Data changes (small)

- `Profile`: optional `kind: 'child' | 'group'` and `members: string[]`.
- Play events: a `members` snapshot in the payload (group profiles only).
- A local device-mode key outside the profile logs, and the teacher PIN (stored as a salted hash, never in clear text).
- A reports view that groups events by local date and sorts by time. The fold is unchanged.

## Phases

- **P2, class mode:** group profiles, the group settings screen, the picture picker, class device behaviour, teacher PIN.
- **P3, reports:** daily report, group summary, print and CSV, the weekly export reminder.
- **Later, only if asked:** sync between two computers; per-child evidence inside a group.

## Rules to keep

- First names only (warn in the form). No photos of children. No network calls.
- Touch targets at least 64 px, keyboard use, RTL, dark mode, reduced motion.
- Hebrew child-facing text with nikud; teacher-facing text may be plain Hebrew.
- Phrases for the picker and the "who is playing" line live in `src/app/phrases.ts` with IDs.

## Tests

- Unit: a group profile records rounds with the members snapshot; editing names does not change progress; an archived
  group is hidden from the picker; the daily report groups events by local date and sorts by time; CSV escapes names.
- E2E: create two groups behind the teacher PIN; pick a group by picture; play a round and see stars; edit a name and
  check an old report keeps the old name; open the daily report; auto-return to the picker after a round; Class mode never
  reopens the last group.
- Screenshots at 390 px and desktop, light and dark.

## Risks

1. One computer holds all data: backup discipline (reminder, export, persist).
2. A group is not a child: reports cannot say what one child knows. Accepted for now.
3. Children's names on a shared screen: first names only, teacher PIN for reports.
4. The picture set must be recognisable to 4 to 6 year olds.

## Open for the owner

- Roster entry: paste a list of names for a group (recommended) or one by one.
- The Hebrew name of the area ("הגדרות כיתה").
- Whether a school will later need sync between two computers.
