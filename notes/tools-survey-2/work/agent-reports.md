# The agents' final reports (steps 3 and 4)

Each agent ended with a short report of its counts and the judgments it
found hardest. They are condensed here, in the agents' own terms, as a
record of how the files in this folder were made; the files themselves are
the results. The extraction agents' reports (step 2) are reflected in the
inventories' `limits` and `to_test` fields and in `tool-selection.md`.

## Consolidation by group (step 3a, `consolidate-brief.md`)

| Group | Tool features | Candidates | Mapped | Left out | From one tool only |
|---|---:|---:|---:|---:|---:|
| g1 Model structures, computing and performance | 308 | 108 | 297 | 11 | 42 |
| g2 Inputs and parameters | 242 | 73 | 233 | 9 | 26 |
| g3 Survival analysis, evidence and calibration | 232 | 95 | 221 | 11 | 51 |
| g4 Sensitivity, probabilistic analysis, value of information | 319 | 84 | 317 | 2 | 33 |
| g5 Results and outcomes, reporting and export | 317 | 91 | 298 (299 after deviation 4) | 19 (18) | 34 |
| g6 Interface, collaboration, quality, licensing, learning | 506 | 120 | 491 | 15 | 30 |

Hardest judgments, as reported:

- **g1:** tunnel states, memory variables and clock-reset hazards merged as
  time in state, the choice of clock kept apart; per-individual variables
  (trackers, attributes, labels) merged, shared variables apart;
  process-oriented and health economic discrete event simulation merged,
  resource constraints and continuous-time multi-state simulation apart;
  bundled features mapped to their main capability; six Excel settings
  left out as general software.
- **g2:** four distribution candidates kept apart (library, input
  distribution, visual chooser, density functions); empirical and custom
  distributions merged; patient populations from data merged with bootstrap
  resampling of profiles; Excel's spreadsheet constructs left out but its
  math, lookup and financial functions kept; discount rates and functions
  merged, half-cycle and within-cycle corrections apart.
- **g3:** survival fits split by distribution, curves from given parameters
  merged; descriptive statistics, regression and forecasting kept as input
  estimation; optimization in four candidates; calibration by search and
  Bayesian calibration apart; peer-reviewed application papers treated as
  eligible sources.
- **g4:** spreadsheet what-if tools mapped to the analyses they perform;
  sensitivity analysis with a simulation at each value apart from one-way
  analysis; uncertainty of fitted models split three ways (parameter draws,
  bootstrap refits, correlation matrices); EVPPI and EVSI kept apart by
  method; bundled features mapped to one candidate, which costs some tools
  marks (the problem behind deviation 3).
- **g5:** frontier plots merged with the cost-effectiveness plane, full
  incremental analysis apart from ICERs against one comparator; all
  within-cycle corrections merged; two sources judged not eligible (one of
  them restored by deviation 4); bundled features mapped to their main
  capability; most Excel aggregation and chart features left out.
- **g6:** apps launched from R counted as graphical interfaces, browser
  platforms as running in a browser; one candidate for sharing models
  online; automatic structure checks apart from input validation and
  formula errors; an open-source engine counted as an open-source license;
  example models split into disease examples and general libraries.

## Joining the groups (step 3b, `reconcile-brief.md`)

571 candidates gave 476 master features in 14 areas; 95 candidates were
merged into 84 of other groups. The 252 limits were mapped in 318 rows: 18
name features as absent (50 rows), 208 as restricted (237), 5 both, 31
name none. Hardest judgments: fitting 14 areas meant joining the interface
with platforms and computing, and general distribution fitting with
survival; TreeAge's two within-cycle corrections merged into the
all-methods feature; patient attributes merged into individual attributes,
covariate heterogeneity into covariate-predicted inputs; payer uncertainty
burden merged into expected loss; blanket limits ("does not build the
model", "computes no EVPPI", "EVSI coming soon") marked absent on every
feature they rule out, and "must be programmed by the user" as restricted.

## Re-check of the sample (deviation 2, `verify-brief.md`)

Of 52 sampled features, 40 confirmed, 7 confirmed in part, 0 not supported,
5 pages unavailable (not worked around). Small omissions were counted as
confirmed with a note; a stricter reading would move four more to "in
part".

## Links of bundled features and add-ons (deviations 3 and 5, `bundle-brief.md`)

| Part | Tools | Features checked | Links | Add-ons: part of the tool, separate, unclear |
|---|---|---:|---:|---|
| a | Amua, AnyLogic, Arena, BaseCase, BCEA, Crystal Ball | 446 | 163 | 12, 17, 4 |
| b | dampack, DARTH, DICE, Excel, flexsurv, heemod, hēRo3 | 459 | 248 | 21, 5, 2 |
| c | hesim, IPDfromKM, OpenMarkov, rdecision, @RISK, SAVI, SilverDecisions, simmer | 464 | 179 | 33, 5, 1 |
| d | Simul8, survHE, TreeAge, voi, WARDEN | 489 | 297 | 7, 10, 1 |

Hardest judgments, as reported: a capability linked only when the
feature's text says the feature provides it, not when it is only its input
or context (a plot of PSA results is not PSA); Arena's analyzers part of
the tool by its vendor paper, OptQuest for Arena unclear; Excel's Solver
and Analysis ToolPak part of Excel, Inquire part of it although only some
editions include it, Power Pivot unclear; the DecisionTools Suite's
components part of the suite, Predict! and the @RISK Agent separate;
survHE's Bayesian fits separate (they need its INLA or HMC modules), so no
link from its built-in fitting function; TreeAge's Excel and TPWeb
features part of TreeAge, Simul8's Minitab features separate. The agents
named links less certain than the rest: TPWeb as running in a browser,
TreeAge's dashboards as K19, WARDEN's input levels as H24, Simul8's state
charts as continuous-time multi-state simulation, IPDfromKM's server-side
computation, and TreeAge's EVPPI of chosen distributions as EVPPI of groups.

## PExEasy's rating (step 4, `pexeasy-brief.md`)

| Areas | Yes | Partial | No | Out of scope |
|---|---:|---:|---:|---:|
| A to D | 57 | 28 | 26 | 1 |
| E to G | 55 | 28 | 26 | 0 |
| H to J | 71 | 17 | 20 | 0 |
| K to N | 76 | 33 | 38 | 0 |

Hardest judgments, as reported: linked subtrees, several decisions, Bayes'
revision and combined probabilities Partial (the user writes the formula);
a continuous-time cohort Partial (exact rates per cycle, no differential
equation solver); correlated patient characteristics Yes only through
`mvrnorm()` in a formula; spline fits Partial (knots cannot be placed);
mixture cure Partial (logistic link only); the odds ratio on a curve
Partial, the acceleration factor and time shift Yes; discount rates in
sensitivity analysis Partial (only in scenarios); no plot of net benefit
across willingness to pay; no histogram of PSA outcomes; options of the
simulation engine taken over from WARDEN (`ipd`, `debug`,
`continue_on_error`) counted as Yes for simulations written in R code; the
licensing features of commercial products No, as not applicable. The
rating also found that the about page said nothing is kept in the browser
and that simulations run only in R, both out of date; they were corrected
(progress 11.211).
