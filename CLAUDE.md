# CLAUDE.md

Guidance for every agent (and human) working in this repo. This is a **living document**:
the "Current state" and "Next steps" sections must be updated in the same change that alters the system.

## Start here

1. Read this file, then **`docs/PLAYBOOK.md`** (how to do any task — mandatory) and `docs/ARCHITECTURE.md`.
   Building a feature? Follow **`docs/FEATURE-GUIDE.md`** phase by phase.
2. Check "Current state" and "Next steps" below and `docs/ROADMAP.md` to see where the project is.
3. If you have a role (`planner`, `builder`, `content`, `reviewer`), read its file in `.claude/agents/`.

## Project in one paragraph

**Oli's Islands** ("Learn & Play") is a free, playful learning web app for Israeli kids from
kindergarten (gan chova) to 6th grade. Subjects: telling time (clock), Hebrew (letters, sounds, nikud,
reading, writing), math (counting to percent), and English (ABC, phonics, vocabulary). Content follows
the Israeli Ministry of Education curriculum, with the networks-island source exception in D26. The UI
is Hebrew and RTL; Oli the owl guides the child across a world map of subject "islands". Runs fully
client-side (no server), installable as a PWA,
computer-first with touch support.

## Language rule

- **All repo text is English**: code, identifiers, comments, docs, specs, commit messages.
- The only exception is **child-facing text** (spoken phrases, on-screen labels for kids, letters and words
  being taught). Spoken and content text lives in `phrases.ts` and `content/**`; short UI labels may sit in JSX.

## Current state

> Update whenever something lands. Keep it factual and short.

| Area | Status | Notes |
|---|---|---|
| Docs & process | ✅ | This file, `docs/FEATURE-GUIDE.md`, `docs/PLAYBOOK.md`, `ARCHITECTURE.md`, `ROADMAP.md`, `DECISIONS.md`, `RESEARCH.md`, `specs/`, `.claude/agents/` |
| Tooling | ✅ | Vite 8, React 19, TS strict, ESLint, Vitest, Playwright, PWA. `npm run check` and `npm run e2e` green |
| Core | ✅ | Contracts, session, adaptive + Leitner, progress, IndexedDB store, audio with TTS fallback |
| UI & app shell | ✅ | Theme tokens + dark mode, owl mascot, profiles, world map (base and advanced islands arranged in circles), island path, play screen, sticker book |
| Oli help | ✅ built, ⏳ awaiting user play-test | Offline, text-only menu in clock-setting games and the networks firewall game; `docs/specs/oli-help.md` (D25) |
| Clock island | ✅ built, ⏳ awaiting user play-test | 7 skills, 5 games; spec `docs/specs/clock.md` |
| Recording studio | ✅ dev-only | `#/studio` under `npm run dev`; saves into `src/audio/he/` (D12) without refreshing the studio when a take changes |
| Hebrew letters island | ✅ built, ⏳ awaiting user play-test | 13 skills, 3 game components, 190 words; spec `docs/specs/hebrew-letters.md`; 0 of 324 phrases recorded |
| Reading island | ✅ built, ⏳ awaiting user play-test | 11 skills (5 nikud signs, build, word/sentence reading, cloze, story order, 5 read-along books); spec `docs/specs/reading.md`; ~273 phrases to record |
| Classroom use | 📝 draft, ⏳ awaiting spec approval | D29; spec `docs/specs/classroom.md`: one shared computer, groups as profiles, daily report; no implementation yet |
| Accounts, sync and usage data | 📝 draft spec; T1 backend ✅ built, tested and applied to the hosted project (2026-12-03) | D27; spec `docs/specs/accounts-sync.md`. `supabase/` has the migration and 63 access-rule tests (`npm run db:test`, also in CI); statistics SQL in `docs/usage-queries.sql`. Hosted check: `npm run db:remote-file`, paste in the SQL Editor, re-run after each migration (63/63 passed on 2026-12-03). No client code yet (T2) |
| Audio unlock | ✅ built; iPhone test passed (owner, 2026-12-03); ⏳ tablet/Android untested | A speaker button beside Oli on the first screen, and the first tap or key press anywhere unlocks sound silently (`src/app/AudioGate.tsx`, `unlockAudio` in `audio.ts`); no covering screen. An automatic instruction asked for before the tap is said after it. Plays through the iPhone silent switch via `audioSession`. E2E runs with autoplay allowed except `e2e/audio-gate.spec.ts` |
| Shared pick UI | ✅ | `src/ui/pick/` — `PickGame`, `SayButton`, `Objects`, `PickQ` (D14) |
| Numbers island (K–6) | ✅ built, ⏳ awaiting user play-test | 63 skills, one spec per stage (`docs/specs/math-k2.md`, `math-grade2.md` … `math-grade6.md`), ~25 game components and art kits per grade (`art-g3` … `art-g6`); stacked fractions (`src/ui/pick/MathText.tsx`); numbers recorded to 10,000, spoken by the browser voice beyond it, decimals and fractions said as schools read them; timed arenas for the times table and percent (D23); ~400 phrases to record |
| Thinking island | ✅ built, ⏳ awaiting user play-test | 12 skills, 53 original SVG drawings (`art/`), 4 new games; pre-kindergarten level (Grade −1); ~190 phrases to record |
| Parents' page | ✅ built, ⏳ awaiting user play-test | `#/parents` behind a number-in-words gate (D18): summary, what to practise, settings, backup; soft locks with "start here" by grade and a parent's "already knows this" (D19); spec `docs/specs/parents.md` |
| Coding island (K–2) | ✅ built, ⏳ awaiting user play-test | 7 skills (story algorithms, follow, arrow programs, debug, loops), `ProgramGame` + `program.ts` simulator; spec `docs/specs/coding.md`; ~90 phrases to record |
| Coding expansion (3–6) | ✅ merged, ⏳ awaiting user play-test | Eight skills; spec `docs/specs/coding-grade3-6.md`; PR #20 |
| Networks island | ✅ built (9 of 9 games), ⏳ content review + play-test | Spec `docs/specs/networks.md` approved 2026-11-20 (D28). On the map (advanced group, 📡). Delivery (grade 1), packets and route (grade 3), retry and firewall (grade 4, firewall with Oli's help), name lookup and web request (grade 5), locked message (with a password safety line) and network detective (grade 6); original art, no core changes. Content review applied to all nine, with the owner's wording choices (2026-11-23). 102 new texts to record |
| English island | ✅ built, ⏳ awaiting user play-test | 13 skills (Pre-A1 → early A1), English by browser voice (D17), Andika font, LTR; 16 Hebrew instructions to record | `comingSoon` stubs in `src/subjects/*/index.ts` |
| Manual QA | ✅ | `qa/test-map.csv` lists every game (generated by `npm run qa:map`, checked in `npm run check`), `qa/cross-cutting.csv`, `qa/README.md`; results are tracked in a Google Sheet; `?qa=1` on a play link shows a stable id per question; sync, report button and triage routine specified and approved in `docs/specs/qa-automation.md` (D30, D31); report button, Apps Script source and routine prompt built; script deployment and routine schedule pending |
| Hosting & CI/CD | ✅ set up | GitHub Pages at https://olis-islands.github.io/ (D20, D22). `.github/workflows/ci-cd.yml`: check + E2E on every PR, deploy on merge to `main`. One-time repo setup: `scripts/setup-pages.sh` |
| Git | ✅ | Networks spec merged (PR #23). Networks games on stacked PRs: delivery #28, packets + retry #29, firewall #30, name lookup + web #32, route #33, privacy #34, detective on `island/networks/detective` |

Current work: **Networks island**, built game by game (D28); Stage 8b, the Oli-help pilot and Stage 5 await user play-test.

## Next steps

Details for every open item are in **`docs/BACKLOG.md`**. In order:

1. **Teacher check** of the networks terms listed in `docs/specs/networks.md` (חֲבִילָה, מְקַבֵּל, שְׁלָבִים, the safety line…).
   **User:** play-test all nine networks games, including the firewall's Oli help.
2. **User + planner:** play-test the clock-setting help pilot and Stages 8a and 8b.
3. **User:**
   - play-test all islands;
   - record the phrases listed in BACKLOG.
4. **Later:** Stage 2b (letter tracing, print first, D13); `clock.digital` (BACKLOG).

## Commands

| Command | Purpose |
|---|---|
| `npm run dev` | Dev server (studio at `#/studio`) |
| `npm run check` | Lint + typecheck + unit tests — must be green before any merge |
| `npm run e2e` | Build, serve, run Playwright tests in `e2e/` (first time: `npx playwright install chromium`) |
| `npm run qa:map` | Rewrite `qa/test-map.csv` after adding or renaming a game or skill |
| `npm run build` | Production build into `dist/` (static, GitHub Pages) |

## Where to find things

| What | Where |
|---|---|
| How to build a feature, phase by phase (spec → contract → build → review → verify → docs) | `docs/FEATURE-GUIDE.md` |
| How to do a task, quality bar, self-review | `docs/PLAYBOOK.md` |
| Architecture, contracts, adding an island | `docs/ARCHITECTURE.md` |
| Work stages and status | `docs/ROADMAP.md` |
| Open items outside the stages (recordings to redo, nikud audit, follow-ups) | `docs/BACKLOG.md` |
| Decisions and why | `docs/DECISIONS.md` |
| Curriculum, prior art, technical research | `docs/RESEARCH.md` |
| What to build for an island | `docs/specs/<island>.md` (template + clock example) |
| Requests from builders to the planner | `docs/requests/` |
| Third-party assets and licenses | `docs/CREDITS.md` |
| Manual QA: test map of every game, cross-cutting checklist, how to test | `qa/README.md` (`npm run qa:map`); automation: `docs/specs/qa-automation.md` |
| Agent roles | `.claude/agents/` |
| Reference implementation | `src/subjects/clock/` |

## Team and roles

See D8 in `docs/DECISIONS.md`.

| Role | Model | Owns |
|---|---|---|
| `planner` | Opus | `src/core/**`, `src/ui/**`, `src/app/**`, config, `docs/**`. Writes specs, splits work, reviews, merges |
| `builder` (≤3 in parallel) | Sonnet | One task from an approved spec, in its own worktree and branch, only inside `src/subjects/<island>/**` |
| `content` | Sonnet | `src/subjects/<island>/phrases.ts` and `content/**` |
| `reviewer` | Opus | Reviews branches before merge; writes or fixes `e2e/<island>.spec.ts` |

## Workflow per island

1. Planner writes `docs/specs/<island>.md` from the template, at the depth of `docs/specs/clock.md`.
2. **The user approves the spec** before any building starts.
3. Builders and content agents work in parallel, each in an isolated git worktree, following `docs/PLAYBOOK.md`.
4. Each branch: `npm run check` + `npm run e2e` green → reviewer pass → planner merges, one branch at a time.
5. Planner updates "Current state", "Next steps" and `docs/ROADMAP.md`.
6. The user plays it and approves → release.

## Rules

### Ownership and conflicts
- ✅ A builder works only inside its island directory `src/subjects/<island>/`.
- ⛔ Builders do not edit `src/core`, `src/ui`, `src/app`, `package.json`, or config files. If the core is
  missing something, stop and file a request in `docs/requests/` for the planner.
- ✅ Islands and their phrases self-register via `import.meta.glob` — there is no shared list to edit.
- ⛔ Two tasks running in parallel never touch the same file. The planner guarantees this when splitting work.

### Code
- ✅ TypeScript strict. Build on the contracts in `src/core/engine/types.ts`; wrap games in `defineGame`.
- ⛔ No new npm dependency without planner approval.
- ⛔ No `any`. No direct `localStorage`/IndexedDB — only `src/core/storage/store.ts` touches storage.
- ⛔ No direct `speechSynthesis` or `new Audio()` — all audio goes through `say(phraseId)` in `src/core/audio/audio.ts`.
- ⛔ No hard-coded colors — use tokens from `src/ui/theme.css` (each has a dark-mode value).
- ✅ Every question generator has tests over many seeds: answer reachable, no duplicate options, values in range, phrases exist.
- ✅ Match the surrounding code's style, naming and (low) comment density.

### Children's content and experience
- ⛔ No analytics, ads, external links or chat. Network calls and personal data only as D27 allows (sign-in and sync with the backend; a parent's email and a child's nickname and avatar) — and only once `docs/specs/accounts-sync.md` is approved and built. Until then the app stays fully local. The one other exception is D31: QA-mode problem reports, only in a build with the report URL and only with `?qa=1`.
- ⛔ No negative messages ("wrong!", "you failed"), no lives, no penalty timers for kindergarten to 2nd grade. A mistake leads to a hint and another try.
- ✅ Every instruction has a phrase ID and can be replayed (click the owl). Touch targets ≥ 64px. Everything works by keyboard. Respect `prefers-reduced-motion`. Works in RTL and dark mode.
- ✅ Educational content matches the ministry curriculum, with the source cited in the spec; the networks-island source exception is D26. Hebrew read by children carries correct nikud.
- ⛔ Do not copy images, sounds or content from commercial products — only patterns and mechanics. Assets must be openly licensed and listed in `docs/CREDITS.md`.

### External systems and production data (owner approval required)
- ⛔ No agent changes anything outside this repo without the owner's explicit approval **for that exact action, in the current conversation**. This covers the hosted Supabase project (migrations, SQL, settings, auth, secrets, functions, branches), GitHub settings, Pages, DNS, billing and any other live service. A general "go ahead" or an earlier approval does not carry over.
- ✅ Before asking, show the exact SQL, command or diff, and say what it changes and whether it can be undone. Apply it only after the owner replies "apply" (or equivalent) to that message. Destructive steps (drop, truncate, delete, reset, `--linked`, force) need a second, separate confirmation.
- ✅ Read-only access is the default. The committed `.mcp.json` is read-only. Write mode is switched on locally and only for one task, then switched back. Write tools sit under `ask` in `.claude/settings.json`, so each call prompts.
- ⛔ Agents never ask for, read or store secret keys (`sb_secret_`, `service_role`), the database password or tokens. Only the project URL and the publishable key may appear, and only in a git-ignored local file or a build variable.
- ⛔ Agents never merge PRs (only the owner does, D20). Subagents have no write access to external systems: they report what they would change to the planner, who asks the owner.
- ✅ Schema changes live as migration files in the repo, are reviewed in a PR, and are applied from `main` after the PR is merged.

### Decisions
- ✅ Decisions that are costly to reverse get a short entry in `docs/DECISIONS.md`. Routine choices don't.
- ⛔ Never rewrite an old entry; add a new one that replaces it.
- ✅ Builders and content agents ask the planner in `docs/requests/` instead of deciding alone.

### Git
- ✅ One branch per task: `island/<name>/<task>` (planner: `stage<N>/<topic>`). Small commits, English messages.
- ⛔ No direct pushes to `main`, no `--force`. A merge to `main` deploys the site (D20), so only the user merges.

## Definition of Done (a game or skill)

`npm run check` and `npm run e2e` green · generator tests over many seeds · an E2E test plays a full round ·
screenshots inspected (desktop + 390px, light + dark) · all phrases in `phrases.ts` and visible in the studio ·
works by keyboard · PLAYBOOK self-review done · the user played it and approved.
