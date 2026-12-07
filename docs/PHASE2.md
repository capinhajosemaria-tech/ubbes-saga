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
- Design settled; art being modelled in Blender (Blender MCP). Next: José's remaining decisions in section 8 of the plan, then round 0.1 (M0: Godot project in `game/`, GitHub Actions tests + Windows export + Releases).
- `SPEC.md`, `docs/NUMBERS.md` and `docs/DESIGN.md` describe the **browser beta**, not Phase 2. A new `SPEC.md` section for Phase 2 comes with M0.
