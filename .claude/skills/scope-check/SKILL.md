---
name: scope-check
description: Check Ubbe's Saga for scope creep — compare the current design or a milestone with its baseline, count what was added and recommend cuts or moves to Later. Use when José asks "are we adding too much?", before starting a milestone, or after a design session that added mechanics. Read-only.
---
<!-- Adapted from scope-check in Claude Code Game Studios (MIT, (c) 2026 Donchitos). See .claude/THIRD_PARTY.md. -->
# Scope check

Read-only: report, write nothing unless José asks.

## 1. Find the baseline
Argument = a milestone (e.g. `M3`), a Great Hall level, or `design` (whole game).
- **Milestone:** its round list in the implementation plan (Claude Doc linked from `docs/PHASE2.md`).
- **Design:** the Core items in the base game document, and the decision lists in the Project file `claude/PHASE2-SIMPLIFY.md`, compared with the earlier version (git history of the docs, or the decision log).
- **Beta round:** the "This round" list in `BACKLOG.md`.
If the baseline cannot be read, say which and stop with **NOT ASSESSED**. A baseline that exists but lists no items is also NOT ASSESSED — never report it as 0% change.

## 2. Read the current state
What the docs now list, plus code in `game/` (or `source/` for the beta), `git log --oneline` since the baseline date, and TODO / FIXME comments.

## 3. Report (short, Portuguese for José)
- Baseline items · current items · added (+N, +X%) · removed (−N).
- Table of additions: item · where it came from · effort S / M / L · supports which pillar (combat, resources + winter, trade) or none.
- Risk: schedule, quality, integration — low / medium / high, one line each.
- Recommendations: **Cut** · **Move to Later** · **Keep** · **José decides**. Items that feed no pillar are the first candidates.

## 4. Verdict
| Net change | Verdict |
|---|---|
| ≤ 10% | PASS — on track |
| 10–25% | CONCERNS — a few targeted cuts |
| 25–50% | FAIL — cut or extend the plan |
| > 50% | FAIL — stop and re-plan |
| baseline or current state unreadable | NOT ASSESSED (ranks above PASS, below CONCERNS / FAIL) — say what would make it assessable |

Additions are not all bad — some are discovered needs — but each must be named, sized and accounted for. Quantify ("+35% items"), never "feels bigger".
