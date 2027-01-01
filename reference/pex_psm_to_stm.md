# A state-transition model from a partitioned survival model's patient data

Builds the three-state model that NICE DSU Technical Support Document 19
recommends as a check of a partitioned survival model (D293): from each
patient's times of progression-free and overall survival, it fits the
moves from progression-free to progressed, from progression-free to
death (deaths before progression), and from progressed to death, the
last on the time since progression (a semi-Markov model). Each move is
fitted with
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
with the arm as a group, the two ways out of progression-free compete
within each cycle
([`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)),
and every alive state has a utility of 1, so that its QALYs are life
years to compare with the partitioned survival model's.

## Usage

``` r
pex_psm_to_stm(
  data,
  arm,
  pfs_time,
  pfs_event,
  os_time,
  os_event,
  distribution = "weibull",
  unit = "years",
  cycle_length = 1/12,
  n_cycles = 240L
)
```

## Arguments

- data:

  A data frame with a row per patient.

- arm:

  The column of the arms, which become the strategies.

- pfs_time, pfs_event:

  Columns of the time to progression or death and whether it was
  observed (1) or censored (0).

- os_time, os_event:

  Columns of the time to death and whether it was observed.

- distribution:

  The distribution fitted to every move.

- unit:

  The unit of the times, as in
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).

- cycle_length, n_cycles:

  The model's cycle length in years and number of cycles.

## Value

A Markov model with the states `"Progression-free"`, `"Progressed"` and
`"Dead"`, with the attribute `fits`, the three fits.

## References

Woods B, Sideris E, Palmer S, Latimer N, Soares M (2017). NICE DSU
Technical Support Document 19: partitioned survival analysis for
decision modelling in health care.

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
[`pex_compare_psm()`](https://pexeasy.ipen.page/reference/pex_compare_psm.md)
