# Ubbe's Saga — Phase 2 spec (Godot) · Alpha 2.1.0

How the Godot game works **now**. The design target is the base game document (see `docs/PHASE2.md`); this file only describes what is built. The browser beta is described in `SPEC.md`.

## Platform and build
- Godot 4.7.2, GDScript, Forward+ renderer. Windows PC, 1920×1080 base resolution (window opens at 1600×900, UI scales with `canvas_items`).
- Project in `game/`. Released as `UbbesSaga.exe` (pck embedded) in `UbbesSaga-<version>.zip` on GitHub Releases, built by `.github/workflows/godot.yml` (a new `config/version` on `main` → tag + Release).
- Start-up builds the map, forest and meshes in a few seconds behind a "Shaping Kaldstrand…" screen.

## Architecture
| Folder | Role |
|---|---|
| `sim/` | Rules, pure code (`RefCounted`), no nodes. `Simulation` steps one game hour at a time; speeds only change how many steps per real second. All changes go through `Simulation.apply(command: Dictionary)`. Save = `to_dict()` / `from_dict()` (JSON, `SAVE_VERSION` = 2). `GameClock` (date and time), `GameData` (loads `data/*.json`), `WorldMap` (the map and the build-grid rules), `Nature` (trees, bushes, herds), `Weather`. |
| `data/` | Every number. `time.json` (day, seasons, light cycle, daylight share and sun height per season), `map.json` (map shape), `nature.json` (forest, berries, game), `weather.json` (chances per season). |
| `world/` | 3D, reads the sim. `GameWorld` (builds everything), `TerrainBuilder` (ground, sea and river meshes, shared noise textures), `Forest`, `TreeMeshes`, `Wildlife`, `Atmosphere` (sky, sun / moon, fog, snowfall, global shader values), `SeasonLook` (pure maths of the year and the light), `PlacementPreview` (build-grid test), `Benchmark`, `RtsCamera`. Shaders: `terrain`, `water`, `foliage`, `mist`. |
| `ui/` | Interface, reads the sim and emits commands. `Hud`, `Controls` (key bindings). |
| `battle/` | Tactical combat (empty until M4). |
| `tests/` | Headless tests: `run_tests.gd` runs every `test_*` method of `tests/test_*.gd` (each extends `TestCase`; `Fixtures` builds the map once), then opens `main.tscn` for 30 frames. `shots.gd` saves a set of views (cloud: Compatibility renderer under `xvfb-run`). |
`main.tscn` / `main.gd` wire them: sim ← commands ← HUD and keys; world and camera only draw.
Global shader values (declared in `project.godot`, set by `Atmosphere`): `snow_amount`, `ice_amount`, `leaf_amount`, `wind_strength`, `grass_tint`, `leaf_tint`, `mist_color`, `build_grid`.

## Commands (sim)
| Command | Effect |
|---|---|
| `{"type": "set_speed", "speed": n}` | n must be in `speeds` (0, 1, 2, 3); 0 = pause. Others refused. |
| `{"type": "toggle_pause"}` | Pause, or resume at the last speed used. |
| `{"type": "skip_hours", "hours": n}` | Test key F7 (+6 h): steps n hours (1–1440). |
| `{"type": "skip_to_next_season"}` | Test key F5: steps to 00:00 of the next season's first day. |
| `{"type": "set_weather", "weather": k}` | Test key F6 (cycles): clear / fog / snow / blizzard. Unknown kinds refused. |
Signals: `hour_passed`, `day_started(day_index)`, `season_changed(name)`, `weather_changed(kind)`. A long frame steps at most 240 hours. Saves keep time, speed, weather (with its random state) and herd positions; the map and forest are rebuilt from their seeds.

## Map — Kaldstrand (`WorldMap`, `data/map.json`)
- 640 × 640 m, heights on a 2 m grid (320 × 320 cells); north is −z, east +x; the village centre is (0, 0).
- **Building area** ±220 m; beyond it the land fades into mist.
- **Shape:** land about 2.5 m above the sea with gentle hills (noise, ±6.5 m, calmer within ~70 m of the centre) and five hand-placed hill blobs. **Mountains** rise from z = −90 to full height (95 m, ridged) at z = −235, cut down along the river valleys; rock from ~29 m, snow on the peaks all year. **Coast** around z = 145 with a wobbling line, a 16 m beach, sea floor −8 m.
- **Rivers:** the **Kald** (11 m wide, 1.8 m deep) comes out of the mountains west of the village and runs to the sea; the **Eastbeck** (6 m, 1.2 m) comes from the east, north of the village, and joins the Kald. Each is a smooth curve through hand-placed points with gentle meanders; the water level follows the valley floor, never runs uphill and reaches the sea (the Eastbeck ends at the Kald's level). Banks slope down to the water.
- **Terrain per cell:** sea, river, shore (beach), grass, rock (steep: more than 1.6 m rise in a cell, or high in the mountains).
- **Build grid** (`can_place(anchor, size, rotation)`): a footprint of w × d cells around the anchor cell (middle cell, rounded north-west for even sizes); rotations 1 and 3 swap width and depth. Refused with a reason: **Outside the land**, **Water**, **Rock**, **Trees in the way**, **Occupied**, **Too steep** (more than 0.8 m between the lowest and highest corner). Returns the cells, the level and the rise.

## Nature (`Nature`, `data/nature.json`)
- **Forest:** candidates on a jittered 3.5 m grid; the chance of a tree comes from eleven hand-placed forest areas plus the foothills up to the tree line (42 m), broken up by noise. No trees in the village clearing (55 m, fading over 25 m), on the beach, in or within 5 m of water; few on rock. About 22% birches on the lower land, the rest spruce. Each tree: size 0.7–1.3, 40 wood (gathering comes in M2). Trees block their cell.
- **Berry bushes:** 26 clumps of 4–8 bushes at forest edges, 15 berries each; ripe from day 6 of summer to the end of autumn (red berries shown only then).
- **Game:** 6 herds of 3–6 deer near forest edges, at least 90 m from the centre; each walks 7 m per game hour towards a spot within 45 m of its home, then picks another.

## Weather (`Weather`, `data/weather.json`)
Rolled at the start of each day. Spring: clear 70% · fog 25% · snow 5%. Summer: clear 85% · fog 15%. Autumn: clear 55% · fog 35% · snow 10%. Winter: clear 40% · fog 15% · snow 35% · blizzard 10%. Seeded; the save keeps the random state. Shown next to the time. M1 only shows it (no effect on rules yet).

## World look
- **Light cycle:** a full day and night take 3 game days (72 h, offset −2 h so the game starts in the morning). Daylight share and highest sun per season: spring 68% / 34°, summer 80% / 46°, autumn 60% / 28°, winter 45% / 14° (blended through each season). The sun rises in the east, crosses the south, sets in the west; warm and orange when low. At night a cold blue moonlight from the south. Sky blends day / dusk / night colours; paler in winter; greyer under fog, snow and blizzard.
- **Seasons** (blended over ~2 days at each change): grass tint fresh green in spring, deeper green in summer, golden in autumn, dull in winter. **Snow** dusts the ground in the last 1.5 days of autumn, covers it over the first 2 days of winter (flat ground first, uneven edge, blue in hollows), melts over the first 3 days of spring (not in the first spring: the game starts thawed, birches in leaf); spruce branches hold snow on their upper sides. **Rivers freeze** from winter day 4 (over 2 days, from the banks inward, with cracks and snow on the ice) and break up in the first 2 days of spring. **Birch leaves** turn gold in autumn, fall during its second half, grow back in early spring.
- **Weather:** fog thickens the air (fog density 0.0016 clear → 0.0075 fog, 0.0045 snow, 0.0095 blizzard) and dims the sun; snow falls around what the camera looks at; a blizzard adds dense, wind-driven snow and stronger wind in the trees. Changes fade in over a few seconds.
- **Ground:** grass with large meadow patches and fine detail, darker needle floor under trees, sand on the beach, wet mud along rivers, rock on steep slopes and high up, snow by season and on the peaks.
- **Water:** sea and rivers with moving ripples (rivers flow downstream), dark blue-green.
- **Mist:** four drifting transparent layers (3–28 m) over the map edge, coloured by the sky; the ground and water also fade to the mist colour there.
- **Trees:** spruce (7 drooping jagged tiers, ~90 triangles) and birch (white trunk, leafy crown); a cheap version beyond 150 m; drawn as MultiMeshes in 80 m chunks; gentle sway in the wind. Bushes with berries. Deer (stag with antlers) walk to keep up with their herd and graze when they stop.
- A stone hearth ring marks the village centre.

## Camera
- Looks at a point on the ground; distance 10–170 m (start 60), pitch 32° close → 62° far.
- WASD / arrows move (speed scales with zoom), mouse wheel zooms, Q / E or middle-mouse drag turn. Smoothed. Limited to ±225 m. Follows the ground height and never dips into a hill.

## Build-grid test (B)
B shows the 2 m grid on the building area (dimmed outside) and a footprint under the mouse: green cells if a building could stand there, red if not; an arrow shows its front (the door side, later). Tab cycles 2 × 2 / 3 × 2 / 4 × 3 / 6 × 4, R turns it a quarter, B or Esc closes. A line at the top shows the size and "OK" or the reason. Nothing is built yet.

## Performance
- **F3:** fps, frame time, draw calls, triangles and objects at the top left.
- **F9 (or `-- --benchmark` on the command line):** adds a test village (80 huts, 64 warm lights, 16 with shadows), turns vsync off and holds 4 views for 8 s each — summer day close and high, winter night close with snow, winter high in a blizzard — then shows average and worst fps, draw calls and triangles per view and saves them to `benchmark.txt` in the user folder (`%APPDATA%\Godot\app_userdata\Ubbe's Saga\` on Windows). Target: 60 fps at 1920×1080 on a GTX 1660 SUPER.

## Interface
- Top right: date (`Spring · Day 1 · Year 1`), time (`08:00`), weather and buttons Pause / 1× / 2× / 3×. Keys: Space = pause / resume, 1 2 3 = speed.
- Bottom left: version. Bottom centre: a two-line controls hint that fades after 16 s (also lists B, F3, F9 and the test keys F5 next season, F6 weather, F7 +6 hours).
