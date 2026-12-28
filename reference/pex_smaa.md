# Benefit-risk with uncertain weights (SMAA)

Stochastic multicriteria acceptability analysis (item 234), beside
[`pex_mcda()`](https://pexeasy.ipen.page/reference/pex_mcda.md): when
the criteria's weights are not known, or known only in part, it draws
many sets of weights, uniformly among those allowed, and scores the
options with each by the same linear values and weighted sum, so that
each option's chance of each rank shows how much the choice rests on the
weights (Lahdelma and Salminen, 2001; Tervonen et al., 2011). The
weights may be anything (no preferences), ordered by importance, within
intervals, or both; the performance may be uncertain too, normal with
the standard deviations given.

## Usage

``` r
pex_smaa(
  performance,
  weights = NULL,
  direction = NULL,
  worst = NULL,
  best = NULL,
  weight_order = NULL,
  performance_sd = NULL,
  n = 10000,
  seed = 1
)
```

## Arguments

- performance:

  A data frame: the options' names in its first column and a numeric
  column per criterion.

- weights:

  `NULL` for any weights, a list of the lowest and highest weight of
  some criteria (such as `list(efficacy = c(0.3, 0.6))`; the weights add
  up to 1), or the weights themselves, named or in the order of the
  columns, when only the performance is uncertain.

- direction:

  `"higher"` (more is better, the default) or `"lower"` for each
  criterion.

- worst, best:

  The performance that scores 0 and 100 on each criterion; by default
  the worst and best of the options.

- weight_order:

  The criteria from the most important to the least, all of them or the
  first ones only; `NULL` for no order.

- performance_sd:

  The standard deviations of the performance, a data frame or matrix of
  the criteria's columns with a row per option (in the order of
  `performance`); `NULL` when the performance is certain.

- n:

  The number of draws.

- seed:

  Random seed; `NULL` continues the session's random numbers. The
  session's random numbers are restored afterwards with a seed.

## Value

A `pex_smaa`: `acceptability` (options by ranks, shares),
`central_weights` (options by criteria; `NA` for an option never first),
`confidence` (by option), `criteria`, `n` and `accepted` (the share of
the weights drawn that were within the intervals).

## Details

Each criterion's values run, as in
[`pex_mcda()`](https://pexeasy.ipen.page/reference/pex_mcda.md), from 0
at the worst option's performance to 100 at the best's (their means when
the performance is uncertain), a draw beyond them scoring below 0 or
above 100; with `worst` and `best` given, from those, values beyond them
cut at 0 and 100.

The results are each option's rank acceptability (the share of the draws
in which it takes each rank), its central weights (the mean of the
weights with which it ranks first) and its confidence factor (the share
of the draws of the performance in which it ranks first with its central
weights; 1 or 0 when the performance is certain).

## References

Lahdelma R, Salminen P. SMAA-2: stochastic multicriteria acceptability
analysis for group decision making. Oper Res. 2001;49(3):444-454.
[doi:10.1287/opre.49.3.444.11220](https://doi.org/10.1287/opre.49.3.444.11220)

Tervonen T, van Valkenhoef G, Buskens E, Hillege HL, Postmus D. A
stochastic multicriteria model for evidence-based decision making in
drug benefit-risk analysis. Stat Med. 2011;30(12):1419-1428.
[doi:10.1002/sim.4194](https://doi.org/10.1002/sim.4194)

## See also

[`pex_mcda()`](https://pexeasy.ipen.page/reference/pex_mcda.md)

## Examples

``` r
p <- data.frame(option = c("X", "Y", "Z"), efficacy = c(0.8, 0.9, 0.7),
                cost = c(10, 20, 8), safety = c(3, 4, 5))
s <- pex_smaa(p, direction = c("higher", "lower", "higher"),
              weight_order = c("efficacy", "safety"))
s
#> Stochastic multicriteria acceptability analysis of 3 options on 3 criteria (10,000 draws)
#> 
#> Rank acceptability (% of the draws in each rank):
#>      1    2    3
#> X  0.0 46.3 53.7
#> Y 94.7  5.3  0.0
#> Z  5.3 48.4 46.3
#> 
#> Central weights (the mean weights with which each option ranks first):
#>   efficacy  cost safety
#> X       NA    NA     NA
#> Y    0.625 0.101  0.274
#> Z    0.387 0.273  0.340
#> 
#> Confidence factors (% first with its central weights):
#>   X   Y   Z 
#>   0 100 100 
plot(s)
```
