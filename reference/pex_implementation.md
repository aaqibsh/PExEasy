# The value of implementation

What getting everyone onto the best strategy is worth (D266): the
expected value of perfect implementation, the net monetary benefit of
the strategy that is best on average minus that of the strategies as
they are used now, in the shares `shares` (Fenwick, Claxton and Sculpher
2008). Given a probabilistic analysis, the expected value of perfect
information is beside it, so that the value of acting on what is known
can be weighed against the value of learning more.

## Usage

``` r
pex_implementation(x, shares, wtp = NULL, population = 1)
```

## Arguments

- x:

  Results of a base case
  ([`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)) or a
  probabilistic analysis
  ([`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)),
  whose mean costs and QALYs are used.

- shares:

  The shares of the strategies in use now, named by the strategies and
  adding up to 1; strategies left out have none.

- wtp:

  One or more thresholds per QALY; by default the model's.

- population:

  The number of people, such as from
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md);
  the default 1 gives values per person.

## Value

A data frame with `wtp`, `optimal` (the strategy best on average),
`share_optimal` (its share now), `nmb_optimal` and `nmb_current` (per
person), `implementation` (their difference times the population) and
`evpi` (times the population, `NA` without a probabilistic analysis),
with the attributes `shares` (every strategy's), `population`, `n_sim`
(the samples of the probabilistic analysis, `NULL` for a base case) and
`currency`.

## References

Fenwick E, Claxton K, Sculpher M (2008). The value of implementation and
the value of information: combined and uneven development. *Medical
Decision Making* 28(1): 21-32.

## See also

[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
[`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md)

## Examples

``` r
r <- pex_run(pex_example("hiv"))
pex_implementation(r, c(Monotherapy = 0.6, Combination = 0.4), wtp = 30000)
#>     wtp     optimal share_optimal nmb_optimal nmb_current implementation evpi
#> 1 30000 Combination           0.4      217520    204051.7       13468.36   NA
```
