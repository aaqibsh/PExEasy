# Run the base case of a PEx Easy model

Validates the model with
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
(stopping if there are errors) and runs the deterministic base case.

## Usage

``` r
# S3 method for class 'pex_results'
summary(object, comparator = NULL, wtp = NULL, ...)

pex_run(model)
```

## Arguments

- object:

  A `pex_results` object.

- comparator:

  Comparator strategy; defaults to the model setting (or the first
  strategy).

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- ...:

  Not used.

- model:

  A `pex_model` from
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md).

## Value

An object of class `pex_results`, a list with:

- `model`: the model.

- `summary`: one row per strategy with discounted `cost`, `qaly` and
  `ly` and their undiscounted versions.

- `costs_by_category`: discounted and undiscounted costs by strategy and
  cost category.

- `by_state`: discounted and undiscounted life years, QALYs and costs by
  strategy and state (see
  [`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md)).

- `trace`: per strategy, a matrix with the proportion of the cohort in
  each state at the start (row 1) and at the end of each cycle (row
  `t + 1` for cycle `t`).

- `cycles`: per strategy, the undiscounted and discounted cost, QALYs
  and life years of each cycle, with the discount factors. Cycle 1 also
  holds the values counted at the start (`start_values`), undiscounted
  in both, so that the cycles add up to `summary`.

- `cycles_by_category`: the undiscounted (`cost`) and discounted
  (`cost_disc`) cost of each strategy, cost category and cycle, with the
  cycle's start `time` in years. Cycle 1 also holds the costs counted at
  the start, undiscounted in both.

- `start_values`: the costs (by category) and QALYs of each strategy
  counted once at the start (see the `start_values` argument of
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)),
  with `strategy`, `value` (a cost category or `"qaly"`) and `amount`; 0
  when the model has none. Included in the other results.

- `checks`: warnings from
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md).

For a patient-level simulation (`type = "des"`), `by_state` and `trace`
are `NULL`, and the list also holds `outcomes` (the total of each
outcome), `mc_se` (Monte Carlo standard errors), `events` (how often
each event happens), `patients` (the results of each patient) and
`survival` (the share of patients whose simulation has not ended, at
time 0 and at each time a simulation ends). Its `cycles` and
`cycles_by_category` hold the mean results of each year, without the
discount factors: year `k` runs from time `k - 1` up to `k`, so a value
counted at an event at exactly time `k` falls in year `k + 1`. The years
add up to `summary`.

For a decision tree (`type = "decision_tree"`), whose values are not
discounted (the undiscounted results are the same), `by_state`, `trace`,
`cycles`, `cycles_by_category` and `start_values` are `NULL`, and the
list also holds `paths`: a row for each strategy and end node, in the
order of a walk of the tree that takes each node's children in the order
of `nodes`, with `strategy`, `node` (the end node), `path` (the nodes
after the first one, joined by `" > "`; the first node's name in a tree
of one node), `probability` (of taking the path) and the `cost`, `qaly`
and `ly` of a person who takes it (the sums of the values of the nodes
on it, the first node's included). A strategy's probabilities add up to
1, and the sums of probability times value are its results.

Use [`summary()`](https://rdrr.io/r/base/summary.html) for incremental
results.

## See also

[`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md),
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
[`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md)

## Examples

``` r
res <- pex_run(pex_example("hiv"))
res$summary
#>      strategy     cost     qaly       ly cost_undisc qaly_undisc ly_undisc
#> 1 Monotherapy 44663.45 7.991207 7.991207    63745.21    7.991207  7.991207
#> 2 Combination 50601.65 8.937389 8.937389    72575.11    8.937389  8.937389
summary(res)
#> Results (discounted)
#>  Strategy    Cost   QALYs Life years
#>  Monotherapy 44,663 7.991 7.991     
#>  Combination 50,602 8.937 8.937     
#> 
#> Compared with Monotherapy (threshold GBP 20,000 per QALY)
#>  Strategy    Inc. cost Inc. QALYs ICER  INMB   Quadrant                   
#>  Combination 5,938     0.946      6,276 12,985 more costly, more effective
#> 
#> Full incremental analysis
#>  Strategy    Status    Compared with ICER 
#>  Monotherapy reference -             -    
#>  Combination frontier  Monotherapy   6,276
#> 
#> Combination compared with Monotherapy: costs GBP 5,938 more and gives 0.946
#> more QALYs: an ICER of GBP 6,276 per QALY gained. At GBP 20,000 per QALY it
#> is cost-effective (incremental net monetary benefit GBP 12,985).
#> Efficiency frontier: Monotherapy -> Combination.
```
