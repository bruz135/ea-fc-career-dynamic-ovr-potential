# Annual progression rules

[Quick start](../README.md) · [Rating model](../src/ratings.lua) · [Tier rules](../src/progression.lua)

## What earns a promotion?

A full season contributes up to 25 appearance credits. A player must still have a qualifying performance when a slot opens. A neutral full season clears the streak. Borderline results in tiers E through B pause it. A qualifying season in the opposite direction clears the previous streak.

| Starting tier | OVR | Positive score | Credits to promote | Negative score |
| --- | --- | --- | --- | --- |
| F | 75 or less | 70+ at 75 OVR | 25 | No lower tier |
| E | 76–81 | 80+ | 50 | 30 or less |
| D | 82–85 | 88+ | 50 | 45 or less |
| C | 86–88 | 94+ | 50 | 60 or less |
| B | 89–91 | 97+ | 75 | 75 or less |
| A | 92–95 | Ranked finish | Two qualifying finishes per point | Depends on OVR |

A player can move within a tier while waiting. Two qualifying negative seasons trigger relegation. At 92, 93 and 94, gaining one point requires two top-three, top-two or first-place finishes respectively. Maintaining 92 or 93 requires a score of at least 85 or 95. At 94 and 95 the player must finish in the top ten or five. Two misses cost one point. Rankings cover qualified players visible to the career.

## Who gets evaluated?

The script combines recognized club competitions and excludes international appearances. It adjusts match ratings for club strength, standardizes them by primary position, then ranks the scores together. It needs at least 80 eligible reference players after filtering. Unrecognized competitions, transfers and position changes can suspend evaluation.

- **25 or more appearances** allow full evaluation.
- **5–24 appearances** pull the score toward the expectation for the player's OVR group. Qualifying performances from ten appearances can earn partial credit below tier B. Short seasons never count as bad seasons for the sports streak.
- **Fewer than five appearances** leave development mostly to bounded native growth. For incomplete seasons below 25 appearances, native growth across 75 can open a route to E. Two consecutive native pushes from 81 can open a route to D. Both are subject to available places.
- **Age 32 and above** with fewer than five appearances can trigger a one-step decline after two qualifying native drops at a tier floor or in A.

The model relies on appearances. It cannot separate a five-minute cameo from a full match.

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
