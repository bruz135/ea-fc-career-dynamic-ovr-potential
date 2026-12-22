# Changelog

## Unreleased

Record future changes here with the affected edition, checks and any state migration.

## FC 26 · v1.1 prototype

- Adjusted E, D and C promotion thresholds to the starting population of the next tier. Kept the 97 threshold for A, all quotas and the 95 ceiling.
- Allowed a native push at 81 with 0–4 appearances. At 5–24 appearances the native route requires consecutive pushes and an adjusted score above 30.
- Added effective thresholds to the preview and application summary.
- Added [v1.0 history migration](docs/RULES.md#history-compatibility) and checks for stale previews, score boundaries and limited coverage. Lua tests use a mock database. In-game persistence remains unverified.
- Adapted Claude's proposals with ChatGPT and Codex.

## FC 26 · v1.0 prototype

- Added annual preview and application scripts for offline Manager Career.
- Linked position-weighted attributes, OVR, potential, six tiers and multi-season history.
- Added admission limits, partial coverage rules and a recovery attempt after failed writes.
- Split the shared source into four parts and added a reproducible build.
- Added ten-season synthetic checks, a French guide and contributor instructions.
- Kept lineup experiments on a separate branch. FC 27 compatibility and live save persistence remain unverified.

The initial implementation and documentation were developed with AI assistance.
