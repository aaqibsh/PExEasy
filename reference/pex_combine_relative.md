# Combine a relative survival curve with the population's survival

Turns a relative survival curve, which models the excess hazard of death
on top of the general population's (from
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
with `background`, or a flexsurv fit with `bhazard` read by
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)),
into a curve of all deaths (L43): its survival formulas are multiplied
by the population's survival from the model's start, and its
probabilities are combined with the population's probability of death in
each cycle, \\1 - (1 - p)(1 - g)\\. The population's yearly probability
of death at each age comes from a lookup table of the model, such as
[`pex_add_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)'s,
at the age at the start plus the time since the start, and is made a
cycle's with
[`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md).
Use it for curves of death from any cause (overall survival).

## Usage

``` r
pex_combine_relative(x, table = "life_table", age)
```

## Arguments

- x:

  A relative survival curve from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  (one of its curves) or
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md).

- table:

  The name of the model's lookup table of yearly probabilities of death
  by age.

- age:

  The age at the start: a number, or the name of a parameter or
  calculation of the model.

## Value

`x` with formulas of all deaths, no longer marked as relative.

## See also

[`pex_add_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md),
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)

## Examples

``` r
set.seed(1)
d <- data.frame(years = rweibull(300, 1.3, 6), age = rnorm(300, 60, 5))
d$event <- d$years < 5
d$years <- pmin(d$years, 5)
# Each person's background hazard of death at the end of follow-up
d$hazard <- 0.01 * exp(0.08 * (d$age + d$years - 60))
fits <- pex_fit_survival(d, "years", "event", distributions = "weibull",
                         background = "hazard", name = "os")
x <- pex_combine_relative(fits[["weibull"]], "life_table", 60)
x$formulas$survival
#> [1] "(surv_weibull(time, os_shape, os_scale)) * surv_from_tp(rescale_prob(lookup(life_table, 60 + time), 1, cycle_length))"
```
