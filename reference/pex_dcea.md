# Distributional cost-effectiveness analysis

Shares each strategy's net health benefit over the comparator among
groups of the population, from the worst off to the best off, and gives
its effect on health inequality and on social welfare: an aggregate
distributional cost-effectiveness analysis (Asaria et al. 2016; Love-Koh
et al. 2019).

## Usage

``` r
pex_dcea(
  model,
  groups = pex_dcea_england(),
  intervention = NULL,
  comparator = NULL,
  patients = NULL,
  threshold = NULL,
  aversion = 10.95,
  kolm = 0.15,
  use_subgroups = FALSE
)
```

## Arguments

- model:

  A `pex_model` with two or more strategies.

- groups:

  A data frame of the groups, one row each from the worst off to the
  best off: `group` (their names), `population` (numbers of people),
  `health` (lifetime health, such as quality-adjusted life expectancy at
  birth), `patients` (their shares of the patients treated) and
  `opportunity_cost` (their shares of the health lost elsewhere); shares
  in any units, scaled to add up to 1.
  [`pex_dcea_england()`](https://pexeasy.ipen.page/reference/pex_dcea_england.md)
  by default.

- intervention, comparator:

  The strategies compared: by default the model's comparator and every
  other strategy.

- patients:

  The number of patients treated: by default the analysis settings'
  number of people a year (`population_people`).

- threshold:

  The cost of a QALY lost elsewhere in the health system: by default the
  model's willingness to pay.

- aversion, kolm:

  The inequality aversion of the Atkinson and of the Kolm index, numbers
  from 0 up (0 for no concern for inequality).

- use_subgroups:

  Whether each group's patients have the results of the model's subgroup
  of the same name.

## Value

An object of class `pex_dcea`: a list with `groups` (for each strategy
and group: its `share_patients` and `share_cost`, the incremental
`inc_cost` and `inc_qaly` per patient, `qalys_gained`, `qalys_lost`,
`net_health`, `per_100k` (net health benefit per 100,000 people) and
`health_after`), `inequality` (for each strategy and measure: `before`,
`after` and `change`), `summary` (for each strategy: the total
incremental `cost`, `qalys_gained`, `qalys_lost`, `net_health`,
`welfare_atkinson` and `welfare_kolm` (net health benefits weighted for
equity), `sii_reduction` (the fall in the slope index of inequality),
`quadrant` on the equity-efficiency impact plane and `aversion_switch`,
the Atkinson aversion from 0 to 50 at which the welfare change turns
sign, NA if it does not) and `settings`.

## Details

The patients treated gain the strategy's incremental QALYs, shared among
the groups by `patients`. Its incremental costs displace other care,
which would have given `cost / threshold` QALYs, shared among the groups
by `opportunity_cost`. A group's net health benefit is its QALYs gained
less its QALYs lost, and its lifetime health after the decision is its
`health` plus its net health benefit per person. With
`use_subgroups = TRUE`, the patients of each group have the costs and
QALYs of the model's subgroup of the same name; otherwise those of the
base case.

Inequality in lifetime health is measured before and after the decision
by the gap between the last and the first group, the slope index of
inequality (the difference in health from the bottom to the top of the
population ranked by the groups, in the order of their rows), the
Atkinson index (relative, with inequality aversion `aversion`) and the
Kolm index (absolute, with aversion `kolm`). Each index gives the
equally distributed equivalent health: the health that, if everyone had
it, would be as good as the unequal distribution. Its change times the
population is the net health benefit weighted for equity. The defaults,
10.95 and 0.15, are those of the general public in England (Robson et
al. 2017); with England's inequality, the Atkinson index then weighs a
QALY to the most deprived fifth about six times one to the least
deprived.

## References

Asaria M, Griffin S, Cookson R (2016). Distributional cost-effectiveness
analysis: a tutorial. Medical Decision Making 36(1), 8-19.
[doi:10.1177/0272989X15583266](https://doi.org/10.1177/0272989X15583266)

Love-Koh J, Cookson R, Gutacker N, Patton T, Griffin S (2019). Aggregate
distributional cost-effectiveness analysis of health technologies. Value
in Health 22(5), 518-526.
[doi:10.1016/j.jval.2019.03.006](https://doi.org/10.1016/j.jval.2019.03.006)

Robson M, Asaria M, Cookson R, Tsuchiya A, Ali S (2017). Eliciting the
level of health inequality aversion in England. Health Economics 26(10),
1328-1334. [doi:10.1002/hec.3430](https://doi.org/10.1002/hec.3430)

## See also

[`pex_dcea_england()`](https://pexeasy.ipen.page/reference/pex_dcea_england.md),
[`pex_plot_dcea()`](https://pexeasy.ipen.page/reference/pex_plot_dcea.md)

## Examples

``` r
d <- pex_dcea(pex_example("hiv"), patients = 1000)
d
#> Distributional cost-effectiveness analysis: 1,000 patients treated; a QALY lost elsewhere for every GBP 20,000 spent; inequality aversion 10.95 (Atkinson) and 0.15 (Kolm).
#> 
#> Combination versus Monotherapy: more health, more inequality.
#>   Net health benefit 649.3 QALYs (946.2 gained by the patients, 296.9 lost elsewhere); weighted for equity 621.4 (Atkinson) and 612.5 (Kolm).
#>                   Group QALYs gained QALYs lost   Net Per 100,000
#>   IMD 1 (most deprived)        189.2      78.27 111.0      0.9908
#>                   IMD 2        189.2      65.11 124.1      1.1080
#>                   IMD 3        189.2      64.73 124.5      1.1120
#>                   IMD 4        189.2      47.59 141.6      1.2650
#>  IMD 5 (least deprived)        189.2      41.21 148.0      1.3220
pex_plot_dcea(d)
```
