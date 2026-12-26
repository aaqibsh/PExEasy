# Market uptake of a new technology

The share of the market that a new technology takes in each year (D268),
rising from `start` to `peak` over `years_to_peak` years and staying
there: in a straight line, along an S-shaped curve (slow, then fast,
then slow: \\start + (peak - start) (1 - \cos(\pi t / T)) / 2\\ in year
\\t\\ for \\T\\ years to the peak), or at the peak from year 1. For
[`pex_set_budget()`](https://pexeasy.ipen.page/reference/pex_set_budget.md)'s
`uptake`.

## Usage

``` r
pex_uptake(years, peak, years_to_peak = years, shape = "s", start = 0)
```

## Arguments

- years:

  The number of years.

- peak:

  The share at the peak, from 0 to 1.

- years_to_peak:

  The years taken to reach the peak.

- shape:

  `"s"`, `"linear"` or `"constant"`.

- start:

  The share before year 1, from 0 to 1.

## Value

A numeric vector of the shares in each year.

## See also

[`pex_set_budget()`](https://pexeasy.ipen.page/reference/pex_set_budget.md),
[`pex_eligible()`](https://pexeasy.ipen.page/reference/pex_eligible.md)

## Examples

``` r
pex_uptake(5, peak = 0.6, years_to_peak = 4)
#> [1] 0.08786797 0.30000000 0.51213203 0.60000000 0.60000000
pex_uptake(5, peak = 0.6, years_to_peak = 4, shape = "linear")
#> [1] 0.15 0.30 0.45 0.60 0.60
```
