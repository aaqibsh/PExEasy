# Compare a partitioned survival model with its state-transition check

The life years in each state of a partitioned survival model and of the
state-transition model of
[`pex_psm_to_stm()`](https://pexeasy.ipen.page/reference/pex_psm_to_stm.md)
(D293), by strategy, with their differences; large differences point to
the PSM's extrapolation (NICE DSU TSD 19). The states are matched by
order: progression-free, progressed.

## Usage

``` r
pex_compare_psm(psm, stm)
```

## Arguments

- psm, stm:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for the
  two models.

## Value

A data frame with `strategy`, `state`, `psm`, `stm` and `difference`
(undiscounted life years).

## See also

[`pex_psm_to_stm()`](https://pexeasy.ipen.page/reference/pex_psm_to_stm.md)
