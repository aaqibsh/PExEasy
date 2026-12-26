# Plot survival predicted from a fitted curve

Each profile's predicted survival, hazard or cumulative hazard over
time, with its interval as a band.

## Usage

``` r
pex_plot_survival_predict(predict)
```

## Arguments

- predict:

  A `pex_survival_predict` object from
  [`pex_survival_predict()`](https://pexeasy.ipen.page/reference/pex_survival_predict.md),
  best over a grid of times.

## Value

`predict`, invisibly.

## See also

[`pex_survival_predict()`](https://pexeasy.ipen.page/reference/pex_survival_predict.md)

## Examples

``` r
set.seed(1)
d <- data.frame(years = rexp(120, rep(c(0.3, 0.2), each = 60)),
                died = rbinom(120, 1, 0.8),
                arm = rep(c("Standard", "New"), each = 60))
fits <- pex_fit_survival(d, "years", "died", "os", group = "arm",
                         distributions = "weibull")
pex_plot_survival_predict(pex_survival_predict(fits, seq(0, 10, 0.25),
                                               n_sim = 500))
```
