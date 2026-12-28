# The data's state occupancy, and checks of a multi-state model against it

`pex_aalen_johansen()` gives the Aalen-Johansen estimate of the share of
people in each state over time from multi-state data in the long form
(item 169), the nonparametric curve that a fitted multi-state model's
occupancy should follow, one per group with `group`.
`pex_check_multistate()` sets the occupancy of a model from
[`pex_multistate_model()`](https://pexeasy.ipen.page/reference/pex_multistate_model.md)
beside it, state by state, and
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws both.
`pex_cumulative_incidence()` gives, from the fitted moves out of a
state, the chance of having left it by each way by each time since
entering it (the cumulative incidence of competing risks), with the
chance of still being in it.

## Usage

``` r
pex_aalen_johansen(data, from, to, start, stop, status, group = NULL)

pex_check_multistate(model, aj, unit = "years")

# S3 method for class 'pex_multistate_check'
plot(x, ...)

pex_cumulative_incidence(fits, state, times, row = 1L)
```

## Arguments

- data, from, to, start, stop, status:

  Multi-state data in the long form, as in
  [`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md).

- group:

  Optional name of a column of groups.

- model:

  A model from
  [`pex_multistate_model()`](https://pexeasy.ipen.page/reference/pex_multistate_model.md)
  of the same states.

- aj:

  The result of `pex_aalen_johansen()`.

- unit:

  The unit of the data's times, as in
  [`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md).

- x:

  A result of `pex_check_multistate()`.

- ...:

  Not used.

- fits:

  Fits from
  [`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md).

- state:

  The state left, one of the fits' states.

- times:

  Times since entering the state, in the unit of the data.

- row:

  The row of each curve's formulas to use, such as the group.

## Value

`pex_aalen_johansen()`: a data frame of class `pex_aalen_johansen` with
the group (if any), `time` and a column per state.
`pex_check_multistate()`: a data frame of class `pex_multistate_check`
with `group`, `state`, `time` (years), `observed`, `model` and
`difference`. `pex_cumulative_incidence()`: a data frame with `time`,
`to` (each way out, and the state itself for staying) and `probability`.

## Details

The Aalen-Johansen estimate starts from the shares of people entering
each state at time 0; at each time u at which moves happen, each move's
share is the number of people making it at u over the number in its
state just before u (entered before u and not left before), and the
shares in the states are multiplied by the identity plus the matrix of
those shares. The times are those of the data, since the start: it suits
clock-forward fits, and checks clock-reset ones roughly. Each person in
a state is counted once, from the rows of one of the moves out of it.

The cumulative incidence of a way out k is the integral of S(u) dH_k(u),
with S the chance of having left by no way (the product of the fitted
survival of every way out, cause-specific hazards) and H_k = -log S_k
the way's cumulative hazard, on a grid of 2,000 steps (the midpoint
rule).

## See also

[`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md),
[`pex_multistate_model()`](https://pexeasy.ipen.page/reference/pex_multistate_model.md)

## Examples

``` r
set.seed(1)
n <- 300
ill <- rexp(n, 0.3)
die <- rexp(n, 0.1)
cens <- runif(n, 2, 8)
first <- pmin(ill, die, cens)
after <- first + rexp(n, 0.4)
ms <- rbind(
  data.frame(from = "Well", to = "Ill", start = 0, stop = first,
             status = as.numeric(first == ill)),
  data.frame(from = "Well", to = "Dead", start = 0, stop = first,
             status = as.numeric(first == die)),
  data.frame(from = "Ill", to = "Dead", start = first,
             stop = pmin(after, cens), status = as.numeric(after <= cens))[
               first == ill, ])
aj <- pex_aalen_johansen(ms, "from", "to", "start", "stop", "status")
tail(aj, 3)
#>         time       Well       Ill      Dead
#> 365 7.048012 0.03744951 0.1768317 0.7857188
#> 366 7.503842 0.00000000 0.2142812 0.7857188
#> 367 7.576935 0.00000000 0.1836696 0.8163304
fits <- pex_fit_multistate(ms, "from", "to", "start", "stop", "status",
                           distributions = "exponential", clock = "forward")
check <- pex_check_multistate(pex_multistate_model(fits), aj)
plot(check)

pex_cumulative_incidence(fits, "Well", times = c(1, 5))
#>   time   to probability
#> 1    1  Ill  0.24961183
#> 2    5  Ill  0.64335221
#> 3    1 Dead  0.08943312
#> 4    5 Dead  0.23050587
#> 5    1 Well  0.66095508
#> 6    5 Well  0.12614200
```
