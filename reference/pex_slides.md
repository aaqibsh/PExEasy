# PowerPoint slides of a model's key results

Writes a PowerPoint file (.pptx) with a model's key results, for a
meeting or as the first draft of a presentation: a title slide; the
model in brief (its type, the strategies and the comparator, the time
horizon and the discount rates, the perspective and the threshold); the
base-case results as
[`pex_submission_tables()`](https://pexeasy.ipen.page/reference/pex_submission_tables.md)
lays them out; what they mean, in the words of the results' summary; the
efficiency frontier; with a PSA, the cost-effectiveness plane and the
acceptability curve; with a one-way analysis, its tornado diagram; and
with scenarios, their ICERs. Plots are images, tables are PowerPoint
tables. The file is written in base R.

## Usage

``` r
pex_slides(
  model,
  file,
  results = NULL,
  psa = NULL,
  dsa = NULL,
  scenarios = NULL,
  intervention = NULL
)
```

## Arguments

- model:

  A `pex_model`.

- file:

  Path of the `.pptx` file to write.

- results:

  The model's results from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md); run
  when `NULL`.

- psa, dsa, scenarios:

  Results of
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)
  and
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  on this model, or `NULL`.

- intervention:

  The strategy of the plane, the tornado diagram and the scenarios; the
  first strategy that is not the comparator by default.

## Value

`file`, invisibly.

## See also

[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
[`pex_submission_tables()`](https://pexeasy.ipen.page/reference/pex_submission_tables.md),
[`pex_lay_summary()`](https://pexeasy.ipen.page/reference/pex_lay_summary.md)

## Examples

``` r
file <- tempfile(fileext = ".pptx")
pex_slides(pex_example("hiv"), file)
```
