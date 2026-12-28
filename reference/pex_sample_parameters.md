# Sample parameter values for probabilistic sensitivity analysis

Draws `n_sim` values of every parameter from its distribution by inverse
transform sampling: one uniform draw per sample and uncertain parameter,
in the order of the parameters table, mapped through the distribution's
quantile function
([`qbeta_mse()`](https://pexeasy.ipen.page/reference/qbeta_mse.md),
[`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md),
[`stats::qnorm()`](https://rdrr.io/r/stats/Normal.html),
[`stats::qlnorm()`](https://rdrr.io/r/stats/Lognormal.html),
[`stats::qunif()`](https://rdrr.io/r/stats/Uniform.html), a triangular,
a beta-PERT or a truncated normal quantile). Fixed parameters keep their
value.

## Usage

``` r
pex_sample_parameters(
  model,
  n_sim,
  seed = NULL,
  sampling = c("random", "latin", "sobol", "antithetic")
)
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

- sampling:

  How the uniform numbers are drawn: `"random"` (independent draws,
  simple Monte Carlo), `"latin"` (a Latin hypercube), `"sobol"`
  (randomly shifted Sobol points) or `"antithetic"` (mirrored pairs).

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
\\\rho\\. A correlation of the kind `"rank"` is first turned into the
correlation of normal scores that gives it, \\2 \sin(\pi \rho / 6)\\, so
the two parameters have exactly that rank correlation whatever their
distributions. Each parameter keeps its own distribution, and parameters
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

The parameters of a group of the `dirichlet` table of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) are
drawn together from a Dirichlet distribution with parameters \\\alpha_i
= n v_i / \sum_j v_j\\, where \\v_i\\ are their values and \\n\\ the
total of their counts: each takes its uniform number, in the order of
the parameters table, through the quantile function of a gamma
distribution of shape \\\alpha_i\\
([`stats::qgamma()`](https://rdrr.io/r/stats/GammaDist.html)), and is
divided by the sum of its group's draws. Their means are then their
values, each has a beta distribution with parameters \\\alpha_i\\ and
\\n - \alpha_i\\, and each sample of the group adds up to exactly 1.

The model's `constraints` (item 123) are kept in every sample: a sample
in which a `lower` parameter is above its `upper` one is drawn again,
with all its drawn parameters (independent uniform numbers whatever the
sampling; the parameters of sets of samples keep their values), until it
keeps them all, so that the samples come from the parameters' joint
distribution restricted to the orders. The attribute `redrawn` of the
result counts the draws made again.

With `sampling = "latin"`, the uniform numbers form a Latin hypercube
(McKay, Beckman and Conover, 1979): for each uncertain parameter, the
interval from 0 to 1 is split into `n_sim` equal parts, and each sample
takes a point drawn uniformly in one of them, the parts in a random
order of their own for each parameter. Each parameter's samples then
cover its distribution evenly, which makes the PSA's means and
percentiles more precise for the same number of samples. The points are
drawn first, then each parameter's order (`order(runif(n_sim))`), so
that the draws take twice as many random numbers. The Gaussian copula
and the Dirichlet division come after: the first parameter of a
correlated group keeps exactly one sample in each part, and the others,
and the parameters of a Dirichlet group, keep it only approximately.

With `sampling = "sobol"`, the uniform numbers are Sobol points (Sobol,
1967) with the direction numbers of Joe and Kuo (2008), for up to 500
uncertain parameters, each parameter's coordinates shifted by a random
31-bit number (a random digital shift, drawn with the seed), so that the
samples are random and their means unbiased, yet spread more evenly than
random ones, in every pair of parameters too; a number of samples that
is a power of 2 keeps that balance best (D299).

With `sampling = "antithetic"`, each uniform number drawn is followed by
its mirror, one minus it, for every parameter at once (item 177): the
samples come in pairs whose errors in the PSA's means largely cancel
when the results move with the parameters in one direction, so the means
are more precise for the same number of samples; the pairs also show
whether the random numbers sway a result. An odd number of samples ends
on an unpaired one. The Gaussian copula and the Dirichlet division keep
each pair's mirroring for the normal scores (a sample's scores are the
other's with the sign changed).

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
# A Latin hypercube: one sample in each tenth of each distribution, such
# as that of n_AA, a gamma distribution of shape 1251
x <- pex_sample_parameters(pex_example("hiv"), n_sim = 10, seed = 1,
                           sampling = "latin")
sort(ceiling(10 * pgamma(x[, "n_AA"], 1251)))
#>  [1]  1  2  3  4  5  6  7  8  9 10
```
