# Instructions for contributors and AI coding agents

Read README.md, docs/RULES.md and CONTRIBUTING.md before changing progression behavior. Read the current branch and inspect the working tree before editing. Preserve other people's changes.

## Ownership

| File | Purpose |
| --- | --- |
| src/career.lua | FC 26 data access, player eligibility, position weights and history |
| src/ratings.lua | Competition filters, team adjustment, reference samples and POT signals |
| src/progression.lua | Tier transitions, quotas, potential and attribute allocation |
| src/apply.lua | Preview CSV, matching the plan, writes, rollback and verification |
| tools/build.py | Assembly of both standalone Live Editor scripts |
| tests/smoke.lua and tests/promotions.lua | Synthetic tests without the game |

## Rules for a change

1. Work on a separate branch and use a separate worktree for simultaneous tasks. Keep experimental lineup work out of annual progression changes.
2. Edit the source, rebuild with `python tools/build.py`, check with `python tools/build.py --check` and run `lua5.4 tests/smoke.lua` and `lua5.4 tests/promotions.lua`. Document any check you could not run. Resolve source conflicts first and regenerate both scripts.
3. Keep preview free of player edits. Preserve stale-plan rejection, duplicate protection and recovery checks. If the state format changes, provide migration instructions and a test against an earlier format.
4. For eligible players, preserve OVR ≤ POT ≤ 95, individual attributes ≤ 99 and the stored position. Discuss changes to tier thresholds and exceptions explicitly. Keep unverified editions separate.
5. Use synthetic test data. Never commit saves, real career exports, local file paths, authentication material or game binaries.
6. Update the relevant documentation and changelog. Record AI involvement and distinguish mocked checks from real game observations.
7. When authorized to publish, commit reviewed files and push the task branch. Verify the remote commit. Do not force-push shared history. At handoff include the branch, SHA, tests, unresolved risks and next step. If publishing is unavailable, report the local state accurately.
