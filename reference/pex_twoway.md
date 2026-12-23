# Two-way sensitivity analysis

Runs the model over a grid of values of two parameters, every other
input at its base-case value, and finds the strategy with the highest
net monetary benefit at each point: a map of where each strategy is the
best choice. With two strategies, its edge is where the intervention's
incremental net monetary benefit is 0 (a two-way threshold).

## Usage

``` r
pex_twoway(model, x, y, wtp = NULL, x_range = NULL, y_range = NULL, n = 31L)
```

## Arguments

- model:

  A `pex_model`.

- x, y:

  Names of the two parameters (on the horizontal and the vertical axis
  of
  [`pex_plot_twoway()`](https://pexeasy.ipen.page/reference/pex_plots.md)).

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- x_range, y_range:

  Lowest and highest value of each parameter; by default its DSA low and
  high values.

- n:

  Number of values of each parameter, from 3 to 101.

## Value

An object of class `pex_twoway`: a list with the `model`, `x`, `y`,
`wtp`, `x_values` and `y_values` (the `n` values of each), `grid` (a
data frame with `x`, `y` and `optimal`, the strategy with the highest
net benefit, for the `n`^2 combinations, `x` varying fastest), `cost`
and `qaly` (matrices of combinations x strategies) and `base` (a list
with the base-case values `x` and `y` and the `optimal` strategy there).

## Details

The model is run at the `n` x `n` combinations of `n` evenly spaced
values of the two parameters, together as vectors (in chunks of 5,000
runs), and at the base case. Ties go to the strategy listed first, as in
the PSA.

## See also

[`pex_plot_twoway()`](https://pexeasy.ipen.page/reference/pex_plots.md),
[`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)

## Examples

``` r
tw <- pex_twoway(pex_example("hiv"), "c_lami", "rr_comb",
                 x_range = c(0, 10000), n = 21)
tw
#> Two-way sensitivity analysis of c_lami and rr_comb
#> 
#> At GBP 20,000 per QALY, Combination is optimal in the base case (c_lami = 2,086.5, rr_comb = 0.509). Over the grid (c_lami from 0 to 10,000 and rr_comb from 0.364951 to 0.709905, 21 values each), the optimal strategy is Combination at 83% and Monotherapy at 17% of the combinations.
```
