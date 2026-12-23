# Budget impact analysis

Gives what adopting a new technology would cost a health care budget in
each year: the costs of the people who start each strategy in each year,
with the current mix of treatments (without the new technology) and with
the new mix, and the difference between the two. From a probabilistic
sensitivity analysis, it gives the budget impact of each sample, with
its mean and 95% interval; from a scenario analysis, the budget impact
of the base case and of each scenario.

## Usage

``` r
pex_budget_impact(results, budget = NULL, categories = NULL)
```

## Arguments

- results:

  A `pex_results` object from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md), a
  `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  for the budget impact of each of its samples, or a `pex_scenarios`
  object from
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  for the budget impact of the base case and of each scenario.

- budget:

  A data frame with `year`, `strategy`, `current` and `new`: the people
  who start each strategy in each year without and with the new
  technology, as the `budget` argument of
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md).
  Defaults to the model's budget table. A strategy without a row for a
  year has no one starting it that year.

- categories:

  The cost categories to include; defaults to all.

## Value

An object of class `pex_budget_impact`, a list of data frames:

- `years`: for each year, `cost_current` and `cost_new` (the costs with
  each mix), `impact` (new minus current) and `cumulative_impact`;

- `by_strategy`: the same by year and strategy, with the people who
  start it that year (`people_current`, `people_new`);

- `by_category`: the costs by year and cost category;

- `per_person`: the cost per person of each strategy in each year after
  starting it (year 1 is the first).

Attributes `categories` (those included), `currency` and `strategies`.

For a PSA, the costs, the budget impact and the costs per person are
means over the samples; `years` adds `impact_lower` and `impact_upper`
(the 2.5th and 97.5th percentiles of the year's budget impact over the
samples), `cumulative_lower` and `cumulative_upper` (those of the
cumulative impact) and `prob_increase` (the share of samples in which
the year's budget impact is above 0: the new mix costs more); `samples`
gives each sample's `cost_current`, `cost_new`, `impact` and
`cumulative_impact` by `sample` and `year`; and attributes `n_sim` and
`scenario` (that of the PSA, or `NULL`) are added.

For a scenario analysis, an object of class `pex_budget_scenarios`, a
list of two data frames: `years`, with the `scenario` (the base case is
`"Base case"`), `year`, `cost_current`, `cost_new`, `impact` and
`cumulative_impact`; and `totals`, with each run's `total_impact` over
the years of the budget (its cumulative impact in the last year), its
`change` from the base case and a `note` saying why a scenario has no
budget impact (`NA` when it has one, and `NA` values in its rows). Its
attributes are `categories`, `currency` and `strategies`.

## Details

The people who start in a year follow the model from its start, so their
cost in each later year is the model's cost per person in that year
after starting: the sum of its undiscounted costs per cycle in that
year, with the model's half-cycle correction and one-off costs. A cycle
that spans the end of a year is shared between the two years in
proportion to its time in each, which is exact when the cycles divide a
year. The costs counted at the start (see
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)) are
in the first year, whatever the cycle length. The cost of a budget year
is the sum, over strategies and over the years up to it, of the people
who started in each year times their cost per person in that year. Costs
are not discounted, as a budget is the money spent in each year.

The PSA of a model with a budget table
([`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md))
keeps each sample's costs per person in the years of the table, so that
the budget impact of a PSA is that of each sample, with the people of
the budget table. The table changes no result, so it may change after
the PSA; a table with more years than the PSA kept needs the PSA to be
run again.

The budget impact of a scenario is that of the scenario's model:
`pex_budget_impact(pex_run(pex_apply_scenario(model, scenario)))`, and
the PSA of a scenario gives the budget impact of its samples. A scenario
analysis
([`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md))
keeps each run's costs per cycle, so that its budget impact gives each
run's, with the same people starting each strategy and the costs of each
scenario's own model, as ISPOR recommends for the sensitivity analysis
of a budget impact. A scenario whose time horizon is shorter than the
budget is not computed.

## References

Sullivan SD, Mauskopf JA, Augustovski F, et al. Budget impact analysis -
principles of good practice: report of the ISPOR 2012 Budget Impact
Analysis Good Practice II Task Force. Value Health. 2014;17(1):5-14.
[doi:10.1016/j.jval.2013.08.2291](https://doi.org/10.1016/j.jval.2013.08.2291)

## See also

[`pex_plot_budget_impact()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
bia <- pex_budget_impact(pex_run(pex_example("hiv")))
bia
#> Budget impact, undiscounted (GBP)
#>  Year Current mix    New mix Budget impact Cumulative impact
#>     1   5,462,569  5,928,984       466,415           466,415
#>     2   7,425,153  8,036,163       611,010         1,077,425
#>     3   9,274,379  9,691,862       417,483         1,494,908
#>     4  10,860,413 11,431,204       570,791         2,065,699
#>     5  12,151,124 12,806,216       655,092         2,720,791
#> Cost categories: medical, drug
pex_plot_budget_impact(bia)

# The budget impact of each PSA sample
psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
psa_bia <- pex_budget_impact(psa)
psa_bia
#> Budget impact, undiscounted (GBP): means over 200 PSA samples, with 95% intervals
#>  Year Current mix    New mix Budget impact, mean (95% interval)
#>     1   5,424,009  5,880,903       456,894 (141,459 to 769,747)
#>     2   7,554,037  8,129,015    574,979 (-320,510 to 1,163,117)
#>     3   9,595,849  9,958,088    362,238 (-929,927 to 1,241,698)
#>     4  11,364,599 11,864,300  499,702 (-1,108,697 to 1,653,255)
#>     5  12,814,387 13,385,956  571,569 (-1,259,347 to 1,917,489)
#>  Cumulative impact, mean (95% interval) Probability the new mix costs more
#>            456,894 (141,459 to 769,747)                              0.990
#>       1,031,873 (-153,944 to 1,852,258)                              0.935
#>     1,394,111 (-1,057,304 to 3,027,945)                              0.825
#>     1,893,813 (-2,166,000 to 4,681,200)                              0.835
#>     2,465,382 (-3,425,347 to 6,642,068)                              0.850
#> Cost categories: medical, drug
pex_plot_budget_impact(psa_bia)

# The budget impact of each scenario
scenarios_bia <- pex_budget_impact(pex_run_scenarios(pex_example("hiv")))
scenarios_bia
#> Budget impact of each scenario, undiscounted (GBP)
#>  Scenario                Year 1  Year 2  Year 3  Year 4  Year 5     Total
#>  Base case              466,415 611,010 417,483 570,791 655,092 2,720,791
#>  Time horizon 10 years  466,415 611,010 417,483 570,791 655,092 2,720,791
#>  Lamivudine for 3 years 466,415 611,010 863,971 756,251 949,299 3,646,947
#>  Discount rates 3.5%    466,415 611,010 417,483 570,791 655,092 2,720,791
#>  Change from the base case
#>                          0
#>                          0
#>                    926,156
#>                          0
#> Cost categories: medical, drug
pex_plot_budget_impact(scenarios_bia)
```
