# Residuals of fitted survival curves

The Cox-Snell residual of each person in the data of curves from
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md):
the curve's cumulative hazard at the person's time, -log S(t), from the
curve of the person's group (item 119). If a curve suits the data, the
residuals behave as censored draws of a standard exponential
distribution, so their Nelson-Aalen cumulative hazard follows the line
of equality; `plot(fits, type = "residuals")` draws it.

## Usage

``` r
pex_fit_residuals(fits, distributions = names(fits))
```

## Arguments

- fits:

  Curves from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  fitted to the data alone or by group, without covariates or background
  mortality, so that each person's curve is their group's.

- distributions:

  The curves, by default all of them.

## Value

A data frame with a row per person and curve: `distribution`, `group`
(`NA` without groups), `time`, `event`, `residual`, and, for a fit with
delayed entry, `entry_residual`, the cumulative hazard at the person's
entry, from which they count (item 122).

## See also

[`pex_fit_estimates()`](https://pexeasy.ipen.page/reference/pex_fit_estimates.md)

## Examples

``` r
set.seed(1)
d <- data.frame(years = rweibull(150, 1.5, 4), died = rbinom(150, 1, 0.8))
fits <- pex_fit_survival(d, "years", "died", "os",
                         distributions = c("exponential", "weibull"))
head(pex_fit_residuals(fits))
#>   distribution group      time event  residual
#> 1  exponential  <NA> 4.8281329     1 1.1766039
#> 2  exponential  <NA> 3.9693503     1 0.9673208
#> 3  exponential  <NA> 2.7082912     1 0.6600038
#> 4  exponential  <NA> 0.8402793     1 0.2047740
#> 5  exponential  <NA> 5.4743473     1 1.3340848
#> 6  exponential  <NA> 0.9023848     1 0.2199089
plot(fits, type = "residuals")
```
