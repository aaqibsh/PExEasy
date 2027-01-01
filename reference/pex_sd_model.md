# System dynamics models

Builds a stock-and-flow model: stocks (such as people on a waiting list
or living with a disease) that flows fill and empty at rates per year,
with the variables between them, solved by
[`pex_sd_run()`](https://pexeasy.ipen.page/reference/pex_sd_run.md) in
continuous time. Feedback loops pass through stocks. Each table is a
data frame (or a list of columns):

## Usage

``` r
pex_sd_model(
  stocks,
  flows = NULL,
  variables = NULL,
  parameters = NULL,
  tables = NULL,
  dimensions = NULL,
  outcomes = NULL,
  strategies = NULL,
  horizon = 10,
  dt = 0.125,
  method = c("rk4", "euler"),
  discount = 0.035,
  name = "System dynamics model"
)
```

## Arguments

- stocks, flows, variables, parameters, tables, dimensions, outcomes,
  strategies:

  Tables: see Details.

- horizon:

  The years to simulate.

- dt:

  The time step in years.

- method:

  `"rk4"` (Runge-Kutta of order 4, the default) or `"euler"`.

- discount:

  The yearly discount rate of the outcomes.

- name:

  The model's name.

## Value

An object of class `pex_sd_model`.

## Details

- `stocks`: `name`, `initial` (a formula of the value at time 0) and
  optionally `dims` (dimensions, separated by commas) and `description`.

- `flows`: `name`, `from` and `to` (stocks; blank for outside the
  model), `rate` (a formula of the amount per year) and optionally
  `dims`.

- `variables`: `name`, `formula` and optionally `dims`: values computed
  from the others at each time.

- `parameters`: `name`, `value` and optionally `at` (the dimension
  levels it holds for, as `"sex = female, age = old"`; blank or `*` for
  all), `dist` (`"normal"`, `"gamma"`, `"beta"` or `"lognormal"`) and
  `se` for the PSA, and `description`. A parameter with rows for
  different levels has the dimensions those rows name.

- `tables`: lookups, as PExEasy's tables: `name`, `x`, `y`, read by
  `lookup(name, x)` (steps) or `lookup_linear(name, x)` (straight
  lines).

- `dimensions`: `name` and `levels` (separated by commas), such as sex
  or age group; a stock, flow or variable with dimensions is a value for
  each combination of their levels, and a formula reads a value of fewer
  dimensions as the same for each of the others.

- `outcomes`: `name`, `kind` (`"cost"` or `"effect"`) and `rate` (a
  formula per year, such as a cost per person times a stock), integrated
  over the horizon and discounted continuously; a rate that reads
  stratified values is summed over their dimensions. An outcome named
  `cost` or `effect` must be the only one of its kind, as
  [`pex_sd_run()`](https://pexeasy.ipen.page/reference/pex_sd_run.md)'s
  summary gives each kind's total under those names, and the names of
  the summary's other columns (`strategy`, `nmb`, the comparison's, and
  names ending in `_undisc`) are refused.

- `strategies`: `strategy`, `parameter`, `value`: each strategy's values
  of some parameters, the others at their base values.

Formulas use the formula functions of other PExEasy models, `time`
(years since the start), `total(x)` (the sum of a stratified value) and
the system dynamics functions `step(height, start)`,
`ramp(slope, start, end)`, `pulse(amount, start, width)` (the amount
spread over the width), `delay1(input, time)` and `delay3(input, time)`
(first- and third-order exponential delays of a flow), and
`smooth(input, time)` and `smooth3(input, time)` (first- and third-order
exponential smoothing). A delay or smooth is a stock of its own, which
starts at its input's first value.

## See also

[`pex_sd_run()`](https://pexeasy.ipen.page/reference/pex_sd_run.md),
[`pex_sd_psa()`](https://pexeasy.ipen.page/reference/pex_sd_psa.md),
[`pex_sd_example()`](https://pexeasy.ipen.page/reference/pex_sd_example.md)

## Examples

``` r
m <- pex_sd_example("waiting_list")
r <- pex_sd_run(m)
r$summary
#>           strategy      cost cost_undisc    qalys qalys_undisc   effect
#> 1 Current capacity 242999515    2.88e+08 189203.7     236865.3 189203.7
#> 2    More theatres 283499434    3.36e+08 199889.7     250411.4 199889.7
#>      status      compared_to inc_cost inc_effect     icer
#> 1 reference             <NA>       NA         NA       NA
#> 2  frontier Current capacity 40499919   10686.01 3789.995
#>                                                          note        nmb
#> 1            Lowest-cost strategy on the efficiency frontier. 3541074982
#> 2 On the efficiency frontier, compared with Current capacity. 3714295226
```
