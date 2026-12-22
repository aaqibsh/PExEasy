
<!-- README.md is generated from README.Rmd. Please edit that file. -->

# PEx Easy: point-and-click cohort models for health technology assessment

<!-- badges: start -->

[![R-CMD-check](https://github.com/aaqibsh/PExEasy/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/aaqibsh/PExEasy/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

PEx Easy builds, checks and analyzes cost-effectiveness models for
health technology assessment (HTA) without writing code: Markov cohort
models and partitioned survival models. It is an app that runs in the
web browser, and every model it builds is also an R object, so analysts
who prefer code get exactly the same results.

## Try it

**In the browser, with nothing to install:** [Open PEx
Easy](https://aaqibsh.github.io/PExEasy/app/). R and the app run inside
the web page, so models never leave your computer. The first visit
downloads about 65 MB.

**In R:**

``` r
# install.packages("remotes")
remotes::install_github("aaqibsh/PExEasy")
install.packages(c("shiny", "bslib", "jsonlite")) # needed by the app

library(PExEasy)
run_pexeasy(pex_example("hiv"))   # opens a published example in the app
```

The same model in R:

``` r
m <- pex_example("hiv")   # the HIV model of Chancellor et al. (1997)
res <- pex_run(m)
summary(res)              # incremental costs, QALYs and ICERs
psa <- pex_run_psa(m, n_sim = 1000, seed = 1)
pex_plot_ceac(pex_ceac(psa, wtp = seq(0, 20000, 500)))
```

## What it does

- **Models:** health states, strategies, parameters with their
  uncertainty, calculations and lookup tables, and transitions or
  survival curves written as formulas; costs by category, utilities and
  one-off values; time spent in a state; parametric and spline survival
  curves.
- **Checks:** the model is checked as it is built, with plain messages
  that name the section and row, warnings about likely mistakes and a
  checklist of next steps.
- **Analyses:** incremental cost-effectiveness with dominance and the
  efficiency frontier; one-way (tornado), threshold, two-way and
  scenario analyses; probabilistic sensitivity analysis with correlated
  parameters; acceptability and expected loss curves; the value of
  information (EVPI and EVPPI, per person or for a population); results
  by health state and by time horizon; subgroups pooled into a population;
  budget impact.
- **Survival data:** curves fitted to patient data, read from fitted
  flexsurv models, or fitted to patient data rebuilt from published
  Kaplan-Meier curves.
- **Saving and sharing:** model files that keep every number exactly,
  links, R scripts that rebuild the model, results as CSV, a
  self-contained HTML report and the changes between two versions of a
  model.

## Checked against published models and other packages

PEx Easy reproduces the published HIV and total hip replacement models
of Briggs, Claxton and Sculpher (2006) and the Sick-Sicker tutorial, and
agrees with WARDEN, heemod, hesim, flexsurv, dampack, BCEA and mgcv: see
[the validation
article](https://aaqibsh.github.io/PExEasy/articles/pexeasy_validation.html).

## Documentation

- [Guide to PEx
  Easy](https://aaqibsh.github.io/PExEasy/articles/pexeasy.html)
- [Reference](https://aaqibsh.github.io/PExEasy/reference/index.html)
- `DECISIONS.md` in the repository gives the reasons for the main build
  decisions.

## WARDEN

PExEasy includes the code of
[WARDEN](https://CRAN.R-project.org/package=WARDEN) (Workflows for
Health Technology Assessments in R using Discrete EveNts) by Javier
Sanchez Alvarez, with contributions from Gabriel Lemyre and Valerie
Aponte Ribero: a toolkit for discrete event simulation, with or without
resource constraints, for cost-effectiveness analysis. Its functions
(`run_sim()` and the others) and articles work as in WARDEN, except that
each simulated patient draws random numbers from a stream of its own, so
simulations give other numbers than WARDEN's. PEx Easy uses two of its
functions and is checked against its engine. `?PExEasy` and
`inst/COPYRIGHTS` give the details.

## Citation

`citation("PExEasy")` gives the citations of PEx Easy and WARDEN.

## License

GPL (\>= 3), as WARDEN.
