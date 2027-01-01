# Rank correlations from data in a model

Puts the rank (Spearman) correlations between columns of data, such as
the costs and utilities of the same patients or the samples of another
analysis, in a model's correlations between the parameters of the same
names (item 168), as rank correlations (`kind = "rank"`), so that the
PSA draws the parameters with the data's dependence through its Gaussian
copula. Pairs among those parameters already in the model are replaced.

## Usage

``` r
pex_set_rank_correlations(model, data, parameters = names(data))
```

## Arguments

- model:

  A `pex_model`.

- data:

  A data frame with a numeric column per parameter.

- parameters:

  The columns to use, each the name of a parameter of the model with a
  PSA distribution; all of `data`'s by default.

## Value

The model with the correlations.

## See also

[`pex_fit_distribution()`](https://pexeasy.ipen.page/reference/pex_fit_distribution.md),
[`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)

## Examples

``` r
m <- pex_example("sick_sicker")
set.seed(1)
d <- data.frame(c_S1 = rgamma(50, 4, 0.001))
d$c_S2 <- d$c_S1 * 2 + rgamma(50, 4, 0.002)
m <- pex_set_rank_correlations(m, d)
m$correlations
#>   parameter_1 parameter_2 correlation kind
#> 1        c_S1        c_S2   0.9604322 rank
```
