# Annual progression rules

[Quick start](../README.md) · [Rating model](../src/ratings.lua) · [Tier rules](../src/progression.lua)

## What earns a promotion?

A full season contributes up to 25 appearance credits. A player must still have a qualifying performance when a slot opens. A neutral full season clears the streak. Borderline results in tiers E through B pause it. A qualifying season in the opposite direction clears the previous streak.

| Starting tier | OVR | Positive score | Credits to promote | Negative score |
| --- | --- | --- | --- | --- |
| F | 75 or less | 70+ at 75 OVR | 25 | No lower tier |
| E | 76–81 | 80 (floor 74) | 50 | 30 or less |
| D | 82–85 | 88 (floor 82) | 50 | 45 or less |
| C | 86–88 | 94 (floor 89) | 50 | 60 or less |
| B | 89–91 | 97+ | 75 | 75 or less |
| A | 92–95 | Ranked finish | Two qualifying finishes per point | Depends on OVR |

A player can move within a tier while waiting. Two qualifying negative seasons trigger relegation. At 92, 93 and 94, gaining one point requires two top-three, top-two or first-place finishes respectively. Maintaining 92 or 93 requires a score of at least 85 or 95. At 94 and 95 the player must finish in the top ten or five. Two misses cost one point. Rankings cover qualified players visible to the career.

## How the thresholds adjust

Before any promotions, count players by starting tier across the men's database. For every 19,343 players, the reference sizes are 210 in D, 47 in C and 16 in B. These are calibration targets. Admission limits are checked separately.

Each threshold falls linearly from its usual value at 100% of the destination target to its floor at 50% or less. With 12 players in B against a target of 16, C → B requires 91.5. The two-point pause zone below the threshold moves with it. The preview shows the thresholds rounded to one decimal place. Decisions use full precision.

The F threshold stays at 70. Even with an empty A tier, B → A requires three qualifying full seasons at 97 or above and an available slot.

## Who gets evaluated?

The script combines recognized club competitions and excludes international appearances. It adjusts match ratings for club strength, standardizes them by primary position, then ranks the scores together. It needs at least 80 eligible reference players after filtering. Unrecognized competitions, transfers and position changes can suspend evaluation.

- **25 or more appearances** allow full evaluation.
- **5–24 appearances** pull the score toward the expectation for the player's OVR group. Qualifying performances from ten appearances can earn partial credit below tier B. Short seasons never count as bad seasons for the sports streak.
- **Fewer than five appearances** leave development mostly to bounded native growth.
- **Age 32 and above** with fewer than five appearances can trigger a one-step decline after two qualifying native drops at a tier floor or in A.

The model relies on appearances. It cannot separate a five-minute cameo from a full match.

## Native growth at 75 and 81

Below 25 club appearances, a player starting at 75 can still qualify for 76 if the game raises his OVR above 75. At **81**, a native push means the player starts at 81 and the game raises him to at least 82 before review.

| Club appearances | Route from 81 to 82 |
| --- | --- |
| 0–4 | One native push qualifies. |
| 5–24 | Two consecutive qualifying pushes are required for the native route. Each season with 5–24 appearances must score strictly above 30 after adjustment. |
| 25+ | Only the regular sporting route applies. |

An invalid season, a missing push or a full season resets the native counter. A blocked qualifying push counts toward the next review. A low short-season score cannot trigger sporting relegation. Sporting credits remain separate and every promotion still needs a slot.

## History compatibility

Version 1.1 reads both `FCD1` and `FCD1.1` state headers. On loading v1.0 data, the native counter at 81 resets once because older records lack the previous adjusted score. Sporting streaks and POT history carry over. Filenames stay the same. Generate a new preview with v1.1 before applying. Completed seasons stay locked. To return to v1.0 after writing new state, restore the matching pre-upgrade career and history together.

## Limits and potential

Admission limits for tiers E, D and C move from 1,630 / 268 / 72 in years 1–5 to 1,481 / 220 / 60 by year 10. At 89 and above, limits are cumulative. The initial 89+ limit of 23 falls to 17 and 92+ falls from four to three. Limits for 90+, 91+, 93+, 94+ and 95 are 9, 5, 2, 1 and 1. Existing players retain their places unless another rule causes decline.

Potential uses five comparisons with different club adjustments and peer counts. A disagreement pauses the streak. Two confirmed signals in the same direction can move potential by one. An exceptional player aged 23 or younger can earn two immediately. The model deducts same-direction changes already made by the game and keeps eligible players between their resulting OVR and 95 POT. A new OVR floor can therefore raise POT independently of a performance award.

Attribute edits use the primary position weights and preserve the player's modifier. A blocked native gain is reversed first through attributes that actually increased. The scripts do not change listed positions. Excluded records can retain values outside model limits.

## Porting to a later edition

FC 27 and later releases are unverified. Start in a separate branch. Keep FC 26 usable while investigating.

1. Inspect the target Live Editor API for career ID, game date, database access, season stats and development plans. Verify competition IDs and the scale of cumulative match ratings.
2. Check position IDs, birth dates, attribute names, rounding, modifiers and the OVR formula on a read-only sample. Track skipped players by reason.
3. Isolate the new edition's state files and schema. Confirm that a renamed or copied save cannot consume the wrong history.
4. Run the synthetic tests. Check a disposable offline save before and after applying, saving, reloading and advancing one season. Include a player from the manager's club and a player from a CPU club.
5. Record the game build, Live Editor version, exclusions and observed differences before claiming support. Publish aggregate findings only.
