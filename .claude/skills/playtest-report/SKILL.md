---
name: playtest-report
description: Turn playtest notes for Ubbe's Saga (José's own sessions or friends' answers to the 5-question form) into a structured report and BACKLOG.md items, or produce the blank template / form to send to testers. Use after a milestone playtest or when José pastes feedback.
---
<!-- Adapted from playtest-report in Claude Code Game Studios (MIT, (c) 2026 Donchitos). See .claude/THIRD_PARTY.md. -->
# Playtest report

## Modes
- `form` — output the 5-question form for friends (Portuguese or English as José asks):
  1. In the first 10 minutes, did you understand what to do? What confused you?
  2. Did you survive the first winter? What ran out first?
  3. What was the most fun moment? And the most boring or annoying?
  4. Did anything break (bug, crash, slowness)? Where?
  5. Would you play another hour? Why / why not?
  Plus: build version, PC (CPU / GPU), time played.
- `new` — output the blank report template below; stop there.
- `analyze` — read the notes José gives (pasted text or a file) and fill the template.

## Template
```
# Playtest — <build> — <date> — <tester>
Session: time played · first time / returning · focus of the test
First 10 minutes: understood goal? controls? mood (engaged / confused / bored / frustrated)?
Worked well:
Pain points (High / Medium / Low):
Confusion points:
Moments of delight:
Bugs: # · description · severity · reproducible?
Winter: survived? what ran out? did the forecast / "Will we survive the winter?" panel help?
Combat / trade (if reached):
Overall: play again? difficulty · pacing
Top 3 findings:
```
Something that breaks (crash, softlock, fps drop) goes under **Bugs**, not pain points.

## Routing
Sort findings into: **design changes** (fun, confusion, conflicts with the base game document — check it by section) · **balance** · **bugs** · **polish**. Then propose `BACKLOG.md` lines in its format (`- [ ] what · why / where seen`), bugs that block play first. Show them to José; add them to `BACKLOG.md` only when he agrees (or if he asked you to add them). Optionally save the report to `docs/playtests/playtest-<date>-<tester>.md` when José asks.
