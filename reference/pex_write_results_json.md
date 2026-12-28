# Write every table of results to a JSON file

Writes the model's results to one JSON file for dashboards and scripts
in other software (item 235): the tables of
[`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md)'s
workbook (the settings, the inputs, each strategy's results, the
comparisons, the full incremental analysis, the costs by category, the
results by state, the trace and each cycle, a tree's paths or a
simulation's patients, the checks, and the analyses given), each an
array of rows named by its columns, with a description of each table.
Values that JSON has no number for (missing, `Inf`) are `null`;
confidential values are left out, as in the workbook. It needs the
jsonlite package.

## Usage

``` r
pex_write_results_json(
  model,
  file,
  dsa = NULL,
  scenarios = NULL,
  psa = NULL,
  psa_scenarios = NULL,
  psa_subgroups = NULL,
  dcea = NULL,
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

  Path of the file to write, usually ending in `.json`.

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

- price_curve, headroom, implementation:

  Optional results of
  [`pex_price_curve()`](https://pexeasy.ipen.page/reference/pex_price_curve.md),
  [`pex_headroom()`](https://pexeasy.ipen.page/reference/pex_headroom.md)
  and
  [`pex_implementation()`](https://pexeasy.ipen.page/reference/pex_implementation.md)
  for this model, each on a sheet.

## Value

`file`, invisibly.

## See also

[`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md),
[`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
for the model file that PExEasy opens again.

## Examples

``` r
if (requireNamespace("jsonlite", quietly = TRUE)) {
  file <- tempfile(fileext = ".json")
  pex_write_results_json(pex_example("hiv"), file)
  names(jsonlite::fromJSON(file)$tables)
}
#>  [1] "Settings"          "states"            "strategies"       
#>  [4] "cost_categories"   "parameters"        "calculations"     
#>  [7] "transitions"       "state_values"      "scenarios"        
#> [10] "budget"            "Results"           "Compared"         
#> [13] "Incremental"       "Costs by category" "By state"         
#> [16] "Trace"             "Cycles"            "Checks"           
```
