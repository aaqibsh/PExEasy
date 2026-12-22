
<!-- README.md is generated from README.Rmd. Please edit that file. -->

# PEx Easy: point-and-click decision models for health technology assessment

<!-- badges: start -->

[![R-CMD-check](https://github.com/aaqibsh/PExEasy/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/aaqibsh/PExEasy/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

PEx Easy builds, checks and analyzes decision models for health
technology assessment (HTA) without writing code: Markov models,
partitioned survival models, decision trees and patient-level
simulations. It is an app that runs in the web browser, and every model
it builds is also an R object, so analysts who prefer code get exactly
the same results.

## Try it

**In the browser, with nothing to install:** [Open PEx
Easy](https://aaqibsh.github.io/PExEasy/app/). R and the app run inside
the web page, so models never leave your computer. The first visit
downloads about 65 MB.

**In R:**

``` r
install.packages(c("PExEasy", "shiny", "bslib", "jsonlite"), repos = c(
  "https://aaqibsh.r-universe.dev", "https://cloud.r-project.org"))

library(PExEasy)
run_pexeasy(pex_example("hiv"))   # opens a published example in the app
```

The first two lines install a ready-made copy of PEx Easy from
R-universe, with the packages its app needs from CRAN. Where R-universe
has no ready-made copy (an older version of R, or Linux), R builds PEx
Easy, which needs Rtools on Windows or the Xcode command line tools on a
Mac. PEx Easy also installs from GitHub, always built on your computer:
`remotes::install_github("aaqibsh/PExEasy")`.

The same model in R:

``` r
m <- pex_example("hiv")   # the HIV model of Chancellor et al. (1997)
res <- pex_run(m)
summary(res)              # incremental costs, QALYs and ICERs
psa <- pex_run_psa(m, n_sim = 1000, seed = 1)
pex_plot_ceac(pex_ceac(psa, wtp = seq(0, 20000, 500)))
```

## What it does

- **Models:** Markov models, partitioned survival models, decision trees
  and patient-level simulations (run by WARDEN's engine); health states,
  strategies, parameters with their uncertainty, calculations and lookup
  tables, and transitions or survival curves written as formulas; costs
  by category, utilities and one-off values; time spent in a state;
  parametric, cure and spline survival curves; a guided view for
  researchers new to these models, with a model built step by step from
  questions.
- **Checks:** the model is checked as it is built, with plain messages
  that name the section and row, warnings about likely mistakes and a
  checklist of next steps.
- **Analyses:** incremental cost-effectiveness with dominance and the
  efficiency frontier; one-way (tornado), threshold, two-way and
  scenario analyses; probabilistic sensitivity analysis with correlated
  parameters; acceptability and expected loss curves; the value of
  information (EVPI, EVPPI and EVSI, per person or for a population) and
  the expected net benefit of a study; results by health state and by
  time horizon; subgroups pooled into a population; calibration to
  targets; budget impact.
- **Survival data:** curves fitted to patient data, read from fitted
  flexsurv models, made from published parameters, or fitted to patient
  data rebuilt from a published Kaplan-Meier curve, read off its figure
  in the app.
- **Saving and sharing:** model files that keep every number exactly,
  links, R scripts that rebuild the model, results as CSV, a
  self-contained HTML report and the changes between two versions of a
  model.

## Checked against published models and other packages

PEx Easy reproduces the published HIV and total hip replacement models
of Briggs, Claxton and Sculpher (2006) and the Sick-Sicker tutorial, and
agrees with 11 other R packages: WARDEN, heemod, hesim, flexsurv,
flexsurvcure, survHE, dampack, BCEA, mgcv, voi and rdecision. See [the
validation
article](https://aaqibsh.github.io/PExEasy/articles/pexeasy_validation.html).

## Status

This is version 1.0.0, the first public release. Markov models,
partitioned survival models and decision trees are complete in the web
version and in R; patient-level simulations are built in both but run
only in R. [About PEx
Easy](https://aaqibsh.github.io/PExEasy/articles/about.html) lists the
known limitations.

## Your data

In the web version, R and the app run inside the web page: the models,
files and figures you open are not sent anywhere, and a link keeps its
model after the `#` sign, which browsers do not send to the website.
GitHub, which hosts the website, records the IP address of each visit.
In R, everything runs on your computer. [About PEx
Easy](https://aaqibsh.github.io/PExEasy/articles/about.html#your-data)
says more.

## Using the results

PEx Easy comes with no warranty. Its results are only as good as the
model and its inputs: have them checked by someone who knows the methods
before they inform a decision.

## Report a problem

In [GitHub's Issues](https://github.com/aaqibsh/PExEasy/issues), which
anyone can read: never post patient data, confidential prices or
confidential models there. For anything private, write to
<support@ipen.page>.

## Documentation

- [Guide to PEx
  Easy](https://aaqibsh.github.io/PExEasy/articles/pexeasy.html)
- [About PEx
  Easy](https://aaqibsh.github.io/PExEasy/articles/about.html): its
  status, data, license and credits, and running it on a server
- [Reference](https://aaqibsh.github.io/PExEasy/reference/index.html)
- `DECISIONS.md` in the repository gives the reasons for the main build
  decisions.

## Who made PEx Easy

PEx Easy was made by Claude, from the ideas of Muhammad Aaqib Shamim.

## WARDEN

PExEasy includes the code of
[WARDEN](https://CRAN.R-project.org/package=WARDEN) (Workflows for
Health Technology Assessments in R using Discrete EveNts) by Javier
Sanchez Alvarez, with contributions from Gabriel Lemyre and Valerie
Aponte Ribero: a toolkit for discrete event simulation, with or without
resource constraints, for cost-effectiveness analysis. Its functions
(`run_sim()` and the others) and articles work as in WARDEN, except that
each simulated patient draws random numbers from a stream of its own, so
simulations give other numbers than WARDEN's, and that a simulation
stops with an error when a patient has more than 100,000 events in a
strategy. PEx Easy runs its patient-level simulations with WARDEN's
engine and is checked against it. WARDEN's authors have not made or
reviewed PEx Easy. `?PExEasy` and `inst/COPYRIGHTS` give the details.

## Citation

`citation("PExEasy")` gives the citations of PEx Easy and WARDEN.

## License

GPL (\>= 3), as WARDEN: PEx Easy is free software, which you can use,
share and change under the license's terms, and it comes with no
warranty.
