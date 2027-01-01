# The general population's expected survival

The survival and hazard over time of a group of the general population
of a country, from its life table
([`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)),
starting at an age with a share of men (item 160): the curve that fitted
and extrapolated curves are compared with (NICE DSU TSD 21), and that
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) of fitted
curves draws with `general =`.

## Usage

``` r
pex_general_survival(
  country,
  age,
  times = seq(0, 50, by = 0.5),
  male_share = 0.5
)
```

## Arguments

- country:

  A country's name or three-letter code, as in
  [`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md).

- age:

  The group's age at time 0, a whole number from 0 to 100.

- times:

  Times since the start, in years.

- male_share:

  The share of men at the start, from 0 to 1.

## Value

A data frame with `time` (years), `survival` and `hazard` (per year),
with attributes `country`, `age` and `male_share`.

## Details

Each sex's yearly probability of death q at each age gives a constant
hazard -log(1 - q) through that year of age, the last age's (100) for
ever after; the group's survival is the mean of the men's and the
women's, weighted by their shares at the start, and its hazard theirs
weighted by those still alive.

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
(its [`plot()`](https://rdrr.io/r/graphics/plot.default.html)),
[`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)

## Examples

``` r
g <- pex_general_survival("GBR", age = 60, times = 0:5)
g
#>   time  survival      hazard
#> 1    0 1.0000000 0.006476373
#> 2    1 0.9935455 0.007015772
#> 3    2 0.9866007 0.008037991
#> 4    3 0.9787034 0.008337640
#> 5    4 0.9705789 0.009048373
#> 6    5 0.9618382 0.009906487
fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                         distributions = "weibull")
plot(fits, max_time = 30, general = pex_general_survival("GBR", 55))
```
