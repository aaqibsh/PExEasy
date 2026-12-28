# Fit distributions to sample data

Fits the normal, lognormal, gamma and beta distributions to sample data,
such as patients' costs or utilities, by maximum likelihood, and
compares them (item 121): their log-likelihood, AIC, BIC and
Kolmogorov-Smirnov distance. A family that cannot take the data (a
lognormal or gamma with values of 0 or below, a beta outside 0 to 1) is
left out with a note.

## Usage

``` r
pex_fit_distribution(
  x,
  distributions = c("normal", "lognormal", "gamma", "beta")
)
```

## Arguments

- x:

  The sample data, numbers, or a data frame of series, a numeric column
  each.

- distributions:

  The families to fit: any of `"normal"`, `"lognormal"`, `"gamma"` and
  `"beta"`.

## Value

A list of class `pex_distribution_fits`: `data` and `table`, with a row
per family: `distribution`, `parameters` (as R's functions take them,
such as `"shape = 2.1, rate = 0.0014"`), `log_likelihood`, `aic`, `bic`,
`ks` (the largest distance between the data's and the fit's distribution
functions), `mean`, `sd`, `formula` (one draw, for a simulation's
formulas) and `note`; `best`, the family of lowest AIC.
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the
data's histogram with the fitted densities. For a data frame, a list of
class `pex_distribution_fit_set`: `fits`, the fits of each column;
`table`, each column's family of lowest AIC with its parameters, mean
and standard deviation; and `correlation`, the rank correlations of the
columns.

## Details

The fits describe the values themselves, one patient's cost; a cohort
model's parameter holds their mean, whose uncertainty
[`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md)
gives from the same data (`data`), in the family chosen here, and
[`pex_set_distribution()`](https://pexeasy.ipen.page/reference/pex_set_distribution.md)
gives a parameter. A simulation's patients can draw their own values
with the formula in the table, such as `rgamma(1, 2.1, 0.0014)`.

With a data frame of several series, such as each patient's costs and
utility, it fits every numeric column and gives the rank (Spearman)
correlations between them (item 168);
[`pex_set_rank_correlations()`](https://pexeasy.ipen.page/reference/pex_set_rank_correlations.md)
puts those correlations in a model, so that the PSA keeps the data's
dependence through its Gaussian copula.

## See also

[`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md),
[`pex_set_distribution()`](https://pexeasy.ipen.page/reference/pex_set_distribution.md),
[`pex_set_rank_correlations()`](https://pexeasy.ipen.page/reference/pex_set_rank_correlations.md)

## Examples

``` r
set.seed(1)
costs <- rgamma(200, shape = 2, rate = 0.001)
fits <- pex_fit_distribution(costs)
fits
#> Distributions fitted to 200 values; lowest AIC: Gamma 
#>  Distribution Parameters                       AIC                         
#>  Normal       mean = 1862.8, sd = 1247.5       3423.1                      
#>  Lognormal    meanlog = 7.26, sdlog = 0.80563  3389.1                      
#>  Gamma        shape = 2.0036, rate = 0.0010755 3369.4                      
#>  Beta                                          needs values between 0 and 1
#>  KS    Mean SD  
#>  0.113 1863 1247
#>  0.082 1968 1881
#>  0.036 1863 1316
#>                 
plot(fits)

# The uncertainty of the mean cost, for a parameter
pex_distribution(fits$best, data = costs)
#> Gamma distribution from the mean of 200 values: value (the base case) 1,863,
#> standard error 88.43; mean 1,863, standard deviation 88.43; 95% of the PSA's
#> draws between 1,694 and 2,040.
```
