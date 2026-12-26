# Set standard errors and correlations from a covariance matrix

Fills in the standard errors of a group of parameters and the
correlations between them from their covariance matrix, such as
[`vcov()`](https://rdrr.io/r/stats/vcov.html) of a fitted survival curve
or the published covariance matrix of a regression, or the correlations
alone from a correlation matrix. The probabilistic analysis then draws
these parameters together (see
[`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)).

## Usage

``` r
pex_set_covariance(
  model,
  matrix,
  parameters = rownames(matrix),
  type = c("covariance", "correlation")
)
```

## Arguments

- model:

  A `pex_model`.

- matrix:

  A symmetric, positive definite numeric matrix (or a data frame of
  numbers) with one row and one column per parameter.

- parameters:

  The names of the parameters of the rows and columns, in their order.
  Defaults to the row names of `matrix`.

- type:

  `"covariance"` sets the standard errors (the square roots of the
  variances) and the correlations (each covariance divided by the two
  standard errors); `"correlation"` sets the correlations only, and the
  diagonal must be 1.

## Value

The model with the new standard errors and correlations.

## Details

The matrix is used as given, on the scale of each parameter's standard
error. A lognormal parameter's standard error is on the log scale, so
its row and column must be of the logarithm (flexsurv's
[`vcov()`](https://rdrr.io/r/stats/vcov.html) of a Weibull curve, for
example, is of the log shape and the log scale). A normal parameter's
are of its values. Gamma and beta parameters take the standard error of
their values, and their correlations act between normal scores. Uniform,
triangular and PERT parameters are set by their minimum and maximum, so
they can only be in a correlation matrix.

The pairs of named parameters replace the ones the model had, except
those with a correlation of exactly 0, which are left out; pairs with
other parameters stay.
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
checks the correlations of the whole model.

## See also

[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md),
[`pex_se_from_ci()`](https://pexeasy.ipen.page/reference/pex_se_from_ci.md),
[`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)

## Examples

``` r
# The covariance matrix of a Weibull curve's log shape and log scale, as
# flexsurv's vcov() gives it
v <- matrix(c(0.0064, -0.002, -0.002, 0.0025), 2, 2,
            dimnames = rep(list(c("pfs_shape", "pfs_scale")), 2))
m <- pex_set_covariance(pex_example("cancer_psm"), v)
m$parameters[1:2, c("name", "dist", "se")]
#>        name      dist   se
#> 1 pfs_shape lognormal 0.08
#> 2 pfs_scale lognormal 0.05
m$correlations
#>   parameter_1 parameter_2 correlation   kind
#> 1    os_shape    os_scale        -0.3 normal
#> 2   pfs_shape   pfs_scale        -0.5 normal
```
