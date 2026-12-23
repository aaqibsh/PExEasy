# Open the PEx Easy app

PEx Easy is a point-and-click builder for cost-effectiveness models:
Markov cohort models, partitioned survival models, decision trees and
patient-level simulations (the web version builds simulations, which
then run in R). It runs in the browser: build the model step by step,
see the results update as you edit, run deterministic and probabilistic
sensitivity analyses, and save the model with its analysis settings as a
JSON file to open again later, or export it as an R script. The page of
the probabilistic sensitivity analysis (PSA) can also show a PSA made
elsewhere, in a spreadsheet, in TreeAge or with another R package, read
from files of its samples (see
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md)).

## Usage

``` r
run_pexeasy(model = NULL, ...)

pexeasy_app(model = NULL)
```

## Arguments

- model:

  A `pex_model` to open; by default a simple starter model.

- ...:

  Passed to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html), e.g.
  `port` or `launch.browser`.

## Value

`pexeasy_app()` returns a shiny app object; `run_pexeasy()` runs the app
until it is closed.

## Details

`run_pexeasy()` starts the app locally. `pexeasy_app()` returns the app
object, for example to deploy it with `inst/pexeasy/app.R`.

The app has two views of the same pages, chosen on the first visit and
switched at the top of the page. The expert view shows every option. The
guided view adds notes on what to do at each step and how to read the
results, and hides a few advanced options: correlations between
parameters, the expected loss and value of information analyses, the R
script and, in patient-level simulations, values that accrue over time
counted backward. Both views build the same models and give the same
results: a model that uses a hidden option keeps it, and the Status
panel says so.

## Examples

``` r
if (interactive()) {
  run_pexeasy(pex_example("hiv"))
}
```
