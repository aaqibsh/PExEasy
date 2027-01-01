# Regressions fitted to patient data

Fits a linear, logistic or Poisson regression to a table of patients
(item 214) by base R's
[`stats::glm()`](https://rdrr.io/r/stats/glm.html), for risk equations
and other relations of a model's inputs to the patients'
characteristics: the probability of an event by age and sex, a cost by
severity, the events per year.
[`pex_add_regression()`](https://pexeasy.ipen.page/reference/pex_add_regression.md)
puts its coefficients into a model as parameters, with their covariance
for the PSA, and its prediction as a calculation.

## Usage

``` r
pex_fit_regression(
  data,
  formula,
  family = c("linear", "logistic", "poisson"),
  exposure = NULL,
  weights = NULL
)
```

## Arguments

- data:

  A data frame with a row per patient.

- formula:

  The regression: a formula, or text such as `"event ~ age + sex"` that
  uses only the names of columns, numbers, `+ - * : / ^ ( )` and
  [`I()`](https://rdrr.io/r/base/AsIs.html),
  [`log()`](https://rdrr.io/r/base/Log.html),
  [`exp()`](https://rdrr.io/r/base/Log.html) and
  [`sqrt()`](https://rdrr.io/r/base/MathFun.html). Columns of text
  become indicators of each value against the first.

- family:

  `"linear"` (normal errors, the identity link), `"logistic"` (an
  outcome of 0 and 1, the logit link) or `"poisson"` (counts, the log
  link).

- exposure:

  For `"poisson"` only: the name of a column of each patient's time at
  risk, whose logarithm is an offset, so that the prediction is a rate
  per unit of that time.

- weights:

  The name of a column of weights, or `NULL`.

## Value

A `pex_regression`: `coefficients`, `vcov` (their covariance), `family`,
`formula`, `n`, `df` (the residual degrees of freedom), `aic`,
`deviance`, `null_deviance`, `sigma` (a linear regression's residual
standard deviation, else `NA`), `exposure`, and `terms` and `xlevels`,
which give the columns of a profile of patients.

## See also

[`pex_add_regression()`](https://pexeasy.ipen.page/reference/pex_add_regression.md),
[`pex_describe_data()`](https://pexeasy.ipen.page/reference/pex_describe_data.md)

## Examples

``` r
set.seed(1)
d <- data.frame(age = round(runif(500, 40, 80)),
                sex = sample(c("F", "M"), 500, TRUE))
d$event <- rbinom(500, 1, plogis(-6 + 0.07 * d$age + 0.4 * (d$sex == "M")))
fit <- pex_fit_regression(d, "event ~ age + sex", "logistic")
fit
#> Logistic regression of 500 rows: event ~ age + sex
#> 
#>         term    estimate         se        lower       upper      p_value
#>  (Intercept) -4.83081836 0.72426907 -6.250359654 -3.41127707 2.559391e-11
#>          age  0.04978742 0.01088843  0.028446485  0.07112836 4.819264e-06
#>         sexM  0.46501149 0.24100713 -0.007353809  0.93737678 5.367488e-02
#>   odds_ratio
#>  0.007979988
#>  1.051047643
#>  1.592032478
#> 
#> AIC 454.85; deviance 448.85 (474.41 without covariates)
```
