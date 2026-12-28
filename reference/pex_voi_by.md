# The value of information of each scenario or subgroup

The EVPI, and the EVPPI of chosen parameters, of each scenario of
[`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
or each subgroup (and the population) of
[`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)
(D295), at one willingness to pay: whether more research is worth more
in some settings or groups than in others.

## Usage

``` r
pex_voi_by(x, wtp = NULL, parameters = NULL, population = 1)
```

## Arguments

- x:

  The result of
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
  or
  [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md).

- wtp:

  The willingness to pay; by default the model's.

- parameters:

  Parameters (or a list of groups) whose EVPPI to give, as in
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md);
  `NULL` for the EVPI only.

- population:

  The number of people the decision concerns.

## Value

A data frame with `run` (the scenario or subgroup), `evpi` and, for each
parameter or group, its EVPPI in a column of its name.

## See also

[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
