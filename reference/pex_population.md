# Number of people a decision affects

The number of people who would receive the chosen strategy while the
decision applies, with later years discounted, to turn per-person values
of information into population values (Rothery et al. 2020, equation
15): \$\$\sum\_{k=1}^{years} \frac{n_k}{(1 + discount)^{k - 1}}\$\$
where \\n_k\\ is the number of people treated in year k (`per_year`).
People treated in the first year are not discounted, as costs and
effects in the first cycle of a model that discounts from the start of
each cycle. The voi package's `pop_voi()` and `enbs()` discount
continuously instead,
`per_year * (1 - exp(-discount * years)) / discount` for the same number
each year: about 2% fewer people over 10 years at 3.5% (388,124 rather
than 395,954 for 46,000 a year). Give that number as the population to
reproduce their results.

## Usage

``` r
pex_population(per_year, years, discount = 0.035)
```

## Arguments

- per_year:

  Number of people who would be treated each year: one number, or one
  per year (to allow for a growing uptake, for example).

- years:

  Number of years the decision applies (often 10 to 20), a whole number
  from 1 to 1,000.

- discount:

  Discount rate per year, e.g. `0.035` for 3.5%.

## Value

One number.

## References

Rothery C, Strong M, Koffijberg HE, et al. Value of information
analytical methods: report 2 of the ISPOR Value of Information Analysis
Emerging Good Practices Task Force. Value Health. 2020;23(3):277-286.
[doi:10.1016/j.jval.2020.01.004](https://doi.org/10.1016/j.jval.2020.01.004)

## See also

[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)

## Examples

``` r
pex_population(1000, years = 10, discount = 0.035)
#> [1] 8607.687
pex_population(c(500, 800, 1000, 1000, 1000), years = 5)
#> [1] 3979.842
```
