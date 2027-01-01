# Transitions from a multinomial logistic regression

Fits, for each state people start an interval in, a multinomial logistic
regression of the state they are in at its end on their characteristics
(item 194), as hesim's multi-state cohort models do: the probability of
each destination is exp(x b_k) / (1 + sum_j exp(x b_j)), staying in the
same state (or the first destination seen) being the reference. The fit
is by maximum likelihood in base R;
[`pex_add_mlogit()`](https://pexeasy.ipen.page/reference/pex_add_mlogit.md)
writes the transitions into a model.

## Usage

``` r
pex_fit_mlogit(data, from, to, covariates = character(), weights = NULL)
```

## Arguments

- data:

  A data frame with a row per patient and interval.

- from, to:

  The names of its columns of the state at the start and at the end of
  each interval.

- covariates:

  The names of numeric columns that the probabilities depend on; none
  for probabilities alone.

- weights:

  The name of a column of weights, or `NULL`.

## Value

An object of class `pex_mlogit`: `fits`, a list by starting state of
`coefficients` (a matrix, destinations other than the reference in rows
and the intercept and covariates in columns), `vcov`, `reference`, `n`
and `loglik`; and `covariates`.

## See also

[`pex_add_mlogit()`](https://pexeasy.ipen.page/reference/pex_add_mlogit.md)

## Examples

``` r
set.seed(1)
d <- data.frame(from = "Well", age = runif(300, 40, 80))
p_sick <- plogis(-4 + 0.05 * d$age)
d$to <- ifelse(runif(300) < p_sick, "Sick", "Well")
fit <- pex_fit_mlogit(d, "from", "to", "age")
fit$fits$Well$coefficients
#>      (Intercept)        age
#> Sick    -4.02677 0.05004067
```
