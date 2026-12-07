# Ubbe's Saga — Phase 2 spec (Godot) · Alpha 2.0.0

How the Godot game works **now**. The design target is the base game document (see `docs/PHASE2.md`); this file only describes what is built. The browser beta is described in `SPEC.md`.

## Platform and build
- Godot 4.7.2, GDScript, Forward+ renderer. Windows PC, 1920×1080 base resolution (window opens at 1600×900, UI scales with `canvas_items`).
- Project in `game/`. Released as `UbbesSaga.exe` (pck embedded) in `UbbesSaga-<version>.zip` on GitHub Releases, built by `.github/workflows/godot.yml` (a new `config/version` on `main` → tag + Release).

## Architecture
| Folder | Role |
|---|---|
| `sim/` | Rules, pure code (`RefCounted`), no nodes. `Simulation` steps one game hour at a time; speeds only change how many steps per real second. All changes go through `Simulation.apply(command: Dictionary)`. Save = `to_dict()` / `from_dict()` (JSON, `SAVE_VERSION` = 1). `GameClock` turns total hours into date and time. `GameData` loads `data/*.json`. |
| `data/` | Every number. `time.json`: day 45 s at 1×, 24 h, start 08:00 on Spring Day 1 Year 1, speeds 0/1/2/3, seasons Spring 10 · Summer 10 · Autumn 10 · Winter 15 days (year = 45 days). |
| `world/` | 3D, reads the sim. `GameWorld` (sky, sun, ground, scale markers), `RtsCamera`, `ground_grid.gdshader`. |
| `ui/` | Interface, reads the sim and emits commands. `Hud`, `Controls` (key bindings). |
| `battle/` | Tactical combat (empty until M4). |
| `tests/` | Headless tests: `run_tests.gd` runs every `test_*` method of `tests/test_*.gd` (each extends `TestCase`), then opens `main.tscn` for 30 frames. |
`main.tscn` / `main.gd` wire them: sim ← commands ← HUD and keys; world and camera only draw.

## Commands (sim)
| Command | Effect |
|---|---|
| `{"type": "set_speed", "speed": n}` | n must be in `speeds` (0, 1, 2, 3); 0 = pause. Others refused. |
| `{"type": "toggle_pause"}` | Pause, or resume at the last speed used. |
Signals: `hour_passed`, `day_started(day_index)`, `season_changed(name)`. A long frame steps at most 240 hours.

## World (M0 placeholder)
- Flat 480 × 480 m ground with the 2 m build grid (stronger line every 16 m), fading to a pale edge; the grid fades with distance.
- Cold blue sky (procedural), AgX tone mapping, light fog, low warm sun (−28°) with soft shadows (8192 shadow map).
- A stone hearth ring at the centre, a 1.8 m villager-sized figure and 40 boulders for scale.

## Camera
- Looks at a point on the ground; distance 10–170 m (start 45), pitch 32° close → 62° far (Frostpunk-like high view).
- WASD / arrows move (speed scales with zoom), mouse wheel zooms, Q / E or middle-mouse drag turn. Smoothed. Limited to ±180 m.

## Interface
- Top right: date (`Spring · Day 1 · Year 1`), time (`08:00`) and buttons Pause / 1× / 2× / 3×. Keys: Space = pause / resume, 1 2 3 = speed.
- Bottom left: version. Bottom centre: a controls hint that fades after 12 s.
