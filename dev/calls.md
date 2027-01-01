# Calls on the open points (25 December 2026)

On 25 December 2026 the user asked for a practical call on every open
point, listed for later reference: "can you not just take a practical
approach to call and all of them and just list them for my reference
later? If there's anything which is very ... direction changing ... do
let me know."

These are Claude's calls, made under the user's standing delegation
("you take decisions"; "Take practical decisions, practical, robust
decisions, and we can revisit later"). They are not the user's
approvals. The user can overturn any of them. The entries in
`DECISIONS.md` keep their **[discuss]** marks until the user has read
this page; D232 records the page itself.

What the calls mean:

- **Keep**: the decision stands as built. Nothing to do.
- **Testing pass**: a change to code or tests. The user deferred testing
  passes (25 December 2026), so these changes are made while building, in
  11.102, and run at the next testing pass. Each test change also goes
  into `progress.md`'s "Changed tests".
- **Release check**: a check by hand before the release.
- **Later**: a backlog item. `PLAN.md` section 8 lists it with the other
  due items.

## The one point that changes direction (answered)

Start the testing pass now, before any more features. The suite last ran
whole at 11.9 (41 files, 1,318 blocks). There are now 53 files and 1,572
blocks. About 250 blocks and 12 files have never run in a full suite.
Since 11.9 each batch ran at most its own test files, and the latest ones
(11.94 to 11.101, among others) ran none. This goes against the standing
"test later", so the user decides. The user's answer (25 December 2026):
"no testing passes now, we have to keep developing now, test passes come
later" (`PLAN.md` 8.6).

## The test questions of 24 December

| # | Question | Call | When |
|---|---|---|---|
| 1 | Keep my corrections to two tests of 11.21 and 11.22? One compared a number that kept its column name. The other expected rows shared by the strategies, which `pex_model()` copies to each strategy. | Keep both. They fixed the tests' own mistakes, and what the tests check is unchanged. | Nothing to do |
| 2 | Keep two 11.23 tests corrected before their first run? One had a stray space in a pasted formula. The other expected no warnings, where the model rightly gives two unrelated ones. | Keep both. | Nothing to do |
| 3 | Keep or remove the 11.24 test "a simulation multiplies the characteristics' ratios of death from other causes"? | Keep. It guards a real bug that a browser walk found. | Nothing to do |
| 4 | Count years below 0 as 0 in a simulation's rows at the start (`max(0, years)`)? This changes two expected rows of the 11.25 tests. | Yes. The Markov model and the simulation's later draws already count them as 0. | Testing pass |
| 5 | Change the app test "the parts of the app that need time or states are shown for models with cycles"? | Yes, as written in progress.md 11.26. `res_survival` and `res_horizon` move to the check over every model but a tree, since D168 shows them for simulations. | Testing pass |
| 6 | Remove the test "the R script of a simulation runs its threshold and its base case's budget impact"? | Remove it. It tests a feature that was misread in the design: a simulation's script holds its base case alone. Analyses in that script go to the backlog. | Testing pass |
| 7 | Correct `draw_tte()`'s normal draws, which are 1 lower by default? | Yes. `beta_tx = NULL` becomes the default, meaning no effect for any distribution. `pex_validate()`'s warning goes, with its test and the skipped test, and NEWS and `inst/COPYRIGHTS` say so. Results change only for a normal `draw_tte()` written without `beta_tx`, which now gives the right numbers. The pass checks the examples. | Testing pass |
| 8 | Stop warning about normal parameters that give a conditional Gompertz shape? | Yes. The shapes join `.pex_des_signed_args`, since the corrected functions take any sign. One test changes. | Testing pass |
| 9 | Remove `pex_validate()`'s warning about `qtimecov()` steps above 0.1? | Yes. The correction made it untrue. Its part of the test and its NEWS sentence go too. | Testing pass |
| 10 | Accept Gompertz shapes of 0 or below in `qtimecov()`? | Yes, as the corrected `qcond_gompertz()` does. The formulas' refusal goes, and its test line changes. | Testing pass |
| 11 | WARDEN's results summaries, which PExEasy does not call | (a) "7,167 (NA; NA)" becomes "7,167": no brackets when there is no interval. (b) NA, not 0, for a missing net benefit: keep. (c) The added checks and their test block: keep. (d) Without dplyr, `ceac_des()` and `evpi_des()` stop with a clear message to install it. They are not rewritten in base R. | Testing pass for (a) and (d) |

## Earlier calls, confirmed

- **D158:** automatic previews only from the main working branch. Keep.
- **D173:** the effect that fades. Keep all five points:
  - the fade is a straight line on the ratio scale;
  - costs don't fade;
  - patient characteristics' effects don't fade;
  - the fade counts from the start;
  - fading years of 0 or below stop the effect at once.
- **D174:** keep all seven calls.
  1. The Tegaderm tree has no PSA. Adding one later, from the source's
     means turned into medians, is a backlog item.
  2. Keep the cross-check's labels.
  3. Keep the shorter Suggests.
  4. Keep the trapezoid for the knee example.
  5. The microsimulation's cost was 2.27 standard errors off at seed 1.
     Treat it as chance, and check it again in the large cross-check
     (4-standard-error band).
  6. Keep HIV as the app's first example.
  7. Keep the wording.

## The open points of each decision

The numbers in brackets are the points of each decision's **[discuss]**
bullet.

| Decision | Call |
|---|---|
| D50 EVPPI by regression | Done since: groups (D69, D93), standard errors (D108), EVSI (D106). The EVPPI over a range of thresholds: later. |
| D55 Curves in formulas | Done (D110 to D112, D121). |
| D106 EVSI | Keep (1) to (3): standard errors came with D108 and the ENBS with D107. (4) Other study designs: later. (5) Saving the card's choices, and an EVSI in the R script: later. |
| D107 ENBS | Done: smoothing and continuous discounting (D213), uncertain costs (D109). |
| D108 Standard errors | Keep all. |
| D109 A study's uncertain costs | Keep all. Log-normal costs for skewed intervals: later, if asked. |
| D149 hesim's hip simulation | (1) A function for times from rates that change at given ages: later, with the life table in the builder's simulations (D192). (2) Done (`thr_sim`). (3) Keep. |
| D150 Limits for strangers' files | Keep both: no size limit on cohort models, and a fixed event limit until a model needs more. |
| D162 to D166 The builder's simulations | Keep all. D162's (1) and (2) are done (D163 to D166, D179). D166 (8) is test question 3. |
| D167 Years of effect and cost | Keep (1) to (6); D173 added the fade. (7) is test question 4. |
| D168 A simulation's results over time | Keep (1) to (7). (8) is test question 5. |
| D169 A simulation's threshold and two-way | Keep all. |
| D170 WARDEN's distribution helpers | Keep (2), (3), (5), (6), (7). (1) is test question 7; (4) is test question 8. |
| D171 WARDEN's `qtimecov()` | Keep (3) to (7), (9), (10). (1) is test question 9; (2) is test question 10. (8) Later: give `qtimecov()`'s own messages the clarity of PExEasy's checks, then drop those checks, which add 7% to 39% to such runs. |
| D172 WARDEN's results summaries | Test question 11. (4) is moot: tidyr left Suggests (D174). |
| D175 hesim's cancer simulation | Keep all. The curves' coefficients in its PSA: later, if asked. |
| D176 Results by state of a simulation | Keep (1) to (4) and (6). (5) Yes: the builder's simulations set the state item, so their results split by state. The builder's tests list the items, so they change. Testing pass. |
| D177 to D180 | Keep all. |
| D181 Simulations in the browser | Keep (1) and (4). (2) Later: cache the engine's build in the workflows, so previews take minutes less. (3) Release check. |
| D182 The timed short run | Keep. |
| D183 Dirichlet | Keep (1) to (4). (5) Later: an example uses it. |
| D184 Kaplan-Meier with a tail | Keep (2) and (3). (1) Later: a tail fitted only to the data after a chosen time, as appraisals often do (on the list of additions). |
| D185 The PSA of every scenario | Keep (4); (3) is done (D187). (1) Later: the report, methods and script include it. (2) The value of information by scenario, if asked. |
| D186 Transitions as yearly rates | Keep all. |
| D187 The PSA of every subgroup | Keep (1), (3), (4). (2) Later, with D185. |
| D189 CHEERS 2022 checklist | Keep (1) and (3). (2) Later: an appendix of the report. |
| D190 Reference cases | Keep (3) and (4). (1) Later: add the Netherlands, Germany, Ireland and Scotland once their documents are read. (2) and (5) Release check. |
| D191 Life tables | Keep all; D192 did (4). |
| D192 The builder's life table | Keep (2) to (4). (1) Later: the table itself in the builder's formulas, with D149's function. |
| D193 Simpson's rule; D194 beta-PERT | Keep all. |
| D195 The builder's partitioned survival model | Keep all. Later: the builder offers the general population's risk of death as the lowest (D225), which did not exist when D195 was built. |
| D196 to D207 | Keep all (D196 (4): no Sobol points). |
| D208 Rank correlations | Keep (1) to (3). (4) Later: map the names of pasted matrices. |
| D209 Truncated normal | Keep all. |
| D210 Templates | Keep all. A simulation template: later. |
| D211, D212 | Keep all. |
| D213 VOI extras | Keep (1) to (3). (4) Done (D221). |
| D214 to D218 | Keep all (D216 (4) is done by D218). |
| D219 Standardised curves | Keep all. A cycle's probability from a survival formula: later, if the 5,000-character limit bites. |
| D220 A horizon per subgroup | Keep all. |
| D221 EVSI made elsewhere | Keep (1), (2), (4). (3) Testing pass: the cross-check passes voi's EVSI directly. |
| D222 People already in a state | Keep all. |
| D223 NICE severity | Keep (2), (3), (5). (1) Release check against NICE's manual. (4) Done by D226 (`pex_utility_norms()` gives the utilities). |
| D224 `pex_verify()` | Keep (1) to (4). (5) Later: the methods describe the checks. |
| D225 General population's risk of death | Keep all. |
| D226 Utility norms | Keep all. (1) Optional: an email to the DSU before the release. (6) Later: a `pex_verify()` check of utilities above the norms. |
| D227 Excel workbook | Keep (2) and (4). (1) A live Excel model is on the list of additions. (3) Release check: open it in Excel. |
| D228 Prices and currencies | Keep (1) to (3) and (5). (4) Release check: rebuild the snapshot. |
| D229 DCEA | Keep (1) to (3), (5), (6). (4) and (7) Later: the report, methods, workbook, script and saved inputs, then a PSA. |
| D230 Treatment sequences | Keep all. |
| D231 Other languages | Keep (1) and (3) to (6). (2) Release check: a native reader in the field reads each language before the announcement. |

## The calls applied while building (11.102, done; tests not run)

1. Test questions 4 to 11 (code and tests as above).
2. D176 (5): the builder's simulations set the state item.
3. D221 (3) and `PLAN.md` 7.3 item 16a, in the cross-check script.
4. `CLAUDE.md`'s lines on WARDEN's corrections that "await the user".

The next testing pass then runs the suite in both locales, `R CMD
check`, the full cross-check, the web check in three browsers and a review
of everything changed since 11.9.

## The open points of D234 to D253 (1 January 2027)

These decisions came after this page was written and kept their
**[discuss]** bullets, the points a reasonable team could weigh otherwise.
Listed here so that the review (T13) has them in one place; none changes
direction. After 30 December 2026 (D385), calls that set the direction or
show a limit go to the owner before they are built, so later decisions have
no such bullets.

| Decision | Call |
|---|---|
| D234 A source for each parameter | Keep all: one free-text column; parameters only; the templates and the builder's answers without sources, so that the checklist asks for the user's own. |
| D235 Everything in the report, methods, workbook and script | Keep (1) to (3): the distributional analysis's inputs are not saved with the model, so the script writes them as a template. (4) Done since (`pex_voi_by()`, D295). |
| D236 A Kaplan-Meier curve with a tail fitted to the later data | Keep all: the tail's clock restarts at the join, the usual piecewise approach. |
| D237 The builder's life table | Keep all. |
| D240 Accessibility basics | Keep (1) and (3). (2) A full audit with a screen reader is T17, after the release. |
| D241 Quality of life against the population norms | Keep (1) and (3). (2) Changed since: the norms of 8 more countries (D281). |
| D246 The EVPPI over a range of thresholds | Keep (1): the regressions fitted again at each threshold. (2) Done in round 25: the app, the report and the methods. |
| D247 Other designs of a study's EVSI | Keep (1) and (2). (3) Moot: other languages were cancelled. |
| D249 Discount rates that change after some years | Keep (1) and (3). (2) Changed since: simulations take them (D413). (4) Changed since: several steps (D261). |
| D253 An average of fitted survival curves | Keep all; an average can also be a Kaplan-Meier curve's tail (D415). |

