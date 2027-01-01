# Two-way sensitivity analysis

Runs the model over a grid of values of two parameters, every other
input at its base-case value, and finds the strategy with the highest
net monetary benefit at each point: a map of where each strategy is the
best choice. With two strategies, its edge is where the intervention's
incremental net monetary benefit is 0 (a two-way threshold).

## Usage

``` r
pex_twoway(
  model,
  x,
  y,
  wtp = NULL,
  x_range = NULL,
  y_range = NULL,
  n = 31L,
  n_sim = 0L,
  seed = 12345L,
  sampling = c("random", "latin", "sobol", "antithetic"),
  progress = NULL
)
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

- n_sim:

  Number of samples of the other parameters at each combination, up to
  100,000; 0 (the default) keeps them at their base values.

- seed, sampling:

  Random seed and sampling of the samples, as in
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md).

- progress:

  Optional function called after each chunk of runs with the number of
  runs done and the total.

## Value

An object of class `pex_twoway`: a list with the `model`, `x`, `y`,
`wtp`, `x_values` and `y_values` (the `n` values of each), `grid` (a
data frame with `x`, `y` and `optimal`, the strategy with the highest
net benefit, for the `n`^2 combinations, `x` varying fastest), `cost`
and `qaly` (matrices of combinations x strategies; with samples, their
means), `base` (a list with the base-case values `x` and `y` and the
`optimal` strategy there), `n_sim`, and with samples `seed`, `sampling`,
`prob` (a matrix of combinations x strategies) and `base$prob`.

## Details

The model is run at the `n` x `n` combinations of `n` evenly spaced
values of the two parameters, together as vectors (in chunks of 5,000
runs), and at the base case. Ties go to the strategy listed first, as in
the PSA.

In a patient-level simulation, each combination is a run of the
simulation with the same patients and random numbers as the base case,
so the map changes only with the parameters; with other patients, the
edges between the strategies would move by their Monte Carlo error. A
simulation runs `n`^2 + 2 times (the default grid of 31 x 31: 963 runs),
so give a slow simulation a smaller `n`.

With `n_sim` samples (a two-way PSA), the parameters are drawn as in
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
once, and the same `n_sim` samples are run at every combination with `x`
and `y` set to its values, and at the base values of `x` and `y`:
`n_sim` x (`n`^2 + 1) runs. A Dirichlet group that holds `x` or `y`
gives what they leave to its other parameters, in proportion to their
draws. Parameters correlated with `x` or `y` keep their draws: they are
not drawn given its value. The optimal strategy is then the one with the
highest expected net benefit, and `prob` the share of samples in which
each strategy has the highest net benefit: its probability of being
cost-effective. Not offered for patient-level simulations.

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
# A two-way PSA: 100 samples of the other parameters at each combination
tw_psa <- pex_twoway(pex_example("hiv"), "c_lami", "rr_comb",
                     x_range = c(0, 10000), n = 11, n_sim = 100)
pex_plot_twoway(tw_psa, show = "probability")
```
