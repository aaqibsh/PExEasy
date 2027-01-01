# Pool experts' judgments into a distribution

Fits a distribution to each expert's judgments, pools the experts with a
linear opinion pool (each with the same weight, unless `weights` are
given) and fits one distribution of the same family to the pool, for the
probabilistic analysis (D260), as the Sheffield Elicitation Framework
(SHELF) does with its quantile method. Each judgment is a value that the
expert believes the parameter is below with the given probability, such
as a median (0.5) and the 5th and 95th percentiles. Chips placed in bins
(the roulette method) are read as the same: each bin's upper edge with
the share of the expert's chips at or below it (edges with none or all
of the chips left out).

## Usage

``` r
pex_elicit(judgments, dist = "beta", weights = NULL)

# S3 method for class 'pex_elicitation'
print(x, ...)

# S3 method for class 'pex_elicitation'
plot(x, ...)
```

## Arguments

- judgments:

  A data frame with a row per judgement: `expert`, `probability`
  (between 0 and 1) and `value`; two or more per expert. Or, for chips
  in bins, a row per bin: `expert`, `upper` (the bin's upper edge) and
  `chips`.

- dist:

  The family: `"normal"`, `"lognormal"`, `"beta"` or `"gamma"`.

- weights:

  Optional weights of the experts, in the order they first appear (made
  to add up to 1).

- x:

  A `pex_elicitation` object.

- ...:

  Not used.

## Value

An object of class `pex_elicitation`: `experts` (each expert's fitted
`value` and `se`, in the parameters' terms), `pooled` (the
`pex_distribution` fitted to the pool, which
[`pex_set_distribution()`](https://pexeasy.ipen.page/reference/pex_set_distribution.md)
gives to a parameter), `quantiles` (the pool's quantiles it was fitted
to), `dist`, `weights` and `judgments`.

## References

Oakley JE, O'Hagan A (2019). SHELF: the Sheffield Elicitation Framework
(version 4). School of Mathematics and Statistics, University of
Sheffield.

## See also

[`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md),
[`pex_set_distribution()`](https://pexeasy.ipen.page/reference/pex_set_distribution.md)

## Examples

``` r
j <- data.frame(expert = rep(c("A", "B"), each = 3),
                probability = rep(c(0.05, 0.5, 0.95), 2),
                value = c(0.10, 0.20, 0.35, 0.15, 0.30, 0.45))
e <- pex_elicit(j, "beta")
e
#> Experts' Beta distributions (value, standard error):
#>   A: 0.2107, 0.07689
#>   B: 0.2958, 0.09063
#> Beta distribution from the pooled judgements of 2 experts: value (the base
#> case) 0.2533, standard error 0.0943; mean 0.2533, standard deviation 0.0943;
#> 95% of the PSA's draws between 0.09446 and 0.458.
plot(e)
```
