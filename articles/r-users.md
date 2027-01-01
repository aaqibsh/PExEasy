# PExEasy for R users

PExEasy is also an R package. The app on the website is the same code,
so a model built in one opens in the other, and every number the app
gives can be rebuilt in R.

## Install

From R-universe, with the packages the app needs from CRAN:

``` r

install.packages(c("PExEasy", "shiny", "bslib", "jsonlite"), repos = c(
  "https://aaqibsh.r-universe.dev", "https://cloud.r-project.org"))
```

This installs a ready-made copy of PExEasy. Where R-universe has none
(an older version of R, or Linux), R builds PExEasy, which needs Rtools
on Windows or the Xcode command line tools on a Mac. PExEasy also
installs from GitHub, always built on your computer:
`remotes::install_github("aaqibsh/PExEasy")`.

## Open the app on your computer

``` r

library(PExEasy)
run_pexeasy()                     # an empty model
run_pexeasy(pex_example("hiv"))   # a published example
```

On your computer, a patient-level simulation’s probabilistic analysis
can use several cores, and long simulations run faster than in the
browser.

## The same model in code

``` r

m <- pex_example("hiv")   # the HIV model of Chancellor et al. (1997)
res <- pex_run(m)
summary(res)              # incremental costs, QALYs and ICERs
psa <- pex_run_psa(m, n_sim = 1000, seed = 1)
pex_plot_ceac(pex_ceac(psa, wtp = seq(0, 20000, 500)))
```

A model is a list of tables that
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) checks
and [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) runs.
[`pex_to_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
and
[`pex_from_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
save and read the app’s model files, and
[`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
writes the R code that rebuilds a model and its analyses. [The
guide](https://pexeasy.ipen.page/articles/pexeasy.html#the-same-model-in-r)
builds models from scratch in R, and [the function
reference](https://pexeasy.ipen.page/reference/index.md) lists every
function by task.

## More

- [Changes in each version](https://pexeasy.ipen.page/news/index.md)
- [How long the examples take to
  run](https://pexeasy.ipen.page/articles/pexeasy_run_times.md)
- [Running PExEasy on a
  server](https://pexeasy.ipen.page/articles/about.html#running-pexeasy-on-a-server)
- [The checks against other R
  packages](https://pexeasy.ipen.page/articles/pexeasy_validation.md)
