# Write a PExEasy model and its results to an Excel workbook

Writes the model's inputs and results to an Excel workbook (.xlsx), for
review, for the tables of a dossier or for further work in a
spreadsheet. The first sheet, About, lists the others: the settings; one
sheet for each part of the inputs that has rows, named as the model's
sections (`states`, `parameters`, ...); the base case (each strategy's
results, the comparison with the comparator, the full incremental
analysis, the costs by category, the results by state, the cohort trace
and each cycle's results, or a decision tree's paths, or a simulation's
patients); its checks; and the DSA, the scenarios, the PSA samples, the
PSA of every scenario or subgroup and the distributional analysis when
they are given.

## Usage

``` r
pex_write_xlsx(
  model,
  file,
  dsa = NULL,
  scenarios = NULL,
  psa = NULL,
  psa_scenarios = NULL,
  psa_subgroups = NULL,
  dcea = NULL,
  template = FALSE,
  price_curve = NULL,
  headroom = NULL,
  implementation = NULL
)
```

## Arguments

- model:

  A PExEasy model (see
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)).

- file:

  Path of the workbook to write, usually ending in `.xlsx`.

- dsa, scenarios, psa:

  Optional results of
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md),
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  and
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  on this version of the model.

- psa_scenarios, psa_subgroups:

  Optional results of
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
  and
  [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)
  on this version of the model: each run's means, net benefits and
  probabilities of being the most cost-effective at the threshold.

- dcea:

  Optional result of
  [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md) for
  this model: its summary and its groups.

- template:

  `TRUE` for a template of the model's inputs (see Details).

- price_curve, headroom, implementation:

  Optional results of
  [`pex_price_curve()`](https://pexeasy.ipen.page/reference/pex_price_curve.md),
  [`pex_headroom()`](https://pexeasy.ipen.page/reference/pex_headroom.md)
  and
  [`pex_implementation()`](https://pexeasy.ipen.page/reference/pex_implementation.md)
  for this model, each on a sheet.

## Value

`file`, invisibly.

## Details

With `template = TRUE`, the workbook is a template to fill in and read
back with
[`pex_read_xlsx()`](https://pexeasy.ipen.page/reference/pex_read_xlsx.md):
the About and Settings sheets and one sheet for every part of the inputs
that this type of model uses, empty ones with their column names, and no
results.

Numbers are written in full; missing values are left blank, and values
that a spreadsheet has no number for (`Inf`, `NaN`) are written as text.
The file is written in base R. A table with more rows or columns than a
sheet holds (1,048,575 rows below its header, 16,384 columns) is left
out, with a warning and a note on the About sheet, and text longer than
a cell holds (32,767 characters) is cut, with a warning.

## See also

[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) for
a report of the model and its analyses,
[`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
for the model file that PExEasy opens again,
[`pex_read_xlsx()`](https://pexeasy.ipen.page/reference/pex_read_xlsx.md)
to read a workbook's inputs back.

## Examples

``` r
file <- tempfile(fileext = ".xlsx")
pex_write_xlsx(pex_example("hiv"), file)
```
