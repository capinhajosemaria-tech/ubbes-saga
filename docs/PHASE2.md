# Phase 2 — the Godot version (pointer)

Phase 2 rebuilds Ubbe's Saga in 3D with **Godot 4.7** for Windows PC. The browser beta (this repo's root) stays online, frozen, until Phase 2 replaces it.

## Where the design lives (updated 2026-12-07)
| Source | What it is |
|---|---|
| Claude Doc "Ubbe's Saga — Base Game Document (Phase 2)" — https://claude.ai/artifact/ERuzePwXJmrMoBSuPt9cKY | **The source of truth** for the Godot version: pillars, time, map, people, economy, Great Hall 1–5, Jarl / gods / events, raids, trade, defence, UI and audio, balance numbers, open points, Later list |
| Claude Doc "Plano de implementação da Fase 2 (Godot)" — https://claude.ai/artifact/L7DY97shVCXc8pKAE1wDq6 | Milestones M0–M8, rounds, architecture (`game/sim/`, `game/data/`), tests and releases (Portuguese) |
| claude.ai Project "Ubbe's Saga": `claude/PHASE2-SIMPLIFY.md` | The 58 simplification / new-mechanics decisions of 2026-12-07 (Core vs Later) |
| claude.ai Project: `claude/PHASE2.md` | Phase 2 status: engine, art direction, style models, prototype files, blockers |

Order of authority: base document > PHASE2-SIMPLIFY.md > PHASE2-QA.md > PHASE2-DESIGN.md.

## Three pillars
Tactical combat · resource management with hard winters · dynamic trade. Core loop: warm seasons → produce and go to sea (raid / trade) → what comes back pays for winter and the Great Hall.

## Status
- Design settled; art being modelled in Blender (Blender MCP).
- **Section 8 of the plan decided (2026-12-07, José left it to Claude):** order M0 → M8 · Godot project in `game/` in this repo · versions `Alpha 2.<milestone>.<round>` (Beta 0.x stays for the browser game) · GitHub Actions + GitHub Releases (repo is public, so Actions are free) · one headless simulation of the numbers in M2 · models made in Blender → glTF · simple figures in M3, then a free CC0 character pack · José composes the music as stems. Network access is José's setting to turn on; until then generated textures.
- **Done: round 0.1 (M0) → Alpha 2.0.0 (2026-12-07):** Godot project in `game/` (sim / data / world / ui / battle / tests), headless tests + `tools/check_godot.sh`, GitHub Actions (`.github/workflows/godot.yml`) exporting the Windows `.exe` and publishing a GitHub Release whenever `config/version` changes on `main`, Godot sections in `CLAUDE.md`, tester and `ubbe-release`; flat ground with build grid, RTS camera, game clock with pause / 1× / 2× / 3×. How it works: `docs/SPEC-PHASE2.md`.
- **Done: round 1.1 (M1) → Alpha 2.1.0 (2026-12-07):** Kaldstrand map (mountains north, sea south, the Kald and the Eastbeck, hills, edge mist), forest / berry bushes / deer herds, build-grid rules with 4 rotations and a test tool (B), light cycle of 3 days, seasons (snow, frozen rivers, birch leaves), daily weather (fog, snow, blizzard), F3 fps overlay and F9 benchmark. How it works: `docs/SPEC-PHASE2.md`.
- **Next: M1 round 2:** building kit from the Blender models (after the Great Hall roof tiles and House overhang fixes) and tuning from José's play and benchmark.
- `SPEC.md`, `docs/NUMBERS.md` and `docs/DESIGN.md` describe the **browser beta**, not Phase 2. The Godot game is described in `docs/SPEC-PHASE2.md`.
