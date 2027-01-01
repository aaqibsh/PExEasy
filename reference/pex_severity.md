# Severity of the condition: the QALY shortfall and NICE's QALY weight

`pex_severity()` gives how many of the general population's expected
QALYs the people with the condition lose under current care (the
comparator), as an absolute and a proportional QALY shortfall, the
weight that NICE gives their QALYs for that severity, and each
strategy's results against current care with its QALYs weighted.
`pex_general_qalys()` works out the general population's expected QALYs
from a country's life table and utilities by age.

## Usage

``` r
pex_severity(
  results,
  general_qalys = NULL,
  comparator = NULL,
  wtp = NULL,
  weights = NULL
)

pex_general_qalys(
  country,
  age,
  utility,
  male_share = 0.5,
  discount = 0.035,
  timing = c("start", "middle", "end")
)
```

## Arguments

- results:

  A base case from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

- general_qalys:

  The general population's expected QALYs, discounted as the model's;
  defaults to the model's analysis setting `general_qalys` (see
  [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)).

- comparator:

  The strategy of current care; defaults to the model setting (or the
  first strategy).

- wtp:

  Willingness to pay per QALY of the INMB; defaults to the model
  setting.

- weights:

  `NULL` for NICE's weights, an agency of
  [`pex_severity_weights()`](https://pexeasy.ipen.page/reference/pex_severity_weights.md)
  (`"netherlands"`, `"norway"`; its threshold then becomes the default
  `wtp`), or a data frame of other weights with columns `weight`,
  `proportional` and `absolute`: each row's weight applies from that
  proportional or that absolute shortfall on (`NA` for a shortfall that
  does not count), the highest weight that applies is used, and the
  weight is 1 when none applies.

- country, age, male_share:

  The general population: a country's name or code, as for
  [`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md),
  the age at the start (a whole number from 0 to 100) and the share of
  men at that age.

- utility:

  The general population's utility by age: the name of a source of
  [`pex_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)
  (`"uk_5l"`, `"uk_3l"` or `"ara_brazier"`, by sex), one number for
  every age, or a data frame with a column `age` and either a column
  `utility` or columns `male` and `female`. Each row's utility holds
  from its age to the next row's, and the last row's for every later
  age; the first row must be at or below `age`.

- discount:

  Annual discount rate, e.g. `0.035` for 3.5%.

- timing:

  When each year's QALYs are discounted: at its `"start"` (the first
  year is not discounted), `"middle"` or `"end"`, as the model's setting
  `discount_timing`.

## Value

`pex_severity()`: a list of class `pex_severity` with `general_qalys`,
`comparator`, `comparator_qalys` (the QALYs of current care), `absolute`
and `proportional` (the shortfalls), `weight`, `weights` (the cut-offs
used), `wtp`, `currency` and `comparison`, a data frame with a row for
each other strategy and columns `strategy`, `inc_cost`, `inc_qaly`,
`weighted_inc_qaly`, `icer`, `weighted_icer` (`NA` unless costs and
QALYs move in the same direction, as in
[`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md)),
`inmb` and `weighted_inmb`. `pex_general_qalys()`: the expected QALYs
per person, a number.

## Details

The absolute shortfall is the expected QALYs of the general population
of the same age and sex over the rest of their lives less the QALYs of
current care; the proportional shortfall is the absolute shortfall over
the general population's QALYs. Both use discounted QALYs: give the
general population's QALYs discounted as the model's (NICE: 3.5% a
year), and run the model over a lifetime, so that its QALYs are those of
the rest of the people's lives.

NICE's manual (2022) weights the QALYs by 1.2 when the proportional
shortfall is at least 0.85 or the absolute at least 12, and by 1.7 when
the proportional shortfall is at least 0.95 or the absolute at least 18.
The higher weight applies when the two point to different weights, and a
shortfall on a cut-off takes the higher weight. `weights` gives other
cut-offs. The weight multiplies the QALYs each strategy gains (or loses)
against current care: the weighted ICER is its incremental cost over its
weighted incremental QALYs, and the weighted INMB uses the weighted
QALYs. The weight comes from the base case only. Since December 2026
NICE asks for every utility of the shortfall, the general population's
included, from the UK's EQ-5D-5L value set of 2026 (manual, section
6.2.17): the general population's from
`pex_general_qalys(utility = "uk_5l")`, and the model's from
[`pex_eq5d()`](https://pexeasy.ipen.page/reference/pex_eq5d.md)'s
`"uk_5l"`.

`pex_general_qalys()` follows men and women from `age` with the
country's life table of 2023
([`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md);
the probability of death at 100 holds for every later age, up to 150):
the years each lives in each year of age (the mean of the shares alive
at its start and at its end) times the utility of that age, discounted
at `discount` a year at the start, middle or end of each year, summed,
and weighted by the shares of men and women at `age`. NICE's Decision
Support Unit gives the data it advises for England (Technical Support
Document 23 and its calculator), with which the result can differ
slightly.

## See also

[`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md),
[`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md)

## Examples

``` r
res <- pex_run(pex_example("hiv"))
sev <- pex_severity(res, general_qalys = 20)
sev
#> Severity of the condition: the QALY shortfall under Monotherapy
#>  Measure                                  Value 
#>  Expected QALYs of the general population 20.000
#>  QALYs under current care (Monotherapy)   7.991 
#>  Absolute QALY shortfall                  12.009
#>  Proportional QALY shortfall              0.600 
#>  QALY weight                              1.2   
#> 
#> Compared with Monotherapy, the QALYs weighted by 1.2 (threshold GBP 20,000 per QALY)
#>  Strategy    Inc. cost Inc. QALYs Weighted inc. QALYs ICER  Weighted ICER
#>  Combination 5,938     0.946      1.135               6,276 5,230        
#>  Weighted INMB
#>  16,770       
sev$weight
#> [1] 1.2
# Made-up utilities by age, for the example
norms <- data.frame(age = c(18, 25, 35, 45, 55, 65, 75),
                    utility = c(0.93, 0.92, 0.90, 0.87, 0.84, 0.81, 0.76))
pex_general_qalys("GBR", age = 60, utility = norms)
#> [1] 12.87745
```
