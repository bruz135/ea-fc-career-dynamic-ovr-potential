# EA FC Career Mode · Dynamic OVR & Potential

**FC 26 · v1.1 · PC · Offline Manager Career · Experimental**

How does an 89-rated player earn a 92? In this project, he has to sustain elite performances for three full seasons and earn an available place in the top tier. One exceptional season can still improve individual attributes or unlock more potential.

Two Lua scripts for [FC 26 Live Editor](https://github.com/xAranaktu/FC-26-Live-Editor) review the men's player database once per season. The model compares career performance with players in the same position, accounts for team strength and adjusts the growth already applied by the game.

[Guide en français](docs/FR.md) · [Progression rules](docs/RULES.md) · [Contributing](CONTRIBUTING.md)

**New in v1.1** — Promotion thresholds for E, D and C ease when the next tier is underpopulated. The B → A threshold stays at 97. A player starting at 81 with limited match coverage can reach 82 under the [native growth rules](docs/RULES.md#native-growth-at-75-and-81).

## Run it

**Keep a separate manual save.** The second script can change thousands of player records. The Lua logic has been exercised against a mock database. Persistence after saving and reloading FC 26 still needs in-game confirmation.

1. Download [1 · Prepare](scripts/FC26_1_Preparer.lua) and [2 · Apply](scripts/FC26_2_Appliquer.lua) from the same revision using **Download raw file**. Both files run independently in Live Editor. The prompts are in French.
2. At the start of a July–June career, open the manager's office, run **1** and save the career. This records the baseline. Live Editor may create a save identifier.
3. After the last fixture in **May or June**, before season rollover, make a separate save. Run **1** again. Review the generated `*_bilan.csv`.
4. If the preview looks right, run **2** on the same in-game date, without advancing time or changing the squad. Save in a new slot, reload and run **1** again on the same date to check for differences.

Keep the matching `FCD1_*` files with your career. Look on the Windows desktop or in the directory shown by the script. If a write fails, abandon the unsaved session and reload the backup. A manual save is the recovery point.

**Upgrading from v1.0?** Back up the career and its `FCD1_*` files together. Replace both scripts, keep your `BRANCHE` and `DOSSIER` settings and generate a fresh preview. See [history compatibility](docs/RULES.md#history-compatibility) before switching back.

## Project status

| Implemented in Lua | Still open |
| --- | --- |
| Position-weighted attribute edits, OVR and potential with a 95 ceiling for eligible players | In-game save/reload and development-plan verification |
| Six tiers, performance streaks, limited promotions and late-career decline | Multi-season balance across leagues, ages and positions |
| Partial-season weighting and bounded native growth when coverage is sparse | Simulated seasons for uncovered leagues and reliable minutes played |
| Per-career history, CSV preview and duplicate-season checks | CPU lineup and transfer decisions, automatic scheduling |
| FC 26 competition IDs and position weights | FC 27 and later versions require a separate compatibility pass |

The [coach experiment](https://github.com/bruz135/ea-fc-career-dynamic-ovr-potential/tree/experiment/coach-form) produces lineup recommendations only. It runs separately from the annual ratings model.

## Development and AI disclosure

The project owner designed the progression rules and supplied the career observations. **OpenAI ChatGPT and Codex assisted with analysis, Lua implementation, testing and documentation.** Version 1.1 adapts two proposals from Claude. Simulation results are evidence about the model. Only a real career can confirm game behavior.

For a new edition of EA FC, start with the [porting checklist](docs/RULES.md#porting-to-a-later-edition). Contributors and coding agents can follow [AGENTS.md](AGENTS.md). This is an unofficial fan project. No license has been selected.
