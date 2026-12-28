# Forecasts for the budget impact

Projects a number, such as the people eligible for a treatment or the
share taking it up, from past years into the years of a budget impact
analysis (item 193): by a straight line, by constant growth (a straight
line in the logarithm) or, for shares between 0 and 1, by a logistic
curve (a straight line in the log odds), each fitted by least squares,
with a prediction interval.

## Usage

``` r
pex_forecast(
  years,
  values,
  future,
  method = c("linear", "growth", "logistic", "smoothing", "arima"),
  level = 0.95,
  scale = c("natural", "log", "logit"),
  order = c(1, 0, 0)
)
```

## Arguments

- years, values:

  The past years and their values.

- future:

  The years to forecast.

- method:

  `"linear"`, `"growth"` (values above 0), `"logistic"` (shares strictly
  between 0 and 1), `"smoothing"` or `"arima"`.

- level:

  The level of the prediction interval.

- scale:

  For `"smoothing"` and `"arima"`: `"natural"`, `"log"` (values above 0)
  or `"logit"` (shares strictly between 0 and 1); the forecasts and
  their intervals are brought back from it.

- order:

  For `"arima"`: the orders of the autoregression, the differencing and
  the moving average, three whole numbers.

## Value

A data frame with `year`, `forecast`, `lower` and `upper`.

## Details

Two methods of time series follow the recent years more than the early
ones (item 229), for years equally spaced and forecasts on the same
spacing: `"smoothing"`, Holt's exponential smoothing of a level and a
trend
([`stats::HoltWinters()`](https://rdrr.io/r/stats/HoltWinters.html)
without seasons), and `"arima"`, a linear trend with autoregressive
moving-average errors
([`stats::arima()`](https://rdrr.io/r/stats/arima.html) with the years
as a regressor; with differencing, the trend is a drift). Both need a
series long enough to estimate them, about six years or more, and work
on the scale `scale`.

## See also

[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)

## Examples

``` r
pex_forecast(2019:2024, c(1200, 1260, 1310, 1390, 1450, 1500), 2025:2029)
#>   year forecast    lower    upper
#> 1 2025 1566.667 1536.821 1596.513
#> 2 2026 1628.095 1594.795 1661.396
#> 3 2027 1689.524 1652.354 1726.694
#> 4 2028 1750.952 1709.614 1792.290
#> 5 2029 1812.381 1766.658 1858.104
pex_forecast(2020:2024, c(0.05, 0.09, 0.16, 0.24, 0.33), 2025:2027, "logistic")
#>   year  forecast     lower     upper
#> 1 2025 0.4836572 0.3885800 0.5799325
#> 2 2026 0.6219779 0.5125110 0.7202797
#> 3 2027 0.7429386 0.6333057 0.8286617
y <- c(980, 1010, 1070, 1100, 1180, 1210, 1290, 1330, 1390, 1450)
pex_forecast(2015:2024, y, 2025:2027, "smoothing")
#>   year forecast    lower    upper
#> 1 2025 1504.418 1467.009 1541.827
#> 2 2026 1560.567 1508.220 1612.914
#> 3 2027 1616.716 1540.841 1692.590
```
