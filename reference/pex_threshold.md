# Threshold analysis of one parameter

Finds the values of one parameter at which a strategy's incremental net
monetary benefit (INMB) against the comparator is 0, with every other
input at its base-case value: the values at which the decision changes.
Where the strategy gains QALYs, an INMB of 0 is an ICER equal to the
threshold.

## Usage

``` r
pex_threshold(
  model,
  parameter,
  intervention,
  comparator = NULL,
  wtp = NULL,
  range = NULL,
  n = 50L
)
```

## Arguments

- model:

  A `pex_model`.

- parameter:

  Name of the parameter.

- intervention:

  Strategy compared with the comparator.

- comparator:

  Comparator strategy; defaults to the model setting.

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- range:

  Lowest and highest value to search; by default the parameter's DSA low
  and high values.

- n:

  Number of values at which the model is run, at least 3.

## Value

An object of class `pex_threshold`: a list with the `model`,
`parameter`, `intervention`, `comparator`, `wtp`, `range`, `base` (the
base-case `value` and `inmb`), `curve` (a data frame with `value` and
`inmb` at the `n` values), `thresholds` (the values where the INMB is 0,
sorted) and `regions` (a data frame with `from`, `to` and
`cost_effective`: the parts of the range between thresholds and whether
the INMB is positive in each).

## Details

The model is run at `n` evenly spaced values of the parameter, and every
change of sign of the INMB between two of them is refined with
[`stats::uniroot()`](https://rdrr.io/r/stats/uniroot.html) to 1e-14 of
the range. Two thresholds between the same two values (the INMB dipping
below 0 and back) are missed; the plot of
[`pex_plot_threshold()`](https://pexeasy.ipen.page/reference/pex_plots.md)
shows the curve. When the INMB is 0 at every value (the strategies do
not differ), there is no threshold.

In a patient-level simulation, each value is a run of the simulation
with the same patients and random numbers as the base case, so the INMB
changes only with the parameter and the base case's INMB is that of
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md). The
thresholds are those of the simulated patients: with other patients,
they would differ by their Monte Carlo error, which more patients
reduce. The search stops at 1e-6 of the range, as each of its steps is a
run. A simulation runs about `n` + 17 times (the values, the base case
twice and about 15 steps of the search for each threshold), so give a
slow simulation a smaller `n`.

## See also

[`pex_plot_threshold()`](https://pexeasy.ipen.page/reference/pex_plots.md),
[`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)

## Examples

``` r
th <- pex_threshold(pex_example("hiv"), "c_lami", "Combination",
                    range = c(0, 10000))
th
#> Threshold analysis of c_lami (base case 2,086.5)
#> 
#> Combination is cost-effective compared with Monotherapy (at GBP 20,000 per QALY) when c_lami is below 9,236.99 (searched from 0 to 10,000).
```
