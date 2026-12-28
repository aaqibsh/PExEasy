# Status

28 December 2026. PExEasy 1.0.0, not yet released. The live site,
https://pexeasy.ipen.page, runs main; Claude's working branch is
`claude/magical-faraday-im7csx`.

## Where things stand

- Phase 1 of D379, this structure (D380), was merged into main on 28
  December (pull request 3). Main's protection, pull requests only with the
  check `pkgdown` required, waits on the owner's settings (T29), since
  GitHub refuses it to Claude; set by the owner on 28 December. Phase 3,
  the five largest files split (D381), is the second pull request of 28
  December. Testing waits until the website, its look included, is final;
  until then changes go live as their pull requests merge (the owner, 28
  December). Then phase 2: the checks before v1.0.0
  ([testing.md](testing.md);
  master list T1 to T7, then the owner's items T11 to T14 and T18, and the
  pilot T16). Phase 4: the release of v1.0.0, then the development version
  1.0.0.9000.
- The last full testing pass was on 22 December 2026 (11.9). Since then,
  over 330 commits added tests that were written but not run (D157).
- A side chat writes the website's story (home page, a "Why PExEasy" page,
  a launch video) on `claude/side-homepage`, waiting for the owner's approval
  of its outline. Its branch merges here when done.

## The plan

- [MASTER.md](MASTER.md), the master list, is the plan (items numbered for
  good): Open, Check test and release, After the release, Gaps and limits,
  Cancelled, Done. Its private page comes from `Rscript dev/master/build.R`.
- Nothing waits on the owner's choice. After the testing pass: items 86 and
  88. After the release: 143, 150 to 153, 253, 257, 261; a live Excel model
  (72) is built last. GitHub Issues collect others' bugs and ideas; an item
  gets an issue only if others could help (D379 9C).
- Never: infectious-disease or transmission models; meta-analysis and
  evidence synthesis (a separate project); other languages (74); templates
  of published disease models (7).

## Known bugs and limits

- The example `markov_sim` counts backward (11.13, 11.15; D45).
- WARDEN's own functions used directly in R: `draw_tte()`'s normal draws and
  the directions of `beta_tx` are WARDEN's design (D114, D170);
  `rpoisgamma()` and `draw_tte()` give R's own messages for text; draws'
  parameters are checked for the first patient only (D126);
  `extract_from_reactions()` fails on `qtimecov()`'s `function(.time)`.
- Mori for the parallel engine was evaluated and not used (D332).
- To do: definitions behind the "i" buttons (after v1); the old plan's 5.4,
  postponed (D143; [archive/plan-2026.md](archive/plan-2026.md)).

## Tests not written yet

- `run_sim_parallel()`'s PSA edge cases.
- The app's DSA and PSA buttons and plots, checked only by browser
  walkthroughs; `shiny::testServer()` covers most other flows.
- The web version: `tools/check_pexeasy_web.R` covers the start, three
  examples, two DSAs, the PSA, report, methods, files, a link, the curve
  card, the digitizer, samples, a PSA from files, a simulation's files and
  the About card; the JavaScript files have no unit tests.
