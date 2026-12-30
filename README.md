
<!-- README.md is generated from README.Rmd. Please edit that file. -->

# PExEasy: health economic models without code

<!-- badges: start -->
<!-- badges: end -->

**Build, check and analyse the decision models that health technology
assessment (HTA) needs, in your browser, free, with every result
reproducible in R.**

Today a credible model means a spreadsheet (hard to check, limited
analyses) or programming in R (out of reach for most analysts and
reviewers). PExEasy closes that gap. It covers Markov models,
partitioned survival models, decision trees and patient-level
simulations, and every model it builds is also an R object, so analysts
who prefer code get exactly the same results.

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
  and patient-level simulations (on PExEasy’s simulation engine); health
  states, strategies, parameters with their uncertainty, calculations
  and lookup tables, and transitions or survival curves written as
  formulas; costs by category, utilities and one-off values; time spent
  in a state; parametric, cure and spline survival curves; a guided view
  for researchers new to these models, with a model built step by step
  from questions.
- **The model in Excel:** a live workbook whose formulas compute the
  model as PExEasy does, so that a change of an input changes every
  result; Excel’s data tables run the one-way, two-way and probabilistic
  analyses again, and a macro runs a patient-level simulation again with
  PExEasy’s random numbers.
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
agrees with 11 other R packages: BCEA, dampack, flexsurv, flexsurvcure,
heemod, hesim, mgcv, rdecision, survHE, voi and WARDEN. See [the
validation
article](https://pexeasy.ipen.page/articles/pexeasy_validation.html).

## Status

This is version 1.0.0, the first public release. Markov models,
partitioned survival models, decision trees and patient-level
simulations are complete in the web version and in R; the web version
installs the simulation engine from the website at a visit’s first
simulation run. [About
PExEasy](https://pexeasy.ipen.page/articles/about.html) lists the known
limitations.

## Your data

In the web version, R and the app run inside the web page: the models,
files and figures you open are not sent anywhere, and a link keeps its
model after the `#` sign, which browsers do not send to the website. The
browser keeps a copy of the model you work on, and the versions you
keep, until you forget them. Cloudflare, which serves the website, sees
the IP address of each visit and counts visits without keeping anything
in your browser. In R, everything runs on your computer. [About
PExEasy](https://pexeasy.ipen.page/articles/about.html#your-data) says
more.

## Using the results

PExEasy comes with no warranty. Its results are only as good as the
model and its inputs: have them checked by someone who knows the methods
before they inform a decision.

## Report a problem

In [GitHub’s Issues](https://github.com/aaqibsh/PExEasy/issues), which
anyone can read: never post patient data, confidential prices or
confidential models there. For anything private, write to
<support@ipen.page>.

## Contributing

Help of every kind is welcome: problems, ideas, documentation and code.
[The contributing guide](.github/CONTRIBUTING.md) explains how to start,
and [AGENTS.md](AGENTS.md) describes the code and its rules for people
and AI coding assistants alike. Everyone who takes part follows the
[code of conduct](.github/CODE_OF_CONDUCT.md).

## Documentation

- [What PExEasy does](https://pexeasy.ipen.page/articles/features.html)
- [Examples](https://pexeasy.ipen.page/articles/examples.html), each of
  which opens in the app with one click
- [Guide to PExEasy](https://pexeasy.ipen.page/articles/pexeasy.html)
- [About PExEasy](https://pexeasy.ipen.page/articles/about.html): its
  status, data, licence and credits, and running it on a server
- [Reference](https://pexeasy.ipen.page/reference/index.html)
- [`dev/decisions/`](dev/decisions/README.md) in the repository gives
  the reasons for the main build decisions, one file each.

## Who made PExEasy

PExEasy was made by Claude, under the ideas of the Lab of
Pharmacoeconomics (Dr. Pradeep Dwivedi), Department of Pharmacology, All
India Institute of Medical Sciences, Jodhpur.

## Built with

- **The app:** shiny, bslib and jsonlite. **The web version:**
  [webR](https://docs.r-wasm.org/webr/) and
  [Shinylive](https://posit-dev.github.io/r-shinylive/).
- **The simulation engine:** adapted from
  [WARDEN](https://jsanchezalv.github.io/WARDEN/) 2.0.6, by Javier
  Sanchez Alvarez, with contributions from Gabriel Lemyre and Valerie
  Aponte Ribero (see below).
- **Computing:** Rcpp; future, foreach, doFuture, parallelly and
  progressr, to run on several cores; data.table, purrr, zoo, MASS,
  flexsurv and lifecycle.
- **Published methods**, written anew so that they also run in a
  browser: the reconstruction of patient data from Kaplan-Meier curves
  of Guyot and colleagues (2012); the EVPPI by regression of Strong and
  colleagues (2014), with the splines of mgcv and the settings of voi;
  the correlated draws of heemod; the survival distributions of
  flexsurv.
- **Checked against** published models and eleven R packages: BCEA,
  dampack, flexsurv, flexsurvcure, heemod, hesim, mgcv, rdecision,
  survHE, voi and WARDEN (see [the validation
  article](https://pexeasy.ipen.page/articles/pexeasy_validation.html)).
- **Examples** from published models and from the documentation of
  rdecision, hesim, WARDEN and the Sick-Sicker tutorials, each crediting
  its source (`?pex_example`).

**The simulation engine.** Patient-level simulation is one of the things
PExEasy does. For it, PExEasy built its own model format, checks, app
pages, step-by-step builder and analyses, and to run the events it
adapted WARDEN’s engine rather than writing one. PExEasy corrected
errors in the engine’s draws of times to events, in `qtimecov()` and
`luck_adj()` and in its summaries of probabilistic results; gave each
simulated patient a random number stream of its own; checks values
before they reach the engine; and stops a simulation when a patient has
more than 100,000 events in a strategy. WARDEN’s authors are listed as
copyright holder and contributors of the code PExEasy includes; they
have not reviewed PExEasy. PExEasy builds on tested tools wherever it
can, and credits each one.

`?PExEasy` and `inst/COPYRIGHTS` give the details.

## Citation

`citation("PExEasy")` gives the citations of PExEasy and, for its
patient-level simulations, WARDEN.

## Licence

GPL (\>= 3): PExEasy is free software, which you can use, share and
change under the licence’s terms, and it comes with no warranty.
