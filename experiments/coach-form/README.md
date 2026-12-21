# Coach Form · FC 26 experiment

This branch explores the question of who deserves a chance to play. The [Lua diagnostic](FC26_Coach_Forme.lua) suggests a starting eleven and one possible substitute for a club. It writes a local CSV. It leaves player positions, ratings, tactics, transfer decisions and CPU team selection untouched.

## Try a comparison

1. Run the file in an offline Manager Career. Use a distinct `BRANCHE` for each career and keep the original CSV.
2. After one to five club matches, set `PRECEDENT` to the full path of the first export and run again. Use two exports from the same career, branch and season. The interval must be no longer than 45 days.
3. If known, put the total minutes played over the interval into `MINUTES` keyed by player ID. Clear this table before the next interval. The fallback estimates 45 minutes per appearance.
4. Inspect `source_systeme`, `statut_forme`, `role_conseille` and `entree_suggeree`. A fallback formation is a hypothesis. The reported role is a suggestion.

The optimizer evaluates positional fit from attributes and assigns each starter to one slot. A small temporary form adjustment can change who starts. Cumulative stats cannot recover the exact order of matches, minutes or fatigue. A competition with missing data provides no evidence of benching.

This AI-assisted experiment is independent of [annual OVR and potential](../../README.md). Its CSV exports and the separate private-career HTML simulator are excluded from the repository.
