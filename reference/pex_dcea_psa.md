# The distributional analysis over the probabilistic samples

Repeats [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md)
for each sample of a probabilistic analysis (D285): each sample's
incremental cost and QALYs per patient are shared among the groups as in
the base case, giving the uncertainty of the net health benefit, of the
change in equally distributed health (social welfare) and of the
reduction in inequality, and the probability of each quadrant of the
equity-efficiency plane.

## Usage

``` r
pex_dcea_psa(
  psa,
  groups = pex_dcea_england(),
  intervention = NULL,
  comparator = NULL,
  patients = NULL,
  threshold = NULL,
  aversion = 10.95,
  kolm = 0.15
)
```

## Arguments

- psa:

  The result of
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md).

- groups, patients, threshold, aversion, kolm:

  As for
  [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md).

- intervention, comparator:

  The strategies compared; by default the model's comparator and the
  first other strategy.

## Value

A list of class `pex_dcea_psa` with `samples` (each sample's
`net_health`, `welfare_atkinson`, `welfare_kolm`, `sii_reduction` and
`quadrant`), `summary` (the mean and 2.5% and 97.5% quantiles of each
measure) and `quadrants` (the share of samples in each quadrant).

## See also

[`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md),
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)

## Examples

``` r
m <- pex_example("hiv")
psa <- pex_run_psa(m, n_sim = 200)
pex_dcea_psa(psa, patients = 1000)$quadrants
#>                       quadrant share
#> 1 Less health, more inequality 0.005
#> 2 More health, more inequality 0.995
```
