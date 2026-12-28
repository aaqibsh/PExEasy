# A regression's coefficients and prediction in a model

Puts the fit of
[`pex_fit_regression()`](https://pexeasy.ipen.page/reference/pex_fit_regression.md)
into a model (item 214): a parameter for each coefficient, normally
distributed with its standard error and correlated with the others by
their covariance for the PSA; a fixed parameter for each column of the
profile of the cohort (`x_` and the column); and the calculations of the
linear predictor and of the prediction, the regression's inverse link of
it: the mean of a linear regression, the probability of a logistic one
and the rate of a Poisson one (per unit of the time at risk). Formulas
then use the calculation `name`, as a risk equation. A linear regression
also gives a fixed parameter of its residual standard deviation
(`sigma_` and `name`).

## Usage

``` r
pex_add_regression(model, fit, name, profile = list())
```

## Arguments

- model:

  A PExEasy model.

- fit:

  The result of
  [`pex_fit_regression()`](https://pexeasy.ipen.page/reference/pex_fit_regression.md).

- name:

  The name of the prediction's calculation, such as `"p_event"`; the
  parameters are named `b_<name>_<term>`, `x_<name>_<column>` and the
  linear predictor `eta_<name>`.

- profile:

  The cohort's characteristics, named by the data's columns: a number
  for a column of numbers and a value for a column of text. A column of
  numbers that enters the regression only as itself (not transformed or
  in an interaction) may instead have a formula of the model's inputs,
  such as `"start_age + time"`.

## Value

The model with the parameters, correlations and calculations.

## See also

[`pex_fit_regression()`](https://pexeasy.ipen.page/reference/pex_fit_regression.md),
[`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)

## Examples

``` r
set.seed(1)
d <- data.frame(age = round(runif(500, 40, 80)),
                sex = sample(c("F", "M"), 500, TRUE))
d$event <- rbinom(500, 1, plogis(-6 + 0.07 * d$age + 0.4 * (d$sex == "M")))
fit <- pex_fit_regression(d, "event ~ age + sex", "logistic")
m <- pex_add_regression(pex_example("hiv"), fit, "p_event",
                        profile = list(age = 60, sex = "M"))
m$calculations[m$calculations$name %in% c("eta_p_event", "p_event"), ]
#>           name                                               description
#> 11 eta_p_event             Linear predictor of the regression of p_event
#> 12     p_event Prediction of the logistic regression (event ~ age + sex)
#>                                                                         expression
#> 11 b_p_event_int + b_p_event_age * x_p_event_age + b_p_event_sexM * x_p_event_sexM
#> 12                                                     1 / (1 + exp(-eta_p_event))
```
