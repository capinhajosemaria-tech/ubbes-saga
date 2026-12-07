# Ubbe's Saga — project guide for Claude

Read this first in every session. It is short on purpose: details live in the files it points to.

## Who and how
- The owner (José) does not program. He plays, gives feedback in **Portuguese**, and decides. Claude is game designer and developer.
- Talk to him in Portuguese; everything inside the game (UI text, names) is in **English**.
- He wants honest feedback, one or two follow-up questions when something is unclear, and suggestions.
- Main platform is **PC** (Chrome/Edge). **For now, design and test on PC only**; the iPhone 14 (390 × 844) version comes later, after PC is polished. Don't spend effort on phone layout until then (keep the phone checks in `tools/check.py` passing, nothing more).

## What to read
| File | What it is | When |
|---|---|---|
| `SPEC.md` | How the game works **now**: systems, rules, UI, art | Before changing behaviour |
| `docs/NUMBERS.md` | Every cost, limit, troop, ship, target — generated from code | Before balancing |
| `docs/DESIGN.md` | Full design vision up to Town Hall 10 (Portuguese, long) | Only when adding new levels or systems; search it, don't read it whole |
| `BACKLOG.md` | Open feedback and ideas, in priority order | At the start of every round |
| `CHANGELOG.md` | What each version changed | When releasing |
| `docs/PHASE2.md` | Pointer to the Phase 2 (Godot) design document, plan and decisions | Whenever the work is about the Godot version |

## Repository layout
- `index.html`, `sw.js`, `manifest.webmanifest`, `icon-*.png` — the **published** game (GitHub Pages serves the repo root). Never edit these by hand; `tools/release.sh` writes them.
- `source/src/NN_name.js` — game code, concatenated in file-name order by `source/build.py` into one file. New modules must match `[0-9][0-9]_*.js`; a module that must load after `20_x.js` is named `20_zsomething.js`.
- `source/src/head.html`, `body.html`, `style.css` — page shell and styles. `source/VERSION` — version string.
- `tools/` — test page builder, regression checks, balance bots. See below.
- `.claude/agents/` — helper agents (see "Saving tokens"). `.claude/skills/ubbe-release/` — release steps.

## Working rules
- **Rounds:** each round has a fixed list (3–6 items) taken from `BACKLOG.md`. New wishes during a round go to the backlog unless they block play.
- **Versions:** browser beta `Beta 0.MINOR.PATCH` (frozen); Godot game `Alpha 2.<milestone>.<round>` (see Phase 2 below).
- **Visual changes:** for big look changes, show 1–2 screenshots before rolling them out everywhere.
- **Testing:** delegate builds, checks and bot runs to the **tester** agent; it returns a short summary. Do not paste long logs into the conversation. Look at screenshots yourself only when judging visuals.
- **Saves:** if the map or the save format changes, bump the save keys in `30_saves_title.js` and tell the player old saves will not load.
- **End of round:** update `SPEC.md` (if behaviour changed), regenerate `docs/NUMBERS.md`, add a `CHANGELOG.md` entry, tick `BACKLOG.md`, release.

## Saving tokens (José's usage limit matters)
Delegate routine work to the cheaper agents in `.claude/agents/` and keep the main conversation for design, decisions and writing game code:
| Agent | Model | Use it for |
|---|---|---|
| `tester` | Haiku | Build, `tools/check.py`, plain bot runs, perf, `gen_numbers.py` |
| `finder` | Haiku | "Where is the code that does X?" before editing; read only the lines it points to, not whole files |
| `balance` | Sonnet | Balance questions: several bot runs, raid Monte Carlo, workers vs jobs, compared with the targets |
| `shots` | Haiku | Screenshots joined into one contact sheet (`tools/ui/sheet.py`); then read only `tools/shots/sheet.png` |
| `godot-gdscript` | Sonnet | Phase 2: GDScript reviews (typing, signals, structure, performance) and drafts from a clear brief |
| `godot-shader` | Sonnet | Phase 2: shaders, materials, particles, snow / water / smoke, render performance |
Skills: `ubbe-release` (publish), `scope-check` (scope creep vs the plan — use before each milestone), `playtest-report` (friends' form, notes → BACKLOG items). Third-party origins: `.claude/THIRD_PARTY.md`.
**Never use Fable (or Mythos) models** — not for agents, audits or anything else (José, 2026-11-11: save credits). Use the agents above; if a task seems to need a stronger model, use Opus/Sonnet or ask José first.
**No balance-bot runs or audits unless José asks for them explicitly** (José, 2026-11-11); at the end of a round run only `tools/check.py` via the tester.
Also: one round per conversation (start a new one after each release); run independent agents in parallel; never run checks or bots directly in the main conversation.

## Commands (run from the repository root)
```
python3 source/build.py                  # build source/dist/index.html
python3 tools/check.py                   # build + all regression checks → PASS/FAIL lines
python3 tools/check.py --quick           # two fastest checks
sh tools/bots/runall.sh 900 "$(cat tools/bots/profiles.json)"   # run from tools/: balance bots, 900 game days
python3 tools/gen_numbers.py             # regenerate docs/NUMBERS.md
sh tools/release.sh "Beta 0.6.2"         # set version, build, copy game to repo root
```
`python3 tools/ui/sheet.py [views]` (from `tools/`) makes one contact sheet of PC and iPhone views.
UI/balance scripts in `tools/ui` and `tools/balance` run from `tools/` (they use `test.html` and `shots/` there).
Playwright and Chromium are preinstalled in Claude's cloud sessions; nothing to install.

## Publishing
After `release.sh`: commit with a clear message, push to `main`. GitHub Pages updates in 1–2 minutes at
https://capinhajosemaria-tech.github.io/ubbes-saga/ . Also republish the preview artifact if one exists in the session.

## Phase 2 — the Godot game in `game/` (current work)
Everything above about `source/`, `tools/check.py`, bots and GitHub Pages is the **browser beta (frozen at 0.22)**. New work is the Godot 4.7 game for Windows. Design: `docs/PHASE2.md`; how the Godot game works now: `docs/SPEC-PHASE2.md`.
- **Layout:** `game/sim/` rules only (pure code, no nodes, testable headless; fixed 1-game-hour step; every change goes through `Simulation.apply(command)`; saves = `to_dict()` JSON with a version) · `game/data/*.json` every number (never in code) · `game/world/` 3D (reads the sim) · `game/ui/` interface (reads the sim, emits commands) · `game/battle/` tactical combat (M4) · `game/tests/test_*.gd` headless tests (each `test_*` method of a `TestCase`).
- **Check:** `sh tools/check_godot.sh` (import + script errors + tests → PASS/FAIL, ends ALL PASS / SOME CHECKS FAILED); via the tester agent. Godot for the cloud session: download `Godot_v4.7.2-stable_linux.x86_64.zip` from the godotengine GitHub releases into `/home/claude/godot-dl/` (the script finds it there).
- **Versions:** `Alpha 2.<milestone>.<round>` in `config/version` of `game/project.godot` (e.g. `Alpha 2.0.0` = end of M0). The workflow creates the tag `v2.M.R` itself.
- **Release:** skill `ubbe-release` (Phase 2 part). Pushing to `main` runs `.github/workflows/godot.yml` (tests + Windows export, zip kept as a workflow artifact); when `config/version` is new, the same run creates the tag and a GitHub Release with `UbbesSaga-<version>.zip` (the session's git proxy refuses tag pushes, so never push tags). José always downloads from https://github.com/capinhajosemaria-tech/ubbes-saga/releases/latest .
- **Visuals:** the cloud renders only with Compatibility/no GPU; judge light, colour and fps from José's PC (Forward+).
- **Godot notes:** front faces are clockwise; keep `class_name` scripts typed; `.godot/` and `build/` are git-ignored.
