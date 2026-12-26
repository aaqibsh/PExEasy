# Parameter estimates of fitted survival curves

The parameters of curves from
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
or of one curve, each with its estimate, standard error and confidence
interval from the fit's covariance (item 119). A parameter that must be
positive, such as a shape or a scale, is estimated on the log scale: its
interval is found there and shown back on its own scale, so it is not
symmetric around the estimate.

## Usage

``` r
pex_fit_estimates(fits, level = 0.95)
```

## Arguments

- fits:

  Curves from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  or one curve (a `pex_survival_fit`, such as one from
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)).

- level:

  The confidence level of the intervals.

## Value

A data frame with a row per parameter of each curve: `distribution` (the
curve's label), `parameter`, `description`, `estimate`, `se` (on the log
scale where `scale` is `"log"`), `lower`, `upper` and `scale` (`"log"`,
`"natural"` or `"fixed"`, a parameter the fit did not estimate), with
the attribute `level`.

## See also

[`pex_fit_residuals()`](https://pexeasy.ipen.page/reference/pex_fit_residuals.md),
[`pex_survival_predict()`](https://pexeasy.ipen.page/reference/pex_survival_predict.md)
for the hazard ratio over time with its interval.

## Examples

``` r
set.seed(1)
d <- data.frame(years = rexp(120, rep(c(0.3, 0.2), each = 60)),
                died = rbinom(120, 1, 0.8),
                arm = rep(c("Standard", "New"), each = 60))
fits <- pex_fit_survival(d, "years", "died", "os", group = "arm",
                         distributions = c("weibull", "lognormal"))
pex_fit_estimates(fits)
#>   distribution      parameter
#> 1      Weibull       os_shape
#> 2      Weibull       os_scale
#> 3      Weibull os_armStandard
#> 4    lognormal     os_meanlog
#> 5    lognormal       os_sdlog
#> 6    lognormal os_armStandard
#>                                              description   estimate         se
#> 1                                    os (Weibull): shape  1.2073946 0.07591515
#> 2                                    os (Weibull): scale  6.7305269 0.12185191
#> 3 os (Weibull): coefficient of armStandard on log(scale) -0.5251349 0.16673599
#> 4                                os (lognormal): meanlog  1.4057547 0.14371311
#> 5                                  os (lognormal): sdlog  1.0458610 0.07076426
#> 6  os (lognormal): coefficient of armStandard on meanlog -0.4401191 0.20009743
#>        lower       upper   scale
#> 1  1.0404714  1.40109739     log
#> 2  5.3006427  8.54613194     log
#> 3 -0.8519315 -0.19833837 natural
#> 4  1.1240822  1.68742719 natural
#> 5  0.9104148  1.20145807     log
#> 6 -0.8323028 -0.04793531 natural
```
