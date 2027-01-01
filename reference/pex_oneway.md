# The optimal strategy over each parameter's range

Runs the model at values across the range of each of one or more
parameters, one parameter at a time and every other input at its
base-case value, and finds the strategy with the highest net monetary
benefit at each value and the values at which it changes. Where
[`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
follows one strategy against the comparator, this follows every strategy
at once.

## Usage

``` r
pex_oneway(model, parameters = NULL, wtp = NULL, ranges = NULL, n = 50L)
```

## Arguments

- model:

  A `pex_model`.

- parameters:

  Names of the parameters; by default every parameter with DSA low and
  high values.

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- ranges:

  Lowest and highest value of each parameter: a list of pairs named by
  parameter (a parameter left out takes its DSA low and high values) or,
  for one parameter, one pair. By default the DSA low and high values.

- n:

  Number of values of each parameter, at least 3.

## Value

An object of class `pex_oneway`: a list with the `model`, `wtp`,
`parameters` (a data frame with `parameter`, `low`, `high` and the
`base` value), `curve` (a data frame with `parameter`, `value`,
`strategy`, `cost`, `qaly`, `nmb`, the net monetary benefit, and
`optimal`, whether the strategy has the highest net benefit, at the `n`
values of each parameter), `changes` (a data frame with `parameter`,
`value`, `from` and `to`: where the optimal strategy changes), `regions`
(a data frame with `parameter`, `from`, `to` and `optimal`: the parts of
each range between changes and the optimal strategy in each) and `base`
(a list with each strategy's `nmb` in the base case and the `optimal`
strategy there).

## Details

The model is run at `n` evenly spaced values of each parameter, together
as vectors (in chunks of 5,000 runs), and at the base case. Ties go to
the strategy listed first, as in the PSA. Where the optimal strategy
differs between two neighbouring values, the value at which the two
strategies' net monetary benefits are equal is found with
[`stats::uniroot()`](https://rdrr.io/r/stats/uniroot.html) to 1e-14 of
the range. A strategy that is optimal only between two neighbouring
values is missed; a larger `n` finds it.

In a patient-level simulation, each value is a run of the simulation
with the same patients and random numbers as the base case, so the
values where the optimal strategy changes are those of the simulated
patients; the search stops at 1e-6 of the range, as each of its steps is
a run. A simulation runs `n` times for each parameter, once for the base
case and about 15 times for each change, so give a slow simulation a
smaller `n`.

## See also

[`pex_plot_oneway()`](https://pexeasy.ipen.page/reference/pex_plots.md),
[`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md),
[`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)

## Examples

``` r
ow <- pex_oneway(pex_example("sick_sicker"), n = 21)
ow
#> Optimal strategy over each parameter's range
#> 
#> At USD 100,000 per QALY, B is optimal in the base case. The optimal strategy changes over the range of 1 of the 15 parameters: c_trtA.
#> As r_HD goes from 0.00196118 to 0.00203959, the optimal strategy is B throughout.
#> As r_HS1 goes from 0.101182 to 0.208276, the optimal strategy is B throughout.
#> As r_S1H goes from 0.381638 to 0.634105, the optimal strategy is B throughout.
#> As r_S1S2 goes from 0.083676 to 0.128708, the optimal strategy is B throughout.
#> As hr_S1 goes from 2.94177 to 3.05938, the optimal strategy is B throughout.
#> As hr_S2 goes from 9.61559 to 10.3998, the optimal strategy is B throughout.
#> As hr_S1S2_trtB goes from 0.576935 to 0.623987, the optimal strategy is B throughout.
#> As c_H goes from 1,627.28 to 2,410.58, the optimal strategy is B throughout.
#> As c_S1 goes from 3,433.6 to 4,609, the optimal strategy is B throughout.
#> As c_S2 goes from 13,103.9 to 17,022.3, the optimal strategy is B throughout.
#> As c_trtA goes from 9,413.87 to 14,895.2, the optimal strategy is AB up to 9,559.19 and B from 9,559.19.
#> As c_trtB goes from 10,401.5 to 15,883.8, the optimal strategy is B throughout.
#> As u_S1 goes from 0.709816 to 0.788159, the optimal strategy is B throughout.
#> As u_S2 goes from 0.441246 to 0.558754, the optimal strategy is B throughout.
#> As u_trtA goes from 0.904185 to 0.981493, the optimal strategy is B throughout.
pex_plot_oneway(ow)

pex_plot_oneway(ow, "u_trtA")
```
