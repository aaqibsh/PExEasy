# Fit copulas to two variables

Fits the Gaussian, t, Clayton, Gumbel and Frank copulas to the
dependence of two variables, such as two costs measured on the same
patients or two parameters' bootstrap or posterior samples (item 227).
Each copula's parameter comes from Kendall's tau of the data (the
Gaussian's and t's correlation sin(pi tau / 2), the t's degrees of
freedom by the most pseudo-likelihood among 1 to 30), and its
pseudo-log-likelihood from the data's ranks; the lowest AIC fits best.
The chosen copula goes into a model as a row of its `correlations`:
`kind` the copula and `correlation` Kendall's tau for an Archimedean
copula, or the correlation with the model's setting `psa_copula = "t"`
for the t copula.

## Usage

``` r
pex_fit_copula(x, y)
```

## Arguments

- x, y:

  Two numeric vectors of the same length, at least 10 pairs.

## Value

A data frame sorted by AIC: `copula`, `tau` (Kendall's tau of the data),
`parameter` (the correlation, or theta), `df` (the t copula's),
`log_likelihood` and `aic`. A copula that cannot have the data's tau
(Clayton and Gumbel with a negative one) has no row.

## References

Genest C, Favre AC. Everything you always wanted to know about copula
modeling but were afraid to ask. *Journal of Hydrologic Engineering*.
2007;12(4):347-368.

## See also

[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) (its
`correlations`),
[`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)

## Examples

``` r
set.seed(2)
z <- matrix(rnorm(400), ncol = 2) %*% chol(matrix(c(1, 0.6, 0.6, 1), 2))
pex_fit_copula(exp(z[, 1]), exp(z[, 2]))
#>     copula       tau parameter df log_likelihood       aic
#> 1    frank 0.4535678 4.9502864 NA      50.048173 -98.09635
#> 2 gaussian 0.4535678 0.6536994 NA      48.743216 -95.48643
#> 3        t 0.4535678 0.6536994 30      48.171678 -92.34336
#> 4   gumbel 0.4535678 1.8300533 NA      46.440441 -90.88088
#> 5  clayton 0.4535678 1.6601067 NA       8.889947 -15.77989
```
