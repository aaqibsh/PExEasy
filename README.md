
<!-- README.md is generated from README.Rmd. Please edit that file. -->

# PExEasy: point-and-click decision models for health technology assessment

<!-- badges: start -->
<!-- badges: end -->

PExEasy builds, checks and analyzes decision models for health
technology assessment (HTA) without writing code: Markov models,
partitioned survival models, decision trees and patient-level
simulations. It is an app that runs in the web browser, and every model
it builds is also an R object, so analysts who prefer code get exactly
the same results.

## Try it

**In the browser, with nothing to install:** [Open
PExEasy](https://pexeasy.ipen.page/app/). R and the app run inside the
web page, so models never leave your computer. The first visit downloads
about 65 MB.

**In R:**

``` r
install.packages(c("PExEasy", "shiny", "bslib", "jsonlite"), repos = c(
  "https://aaqibsh.r-universe.dev", "https://cloud.r-project.org"))

library(PExEasy)
run_pexeasy(pex_example("hiv"))   # opens a published example in the app
```

The first two lines install a ready-made copy of PExEasy from
R-universe, with the packages its app needs from CRAN. Where R-universe
has no ready-made copy (an older version of R, or Linux), R builds
PExEasy, which needs Rtools on Windows or the Xcode command line tools
on a Mac. PExEasy also installs from GitHub, always built on your
computer: `remotes::install_github("aaqibsh/PExEasy")`.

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

PExEasy reproduces the published HIV and total hip replacement models of
Briggs, Claxton and Sculpher (2006) and the Sick-Sicker tutorial, and
agrees with 11 other R packages: WARDEN, heemod, hesim, flexsurv,
flexsurvcure, survHE, dampack, BCEA, mgcv, voi and rdecision. See [the
validation
article](https://pexeasy.ipen.page/articles/pexeasy_validation.html).

## Status

This is version 1.0.0, the first public release. Markov models,
partitioned survival models and decision trees are complete in the web
version and in R; patient-level simulations are built in both but run
only in R. [About
PExEasy](https://pexeasy.ipen.page/articles/about.html) lists the known
limitations.

## Your data

In the web version, R and the app run inside the web page: the models,
files and figures you open are not sent anywhere, and a link keeps its
model after the `#` sign, which browsers do not send to the website.
Cloudflare, which serves the website, sees the IP address of each visit
and counts visits without keeping anything in your browser. In R,
everything runs on your computer. [About
PExEasy](https://pexeasy.ipen.page/articles/about.html#your-data) says
more.

## Using the results

PExEasy comes with no warranty. Its results are only as good as the
model and its inputs: have them checked by someone who knows the methods
before they inform a decision.

## Report a problem

In [GitHub's Issues](https://github.com/aaqibsh/PExEasy/issues), which
anyone can read: never post patient data, confidential prices or
confidential models there. For anything private, write to
<support@ipen.page>.

## Documentation

- [Guide to PExEasy](https://pexeasy.ipen.page/articles/pexeasy.html)
- [About PExEasy](https://pexeasy.ipen.page/articles/about.html): its
  status, data, license and credits, and running it on a server
- [Reference](https://pexeasy.ipen.page/reference/index.html)
- `DECISIONS.md` in the repository gives the reasons for the main build
  decisions.

## Who made PExEasy

PExEasy was made by Claude, from the ideas of Muhammad Aaqib Shamim.

## Credits

PExEasy builds on the work of others:

- **WARDEN, for patient-level simulations alone.** PExEasy includes the
  code of [WARDEN](https://CRAN.R-project.org/package=WARDEN) 2.0.6
  (Workflows for Health Technology Assessments in R using Discrete
  EveNts), by Javier Sanchez Alvarez, with contributions from Gabriel
  Lemyre and Valerie Aponte Ribero, and adapts it: each simulated
  patient draws random numbers from a stream of its own, so simulations
  give other numbers than WARDEN's; a simulation stops with an error
  when a patient has more than 100,000 events in a strategy; some of
  WARDEN's distribution helpers are corrected where they gave NaN,
  ignored a standard error of 0 or a seed; `qtimecov()` gives exact
  times for every curve and `luck_adj()` checks the lengths of its
  numbers; its summaries of probabilistic results give the ICER as the
  ratio of the mean increments, and `ceac_des()` counts each simulation's
  best arm whatever the sign of its net benefit; and WARDEN's article on
  a Markov model counts each cycle once. PExEasy's
  simulation models also check their values before they reach WARDEN's
  compiled code. WARDEN's functions (`run_sim()` and the others) and
  articles otherwise work as in WARDEN. WARDEN's authors have not made
  or reviewed PExEasy.
- **R packages.** The app is built with shiny, bslib and jsonlite, and
  its compiled parts with Rcpp; the web version runs R in the browser
  with [webR](https://docs.r-wasm.org/webr/) and
  [Shinylive](https://posit-dev.github.io/r-shinylive/).
- **Published methods**, written anew in PExEasy's own code so that they
  also run in a browser: the survival distributions of flexsurv, the
  reconstruction of patient data from Kaplan-Meier curves of Guyot and
  colleagues (2012), the EVPPI by regression of Strong and
  colleagues (2014) with the splines of mgcv and the settings of voi,
  and the correlated draws of heemod.
- **Checks.** PExEasy's results are compared with published models and
  with eleven R packages (WARDEN, heemod, hesim, flexsurv, flexsurvcure,
  survHE, dampack, BCEA, mgcv, voi and rdecision) in the [validation
  article](https://pexeasy.ipen.page/articles/pexeasy_validation.html).

`?PExEasy` and `inst/COPYRIGHTS` give the details.

## Citation

`citation("PExEasy")` gives the citations of PExEasy and, for its
patient-level simulations, WARDEN.

## License

GPL (\>= 3), as WARDEN: PExEasy is free software, which you can use,
share and change under the license's terms, and it comes with no
warranty.
