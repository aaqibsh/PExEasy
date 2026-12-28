# What PExEasy needs from an evidence synthesis tool

25 December 2026. Shared with the user as a document to check with the
developer of their meta-analysis tool (a separate project: master items 8
to 11, not planned in PExEasy).

## Purpose

PExEasy needs pooled inputs that it can read straight into a model's
parameters with their uncertainty kept, so it leaves evidence synthesis to a
dedicated tool. PExEasy builds decision trees, Markov models, partitioned
survival models and patient-level simulations, and runs one-way,
probabilistic and value-of-information analyses, in R and in the browser.
This page lists the analyses and exports it would use, for the developer to
mark what the tool has now and what is planned.

## The export that matters most

The single most useful output is a table of joint samples that PExEasy can
load without retyping. Whatever the analysis, PExEasy needs one of these two
forms, plus names, units and provenance:

- **Joint samples:** one row per draw and one column per quantity, with all
  quantities of the same draw on the same row. Correlations (between
  treatments in a network, or between a curve's parameters) then carry into
  the model's probabilistic analysis. PExEasy loads such a table as a set of
  samples and draws whole rows (`pex_set_samples()`, D127).
- **Summaries with covariance:** for each quantity, its estimate, scale
  (natural, log or logit) and standard error on that scale, and for several
  quantities their covariance matrix on that scale. PExEasy then draws from
  a multivariate normal (`pex_set_covariance()`, D65).
- **Names and units:** code-safe names (letters, digits and underscores,
  starting with a letter), the reference treatment, the time unit of every
  probability and rate, and the currency and price year of costs.
- **Provenance:** the studies included, the model settings (fixed or random
  effects, priors, chains, seed) and the tool's version, so an HTA report can
  cite them. PExEasy keeps a source for every parameter (D234).

## Analyses by priority

| # | Analysis | What PExEasy needs from it | Priority | In the product | Planned |
| --- | --- | --- | --- | --- | --- |
| 1 | Pairwise meta-analysis of one input: fixed and random effects, for ratios, differences, proportions, rates and means | Pooled value, standard error on the analysis scale, interval, heterogeneity (tau², I²), prediction interval, and a distribution for the PSA | Must | | |
| 2 | Indirect comparison (Bucher) | A versus C from A versus B and C versus B, with its standard error | Must | | |
| 3 | Network meta-analysis of relative effects, frequentist or Bayesian, with multi-arm trials | Every treatment versus the reference as joint samples, or estimates with their covariance; inconsistency checks | Must | | |
| 4 | Baseline outcome of the reference treatment, pooled apart from the relative effects (NICE DSU TSD 5) | The reference's probability, rate or survival, with its uncertainty | Must | | |
| 5 | Survival network meta-analysis: fractional polynomial, piecewise exponential, parametric or spline models | Each treatment's curve as a distribution and parameters in a stated parametrization, with joint samples; or time-varying hazard ratios as formulas with coefficients | Should | | |
| 6 | Population-adjusted comparisons: MAIC, STC, ML-NMR (NICE DSU TSD 18) | Adjusted relative effects with bootstrap or posterior samples; weighted Kaplan-Meier or fitted curves; the effective sample size | Should | | |
| 7 | Pooling of utilities and costs | Pooled means with standard errors, and each study's instrument or price year | Should | | |
| 8 | Correlated outcomes synthesized jointly, such as progression-free and overall survival | Joint samples across the outcomes | Nice to have | | |
| 9 | Meta-regression, such as on age or baseline risk | Coefficients with their covariance, for inputs by subgroup | Nice to have | | |

## Details of the export

A CSV file with a header row per analysis is enough; JSON is fine too. The
points below decide whether PExEasy can read a file as it stands:

- **Scale:** each column says whether it is on the natural, log or logit
  scale; PExEasy can transform values with formulas.
- **Survival curves:** the distribution and its parameters in a stated
  parametrization: Weibull (shape, scale) or Weibull proportional hazards,
  Gompertz (shape, rate), lognormal (meanlog, sdlog), log-logistic (shape,
  scale), generalized gamma (mu, sigma, Q), or Royston-Parmar splines
  (coefficients, knots, scale). flexsurv's parametrizations are read
  directly, and survreg's and Stata's are converted (`pex_survival_curve()`,
  D121, D204).
- **Size:** 1,000 to 10,000 draws is enough; thinning is fine if the rows
  stay joint.
- **Repeatable runs:** an R package or command line would let PExEasy's R
  scripts rerun the synthesis; a browser tool alone is fine if its exports
  are complete.

## Questions for the developer

1. Which of the nine analyses are in the product now, which are planned, and
   which are not?
2. Can it export joint samples, one row per draw? If not, the covariance
   matrix of the estimates?
3. Which survival models and parametrizations does it fit, and are curve
   parameters exported with their samples?
4. How does it handle multi-arm trials, zero events and small numbers of
   studies?
5. Has it been checked against established software such as meta, metafor,
   netmeta, multinma or gemtc?
6. Is there an R package, an API or a command line, or only a browser
   interface, and under what licence?
7. Can an export carry the studies, settings and version used, for citation
   in an HTA report?
