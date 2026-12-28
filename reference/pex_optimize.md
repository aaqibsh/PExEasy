# The best value of a decision variable

Finds the values of one to three parameters that are choices, such as a
screening interval, a dose or a price, that maximize a strategy's net
monetary benefit or QALYs, or minimize its cost, within bounds and,
optionally, a budget (item 139). The model runs on a grid of the values
in one pass of the engine, and the best point of the grid is then
refined (Brent's method for one variable, L-BFGS-B for more), so a best
value between the grid's points is found; a best value on a bound is
kept there. The other parameters stay at their base values.

## Usage

``` r
pex_optimize(
  model,
  parameters,
  lower,
  upper,
  strategy = NULL,
  objective = c("nmb", "qaly", "cost"),
  wtp = NULL,
  max_cost = Inf,
  n_grid = NULL,
  psa = NULL,
  seed = 1L,
  limits = NULL
)

# S3 method for class 'pex_optimum'
plot(x, type = c("objective", "tradeoff"), ...)
```

## Arguments

- model:

  A `pex_model`: a Markov or partitioned survival model or a decision
  tree.

- parameters:

  The names of one to three parameters to choose.

- lower, upper:

  Their bounds, one number per parameter.

- strategy:

  The strategy whose results are the objective; by default the first
  strategy that is not the comparator.

- objective:

  `"nmb"` (the net monetary benefit at `wtp`, the default), `"qaly"`
  (most QALYs) or `"cost"` (least cost).

- wtp:

  The willingness to pay per QALY; by default the model's.

- max_cost:

  The most the strategy may cost (discounted); values that cost more are
  not chosen.

- n_grid:

  Points of the grid per parameter; by default 41, 15 or 7 for one, two
  or three parameters.

- psa:

  For the expected objective over the uncertainty (item 181): a number
  of PSA samples to draw, or a PSA from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  whose samples are used; each value of the decision variables is then
  run with every sample (the decision variables at that value) and the
  objective is the mean over the samples, which differs from the
  objective at the mean when the model is not linear in the uncertain
  parameters. Each value takes as many runs as samples.

- seed:

  The seed of the PSA samples drawn with a number in `psa`.

- limits:

  Limits on the strategy's outputs beside the budget (item 213): a named
  list of `c(lowest, highest)` for `cost`, `qaly` or `ly`, or the
  increments against the comparator, `inc_cost`, `inc_qaly` and
  `inc_nmb` (at `wtp`), such as
  `list(qaly = c(8, Inf), inc_cost = c(-Inf, 10000))`; values that break
  one are not chosen.

- x:

  A result of `pex_optimize()`.

- type:

  For [`plot()`](https://rdrr.io/r/graphics/plot.default.html),
  `"objective"` (the objective over the grid) or `"tradeoff"` (the cost
  against the QALYs, item 181).

- ...:

  Not used.

## Value

An object of class `pex_optimum` (`plot(x, type = "tradeoff")` draws the
cost against the QALYs of every value of the grid with their trade-off
curve): `frontier`, the values of the grid that no other makes cheaper
and more effective at once (item 181); `best` (the values), `value` (the
objective there), `cost` and `qaly` there, `grid` (a data frame of the
grid's values, cost, QALYs, objective and `feasible`), and the settings.
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the
objective over one parameter, or a map over two.

## Examples

``` r
m <- pex_example("hiv")
opt <- pex_optimize(m, "c_lami", lower = 0, upper = 5000, objective = "qaly",
                    max_cost = 52000)
opt
#> The best values for the most QALYs of Combination, costing at most 52,000:
#>   c_lami = 125
#> QALYs: 8.93739; cost 47,039.5, QALYs 8.93739
```
