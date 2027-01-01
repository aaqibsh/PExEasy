# A guide for developers

This guide is for people who read, check or extend PExEasy’s code: how
it is laid out, how it is built, tested and published, and how to add
the most common kinds of things. Everything runs from the source in the
package’s repository; nothing below needs a program beyond R, and Node
with Playwright for the checks of the web version.

## How the code is laid out

PExEasy is an R package. Its code is in `R/`, in files named for what
they hold and ending in `_f.R`:

- `R/pex_*.R` is PExEasy’s own code. The model and its checks are in
  `pex_model_f.R`; formulas, their sandbox and the conversion helpers in
  `pex_expr_f.R`; the cohort engine in `pex_engine_f.R`; incremental
  analysis, the PSA and the other analyses in `pex_analysis_f.R` and
  files of their own (`pex_voi_f.R` for the value of information,
  `pex_multiway_f.R`, `pex_stress_f.R` and so on); decision trees in
  `pex_tree_f.R`; simulations in `pex_des_f.R`, which translates a model
  for the simulation engine; survival curves in `pex_fit_survival_f.R`,
  `pex_survival_fit_f.R` and `pex_survival_tools_f.R`; plots and
  diagrams in `pex_plot_f.R`; files, links and examples in `pex_io_f.R`;
  the report and the methods in `pex_report_f.R` and `pex_methods_f.R`.
- `R/pex_app_*.R` is the browser app (Shiny and bslib): `pex_app_f.R`
  holds the pages and the server, `pex_app_grid_f.R` the editable
  tables, and the other `pex_app_*` files a page or a panel each. The
  app’s own JavaScript and styles are in `inst/pexeasy/www/`
  (`pex-grid.js` for the tables, `pex-app.js`, `pex.css`).
- The other files of `R/` and the C++ code in `src/` are the simulation
  engine, adapted from the WARDEN package (see `inst/COPYRIGHTS`): its
  discrete event engine, its engine for resources the patients share,
  its sensitivity analyses and its compiled helpers. After a change to
  the C++ code, run
  [`Rcpp::compileAttributes()`](https://rdrr.io/pkg/Rcpp/man/compileAttributes.html).

Exported functions start with `pex_`, except
[`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)
and the conversion helpers such as
[`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md);
internal functions start with `.pex_`. An exported function that takes a
model starts with `model <- .pex_read_model(model, "pex_function")`,
which accepts a model, a saved file or a link. Messages name the section
and the row in plain words.

## A model

A model is a list of tables (data frames) and settings, of class
`pex_model`: the sections and the columns of each, with their defaults,
are in `.pex_cols` (`pex_model_f.R`).
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) builds
one and normalises every table to those columns, so a column added to a
section in `.pex_cols` reaches every model, file and link at once.
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
runs the checks of the model’s type and returns a table of errors and
warnings; [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)
checks, prepares (`.pex_prepare()`) and runs the engine of the model’s
type.

## Formulas

Formulas are parsed and checked against a list of allowed names and
functions before they run, in an environment with nothing else in it
(`.pex_sandbox()`): no file, network or system call can be written in a
formula. To add a function that formulas can call:

1.  write the function (exported if people can also call it from R), in
    `pex_expr_f.R` or the file of its subject;
2.  add its name to the lists of allowed functions (`.pex_he_funs` or
    the lists it is made of);
3.  assign it in `.pex_sandbox()`;
4.  if an argument must be a number of one sign, list it in
    `.pex_signed_args`.

Simulations’ formulas are checked by `.pex_check_des_ast()` and
translated for the engine by `.pex_des_rename()`.

## Building

``` r

devtools::document()         # the help pages and NAMESPACE, from roxygen2
devtools::load_all()         # the package in this session
pkgdown::check_pkgdown()     # every help page in the reference index
```

The web version is built from the same source by
`tools/build_pexeasy_web.R`, which bundles `R/pex_*.R` (not the package)
into a Shinylive app that runs in the browser with webR; the simulation
engine is built for webR by `tools/build_pexeasy_engine.R` and installed
in the browser at the first simulation. The sources of the app name only
shiny, bslib, jsonlite and base R, so that the web version needs nothing
else. The site is built by pkgdown and published with the app in
`docs/app`.

## Testing

Tests are in `tests/testthat/`, a file `test-<name>.R` for each
`R/<name>.R`:

``` r

devtools::test()                       # all the tests
devtools::test(filter = "pex_tree_f")  # the tests of one file
devtools::check()                      # R CMD check
```

`tools/pex_crossvalidate.R` checks PExEasy’s numbers against other
packages (heemod, hesim, dampack, flexsurv, BCEA, voi, rdecision and the
simulation engine’s own articles), and the validation article reads its
results. `tools/check_pexeasy_web.R` runs the web version in browsers
with Playwright and compares it with R.

## Adding things

- **A column of a section**: add it with its default to `.pex_cols`, to
  the app’s grid in `.pex_grid_columns()` (`pex_app_grid_f.R`), to the
  checks if it has rules, and to the engine or translation that uses it.
- **An analysis**: write `pex_<analysis>()` returning a classed list, a
  plot function drawn with `.pex_frame()` (so that the app’s plots can
  be zoomed and their titles and ranges set), a card in the app that
  calls it through `.pex_readout_plot()`, and sections in the report and
  the methods if it belongs there.
- **An example**: write `.pex_example_<name>()` building the model with
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md), add
  its name to
  [`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md),
  its description to the help of
  [`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md)
  and its source to `.pex_example_sources`, and add it to the app’s list
  of examples.

## Conventions

Code uses the base pipe `|>`, `\(x)` for short anonymous functions, and
base R where it can: a new package is added only when nothing in base R
does the job. Every change a user can see has a line in `NEWS.md`;
decisions are recorded one per file in `dev/decisions/`;
`dev/function-index.md` lists every function of `R/` with its lines.
`AGENTS.md` gives the rules and the commands, and
`.github/CONTRIBUTING.md` the steps of a pull request.
