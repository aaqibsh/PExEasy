# A multinomial logistic regression's transitions in a model

Writes the fit of
[`pex_fit_mlogit()`](https://pexeasy.ipen.page/reference/pex_fit_mlogit.md)
into a Markov model (item 194): a parameter of each coefficient,
normally distributed with its standard error and correlated with the
others of its starting state by their covariance for the PSA, a
parameter of each covariate at the profile given, a calculation of each
destination's linear predictor, and the transitions of the chosen
strategies (the reference destination by the complement, C). A
destination no one starts from, such as death, keeps everyone unless the
model already has its transitions. The fit's interval should match the
model's cycle length.

## Usage

``` r
pex_add_mlogit(model, fit, profile = NULL, strategies = NULL)
```

## Arguments

- model:

  A Markov model whose states include those of the fit.

- fit:

  The result of
  [`pex_fit_mlogit()`](https://pexeasy.ipen.page/reference/pex_fit_mlogit.md).

- profile:

  The covariates' values for the cohort, named; by default none.

- strategies:

  The strategies whose transitions are set; by default all.

## Value

The model with the parameters (`b_<from>_<to>_<term>` and
`x_<covariate>`), calculations (`eta_<from>_<to>`), correlations and
transitions.

## See also

[`pex_fit_mlogit()`](https://pexeasy.ipen.page/reference/pex_fit_mlogit.md)

## Examples

``` r
set.seed(1)
d <- data.frame(from = "Well", age = runif(300, 40, 80))
d$to <- ifelse(runif(300) < plogis(-4 + 0.05 * d$age), "Sick", "Well")
fit <- pex_fit_mlogit(d, "from", "to", "age")
m <- pex_model(states = data.frame(name = c("Well", "Sick"), dead = FALSE),
               strategies = "Usual care",
               transitions = data.frame(strategy = "Usual care", from = "Sick",
                                        to = "Sick", expression = "1"))
m <- pex_add_mlogit(m, fit, profile = c(age = 60))
m$transitions
#>     strategy from   to                                    expression
#> 1 Usual care Well Well                                             C
#> 2 Usual care Well Sick exp(eta_Well_Sick) / (1 + exp(eta_Well_Sick))
#> 3 Usual care Sick Sick                                             1
```
