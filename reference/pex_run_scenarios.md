# Run a scenario analysis

Runs the base case and the scenarios of a model (see the `scenarios`
argument of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)).
Every scenario is checked and run as a model of its own, so its results
are exactly those of
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) on
`pex_apply_scenario(model, scenario)`.

## Usage

``` r
pex_run_scenarios(model, scenarios = NULL)
```

## Arguments

- model:

  A `pex_model` with scenarios.

- scenarios:

  Names of the scenarios to run; all by default.

## Value

An object of class `pex_scenarios`: a list with the `model`, `runs`, a
data frame with `scenario` (the base case is `"Base case"`), `strategy`
and the discounted `cost`, `qaly` and `ly`, `outcomes` (with outcomes
counted in their own units: their totals, a column per outcome and a row
per row of `runs`), and `checks`, the warnings of each scenario that the
base case does not have (with the `scenario`, `section`, `item` and
`message`), and time horizons that were rounded to whole cycles. A
warning the base case has with other numbers counts as the same warning,
and warnings about parameter distributions, DSA ranges and the
calibration are left out: they do not affect these results. Use
[`pex_compare_scenarios()`](https://pexeasy.ipen.page/reference/pex_compare_scenarios.md)
for incremental results. For a cohort model, `costs_by_cycle` holds each
run's undiscounted cost of each cycle, with the half-cycle correction
and one-off costs (the `cost` of
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)'s
`cycles_by_category`): a list with an array cycles x strategies x cost
categories for each run, named as in `runs`, from which
[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
gives the budget impact of each scenario. `costs_at_start` holds, in the
same way, a matrix strategies x cost categories of the costs each run
counts once at the start, which its first cycle includes. Both are
`NULL` for a patient-level simulation.

## See also

[`pex_apply_scenario()`](https://pexeasy.ipen.page/reference/pex_apply_scenario.md),
[`pex_plot_scenarios()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
sc <- pex_run_scenarios(pex_example("hiv"))
sc
#> Scenario analysis: the base case and 3 scenarios
#> Compared with Monotherapy (threshold GBP 20,000 per QALY)
#> 
#> Combination
#>  Scenario               Inc. cost Inc. QALYs ICER  INMB  
#>  Base case              5,938     0.946      6,276 12,985
#>  Time horizon 10 years  4,679     0.648      7,224 8,277 
#>  Lamivudine for 3 years 8,822     1.410      6,257 19,377
#>  Discount rates 3.5%    6,906     0.705      9,791 7,200 
pex_compare_scenarios(sc)
#>                 scenario    strategy  comparator inc_cost  inc_qaly     icer
#> 1              Base case Combination Monotherapy 5938.198 0.9461822 6275.956
#> 2  Time horizon 10 years Combination Monotherapy 4679.482 0.6478003 7223.649
#> 3 Lamivudine for 3 years Combination Monotherapy 8822.425 1.4099640 6257.199
#> 4    Discount rates 3.5% Combination Monotherapy 6905.715 0.7053097 9791.039
#>        inmb inmb_change                    quadrant cost_effective
#> 1 12985.447       0.000 more costly, more effective           TRUE
#> 2  8276.524   -4708.923 more costly, more effective           TRUE
#> 3 19376.856    6391.409 more costly, more effective           TRUE
#> 4  7200.480   -5784.968 more costly, more effective           TRUE
```
