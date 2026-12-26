# Drug cost from dosing

The cost of a drug per administration and per cycle from its dosing
(D274): a dose per kilogram of weight, per square metre of body surface
area or flat, given to patients whose sizes follow a normal
distribution, with the drug's vial sizes and prices. Without vial
sharing each patient's dose is made up of the cheapest vials that hold
it and the rest is wasted; with sharing only the milligrams given are
paid for, at the cheapest price per milligram. The expected cost is
averaged over the patients' sizes (the distribution method, which NICE
prefers to the dose of the mean patient). Relative dose intensity scales
the milligrams given.

## Usage

``` r
pex_drug_cost(
  dose,
  per = c("kg", "m2", "flat"),
  size_mean = NA,
  size_sd = 0,
  vial_mg,
  vial_price,
  sharing = FALSE,
  intensity = 1,
  per_cycle = 1,
  admin_cost = 0
)
```

## Arguments

- dose:

  The dose per kilogram, per square metre or flat, in milligrams.

- per:

  `"kg"`, `"m2"` or `"flat"`.

- size_mean, size_sd:

  The mean and standard deviation of the patients' weight (kg) or body
  surface area (m2); not used for a flat dose.

- vial_mg, vial_price:

  The vial sizes in milligrams and their prices.

- sharing:

  `TRUE` when vials are shared, so that nothing is wasted.

- intensity:

  The relative dose intensity, the share of the planned dose given on
  average.

- per_cycle:

  Administrations per cycle, such as `cycle_weeks / 3` for every three
  weeks.

- admin_cost:

  The cost of each administration.

## Value

A list with `cost_per_administration` (drug and administration),
`cost_per_cycle`, `mg_given` and `mg_wasted` (mean per administration),
`vials` (mean vials of each size per administration) and `method`.

## Details

A stopping rule or a course of a few cycles is written in the model's
formula, such as `ifelse(time < 2, c_drug, 0)`.

## References

NICE health technology evaluations manual (2022), section 4.4.

## See also

[`pex_set_distribution()`](https://pexeasy.ipen.page/reference/pex_set_distribution.md),
[`pex_inflate()`](https://pexeasy.ipen.page/reference/pex_inflate.md)

## Examples

``` r
# 3 mg/kg every three weeks, monthly cycles, 50 mg and 200 mg vials
pex_drug_cost(3, "kg", size_mean = 75, size_sd = 15, vial_mg = c(50, 200),
              vial_price = c(400, 1500), per_cycle = (365.25 / 12 / 7) / 3)
#> $cost_per_administration
#> [1] 1904.5
#> 
#> $cost_per_cycle
#> [1] 2760.391
#> 
#> $mg_given
#> [1] 225
#> 
#> $mg_wasted
#> [1] 25
#> 
#> $vials
#>    50   200 
#> 1.180 0.955 
#> 
#> $method
#> [1] "cheapest vials, the rest wasted"
#> 
```
