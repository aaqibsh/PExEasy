# Results tables laid out for a submission to NICE

Lays the model's results out as the tables of NICE's template for
company submissions (D321): the base-case results, each strategy against
the next on the efficiency frontier (strategies dominated or extendedly
dominated marked); the pairwise results against the comparator; the net
health benefit at two thresholds; with a PSA, the probabilistic results
and the chance that each strategy is cost-effective; with a one-way
analysis, its ten largest effects on the ICER; with scenarios, their
ICERs; and the summary of the variables in the model, their
distributions and sources. Costs, QALYs and life years are discounted.
Check each table against the template's current version before
submitting.

## Usage

``` r
pex_submission_tables(
  model,
  results = NULL,
  psa = NULL,
  dsa = NULL,
  scenarios = NULL,
  intervention = NULL,
  thresholds = c(20000, 30000),
  file = NULL,
  format = NULL
)
```

## Arguments

- model:

  A `pex_model`.

- results:

  Its results from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md); run
  when `NULL`.

- psa, dsa, scenarios:

  Results of
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)
  and
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md),
  or `NULL`.

- intervention:

  The strategy of the one-way and scenario tables; the first strategy
  that is not the comparator by default.

- thresholds:

  The two willingness-to-pay thresholds of the net health benefit and
  the probabilistic results.

- file:

  A file to write: `.md`, `.html` or `.docx`.

- format:

  `"markdown"`, `"html"` or `"docx"`.

## Value

A list of data frames, each with the attribute `caption`, of class
`pex_submission`; or, with `file`, the text or the Word file's bytes,
invisibly.

## See also

[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
[`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md)

## Examples

``` r
tabs <- pex_submission_tables(pex_example("thr"))
tabs$base
#>   Technologies Total costs (GBP) Total LYG Total QALYs Incremental costs (GBP)
#> 1     Standard               512    18.302      14.653                        
#> 2          NP1               610    18.308      14.697                      98
#>   Incremental LYG Incremental QALYs ICER incremental (GBP/QALY)
#> 1                                                              
#> 2           0.006             0.045                       2,199
```
