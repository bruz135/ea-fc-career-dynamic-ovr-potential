# Working on the project

Use one branch per change. This keeps different agents from editing the same checkout, and lets a reviewer see which rule caused a change in outcomes.

## Branches and checkpoints

- `main` holds the published FC 26 prototype and its matching scripts.
- `experiment/coach-form` isolates lineup suggestions from player progression.
- Use `feat/<topic>`, `fix/<topic>` or `port/<edition>` for new work. Start from the latest `origin/main` unless extending a specific experiment.

To start a separate checkout for a new task, run these commands from a clone with an authenticated GitHub remote. Substitute a unique branch and directory for each contributor.

```sh
git fetch origin
git worktree add -b feat/league-coverage ../fc-coverage origin/main
cd ../fc-coverage
```

Edit the relevant Lua source in `src/`. Both files in `scripts/` are generated. Python 3.9+ and Lua 5.4 are sufficient to run the development checks.

```sh
python tools/build.py
python tools/build.py --check
lua5.4 tests/smoke.lua
lua5.4 tests/promotions.lua
git diff --check
git status --short
```

The promotion tests cover threshold interpolation, native pushes, exact score boundaries and a full tier. The smoke test covers v1.0 migration and uses a fictional goalkeeper population and an in-memory file system. It exercises ten annual reviews, promotion and relegation, attribute consistency, potential changes, the 95 ceiling, stale previews, a failed write and repeated application. It does not establish in-game compatibility or predict a real league's long-term distribution.

Stage only the files you reviewed. For example, after changing the ratings model, create and publish a checkpoint as follows.

```sh
git add src/ratings.lua scripts/FC26_1_Preparer.lua scripts/FC26_2_Appliquer.lua
git diff --cached --check
git diff --cached --stat
git commit -m "Adjust league coverage for the season review"
git push -u origin HEAD
```

Open a pull request against `main`. Include any changed thresholds, tests, failure modes and AI assistance. Use a follow-up commit if review uncovers an issue. Share the branch name and commit SHA so another agent can fetch exactly that state.

A local edit remains local until committed and pushed. GitHub stores the published code. It has no connection to a running FC save or to unsubmitted ChatGPT messages.

## Privacy and reproducibility

Keep private saves, exported CSVs, career identifiers, game files, screenshots containing personal paths and credentials out of Git. Use synthetic fixtures. If reporting real results, share aggregate counts, season dates, the scope of covered competitions, and the distinction between native FC growth and the model's correction. Never publish someone's save to reproduce a bug.
