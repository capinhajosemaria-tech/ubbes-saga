---
name: ubbe-release
description: Release a new version of Ubbe's Saga: check, set the version, build, update the docs, push to GitHub Pages and refresh the preview. Use when a round or fix is finished and the user wants it published.
---
# Release Ubbe's Saga

## Phase 2 — the Godot game (`game/`, current work)
1. **Version.** `Alpha 2.<milestone>.<round>` (end of M0 = `Alpha 2.0.0`; a fix round in M3 = e.g. `Alpha 2.3.1`). Set it in `config/version` of `game/project.godot` and in `application/file_version` / `product_version` of `game/export_presets.cfg` (`2.M.R.0`).
2. **Check.** Ask the `tester` agent to run `sh tools/check_godot.sh`. Do not release on a FAIL.
3. **Saves.** If the save format changed, bump `Simulation.SAVE_VERSION` and tell José old saves will not load.
4. **Docs.** `CHANGELOG.md`: a `## Alpha 2.M.R` section at the top (3–8 short bullets, plain English — it becomes the Release notes). `BACKLOG.md`: tick/remove what was done. `docs/SPEC-PHASE2.md`: update what changed. `docs/PHASE2.md`: status line.
5. **Commit and push** to `main` (message starts with the version; attribution lines as the session asks). The `Godot (Phase 2)` workflow tests, exports and — because `config/version` is new — creates the tag `v2.M.R` and the GitHub Release with `UbbesSaga-2.M.R.zip`. Do not push tags (the session's git proxy refuses them).
6. **Confirm** the run passed and the Release exists (public API, no login needed): `curl -s https://api.github.com/repos/capinhajosemaria-tech/ubbes-saga/actions/runs?per_page=3` and `curl -s https://api.github.com/repos/capinhajosemaria-tech/ubbes-saga/releases/latest`. If the run failed, read its job steps (`.../actions/runs/<id>/jobs`), fix and push again.
7. **Tell José (in Portuguese):** what changed, what to try first, the link https://github.com/capinhajosemaria-tech/ubbes-saga/releases/latest (download the zip, unzip, run `UbbesSaga.exe`; Windows SmartScreen may warn the first time: "More info → Run anyway"), and anything that won't carry over.

## Browser beta (frozen at Beta 0.22) — only if José asks for a beta fix

1. **Version.** Content round → next minor (`Beta 0.7.0`); fix only → next patch (`Beta 0.6.2`). Confirm the name if unsure.
2. **Check.** Ask the `tester` agent to run `python3 tools/check.py`. Do not release on a FAIL: fix first.
3. **Saves.** If the map size or save format changed, bump the save keys in `source/src/30_saves_title.js` (`ubbesaga.bNN.*`) and remember to tell the player old saves will not load.
4. **Build for publishing.** `sh tools/release.sh "<version>"` (writes `source/VERSION`, builds, copies the game to the repo root, updates the README version).
5. **Docs.**
   - `CHANGELOG.md`: add the version at the top, 3–8 short bullets in plain English.
   - `BACKLOG.md`: tick or remove what this release did.
   - `SPEC.md`: update any section whose behaviour changed, and its version in the title.
   - `python3 tools/gen_numbers.py` if any number changed (costs, limits, troops, targets).
6. **Commit and push** to `main` with a message that starts with the version and lists the main changes, ending with the attribution lines the session asks for. GitHub Pages updates in 1–2 minutes.
7. **Preview.** If the session has the preview artifact, republish it from `source/dist/index.html`.
8. **Tell José (in Portuguese):** what changed, what to try first, anything that won't carry over (saves), and that the installed app may need closing and reopening to update.
