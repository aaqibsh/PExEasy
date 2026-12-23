# Sample parameter values for probabilistic sensitivity analysis

Draws `n_sim` values of every parameter from its distribution by inverse
transform sampling: one uniform draw per sample and uncertain parameter,
in the order of the parameters table, mapped through the distribution's
quantile function
([`qbeta_mse()`](https://pexeasy.ipen.page/reference/qbeta_mse.md),
[`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md),
[`stats::qnorm()`](https://rdrr.io/r/stats/Normal.html),
[`stats::qlnorm()`](https://rdrr.io/r/stats/Lognormal.html),
[`stats::qunif()`](https://rdrr.io/r/stats/Uniform.html) or a triangular
quantile). Fixed parameters keep their value.

## Usage

``` r
pex_sample_parameters(model, n_sim, seed = NULL)
```

## Arguments

- model:

  A `pex_model`.

- n_sim:

  Number of samples.

- seed:

  Random seed. If not `NULL`,
  [`set.seed()`](https://rdrr.io/r/base/Random.html) is called with it,
  so the same seed always gives the same samples.

## Value

A numeric matrix with one row per sample and one column per parameter.

## Details

Correlated parameters (the `correlations` of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)) are
sampled with a Gaussian copula, as in heemod: their uniform draws are
turned into standard normal scores, multiplied by the Cholesky factor of
their correlation matrix and turned back into uniforms before the
quantile functions. Normal parameters then have exactly the given
correlations (and with their standard errors a multivariate normal
distribution), lognormal parameters have them between their logarithms,
and the other distributions between their normal scores, whose rank
(Spearman) correlation is \\6 \arcsin(\rho / 2) / \pi\\, within 0.02 of
\\\rho\\. Each parameter keeps its own distribution, and parameters
without correlations get the same samples as in a model without any.

Parameters with the distribution `"samples"` take no uniform number:
they are drawn from their sets of samples (the `samples` of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md), see
[`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)),
after the uniform numbers of the other parameters, so that these take
the values they would take with those parameters fixed. In each sample,
the parameters of a set take the values of one of its samples together,
which keeps their joint distribution; the sets are drawn independently,
in the order of their first rows, with the rule of hesim's `custom()`
distribution: a set with as many samples as `n_sim` gives sample i its
sample i; a larger set, the first `n_sim` of its samples in a random
order (`order(runif(n))`, without replacement); a smaller one, samples
drawn with replacement (`ceiling(n * runif(n_sim))` for a set of `n`
samples).

## Examples

``` r
head(pex_sample_parameters(pex_example("hiv"), n_sim = 5, seed = 1))
#>          n_AA     n_AB     n_AC     n_AD     n_BB     n_BC     n_BD     n_CC
#> [1,] 1228.643 374.0012 107.0678 16.64436 772.2952 505.1473 14.49692 1327.509
#> [2,] 1239.165 380.3493 105.9679 19.12623 709.2819 463.1942 15.65345 1341.633
#> [3,] 1257.172 357.4771 120.9873 28.48101 741.2548 504.9286 14.60621 1267.357
#> [4,] 1298.285 355.8641 112.5268 15.45400 700.0832 537.5349 11.51794 1333.293
#> [5,] 1221.348 321.6578 123.7882 19.97712 714.0031 502.4152 18.57825 1303.561
#>          n_CD   rr_comb   c_med_A   c_med_B   c_med_C c_zido c_lami
#> [1,] 456.1515 0.5834454 1789.6341  319.7505 21980.881   2278 2086.5
#> [2,] 444.6000 0.3631355 5442.5199 1160.3541  3130.639   2278 2086.5
#> [3,] 453.2142 0.5040900 1588.6307 2231.4024  5534.419   2278 2086.5
#> [4,] 439.4587 0.5654699  773.7995 3310.5789  3639.351   2278 2086.5
#> [5,] 438.2266 0.5544243  202.0179 1593.9820  9478.177   2278 2086.5
```
