# Expected value of partial perfect information

Estimates, for each parameter or group of parameters, the expected value
of partial perfect information (EVPPI) per person: how much removing the
uncertainty in that parameter alone, or in the parameters of the group
together, would be worth at one willingness-to-pay threshold. It shows
which parameters most deserve further research; a group answers what a
study that measures several parameters at once would be worth, which the
EVPPIs of its parameters do not (they do not add up). The EVPI (all
parameters at once) is the most any parameter or group can be worth.

## Usage

``` r
pex_evppi(
  psa,
  wtp = NULL,
  parameters = NULL,
  population = 1,
  seed = psa$seed,
  se = FALSE,
  method = c("regression", "linear", "binning", "mars", "bart", "inla"),
  bins = NULL
)
```

## Arguments

- psa:

  A `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- parameters:

  Names of the parameters, one EVPPI each; or a list whose elements are
  a parameter's name or the names of a group of parameters, labelled by
  the list's names (an unnamed group by its parameters joined with " +
  "). By default every parameter with a distribution, then every usable
  group of the model's `parameter_groups` that the PSA has enough
  samples for.

- population:

  Number of people the decision affects, usually from
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md);
  the default 1 gives values per person.

- seed:

  Random seed of the draws of the standard errors; by default the PSA's.
  `NULL` continues the session's random numbers.

- se:

  Whether to estimate the standard error of each EVPPI: `TRUE` or
  `FALSE`.

- method:

  `"regression"` (the default, above), `"linear"`, a linear regression
  of the incremental net benefit on the parameters of each group, fast
  but blind to curvature and interactions, `"binning"`, for single
  parameters, Strong and Oakley's (2013) estimate: the samples sorted by
  the parameter and cut into `bins` groups of equal size, each group's
  mean net benefit taking the place of the regression's fitted values
  (items 171), or one of three other regressions (item 148): `"mars"`,
  multivariate adaptive regression splines (Friedman 1991), with hinge
  functions of the parameters and their pairwise products chosen by
  generalised cross-validation; `"bart"`, Bayesian additive regression
  trees (Chipman, George and McCulloch 2010), the posterior mean of a
  sum of 50 trees after 250 draws of burn-in and 500 kept, from the
  first 3,000 samples, its draws from `seed`; and `"inla"`, the
  INLA-SPDE approach of Heath, Manolopoulou and Baio (2016), suited to
  large groups: the parameters projected onto two dimensions by
  principal fitted components, then a Gaussian random field of Matern
  smoothness fitted as an SPDE on a grid, with its hyperparameters at
  their highest marginal likelihood. None of these gives standard
  errors.

- bins:

  For `method = "binning"`, the number of groups; by default the square
  root of the number of samples, rounded.

  A name in `parameters` can also be a calculation that does not change
  over the cycles, such as a relative effect built from several
  parameters: its value in each sample is computed from the sample's
  parameters, and its EVPPI is the value of learning it, whatever the
  parameters behind it (item 173).

## Value

A data frame with `parameter` (the parameter or the group's label),
`description` (a group's parameters), `n_parameters`, `evppi` (per
person times `population`) and, with `se = TRUE`, `se` (its standard
error, times `population`; `NA` for a group of five or more), the
largest EVPPI first, with attributes `wtp`, `evpi` (the EVPI at the same
threshold, times `population`) and `population`.

## Details

The estimates use the PSA samples only, with the regression method of
Strong, Oakley and Brennan (2014): each strategy's incremental net
benefit against the comparator is regressed on the parameter, and the
fitted values estimate the expected net benefit given the parameter. The
EVPPI is the mean of the best fitted value minus the best mean. The
regression is a penalized cubic regression spline with 10 knots at
evenly spaced distinct values of the parameter, or a straight line,
whichever has the lower generalized cross-validation score. The score
has a factor of 1.4 on the degrees of freedom so the fit does not follow
noise; the spline is the one of
`mgcv::gam(y ~ s(x, bs = "cr"), method = "GCV.Cp", gamma = 1.4)` with
the same knots. A parameter spread over many orders of magnitude has its
spline built on its ranks, and one with fewer than four distinct values
(a fixed one) uses the mean at each value.

A group of two to four parameters is regressed on the tensor product of
the parameters' splines, as the voi package does: the spline of
`mgcv::gam(y ~ te(x1, x2, bs = "cr", k = 5), method = "GCV.Cp", gamma = 1.4)`,
with 5 knots per parameter (4 for four parameters) and one penalty per
parameter. It has many more coefficients, so a group needs at least 50
PSA samples for two parameters, 250 for three and 512 for four; four
parameters take a few seconds per strategy. Parameters without
uncertainty in the PSA (fixed ones) are left out of a group: they change
nothing.

A group of five or more parameters, which would need too many
coefficients, is estimated by Gaussian process regression (Strong,
Oakley and Brennan 2014), as voi's `evppi(method = "gp")` does: the
incremental net benefit is a linear function of the parameters plus a
Gaussian process with squared exponential correlations and a nugget,
each parameter rescaled to 0 to 1. The correlation lengths and the
nugget are at their posterior mode, with voi's priors, found by
Nelder-Mead on the first min(30 x parameters, 250) samples. The fit uses
the first 5,000 samples at most, as its cost grows with the cube of
their number. With 1,000 samples, a group of five takes a few seconds
per strategy and one of a dozen up to a minute, as the search for the
correlation lengths grows with the number of parameters; 5,000 samples
add about 15 seconds. With more samples, the EVPPI of such a group comes
from the first 5,000 and the EVPI (attribute `evpi`) from all of them.
Such a group needs at least 512 samples and has at most 100 parameters.

The estimates vary with the samples, most when the EVPPI comes from a
few samples in a tail of the parameter's distribution, and can then even
exceed the EVPI, which the true values cannot, or put a group below one
of its parameters: use several thousand samples. The app and
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) say
when an estimate is more than 1% above the EVPI or a group's is more
than 1% below that of one of its parameters.

With `se = TRUE`, each estimate has a standard error, as voi's
`evppi(se = TRUE)` gives for its regressions by mgcv, following Strong,
Oakley and Brennan (2014): for each strategy, 1,000 sets of the
regression's coefficients are drawn from their approximate posterior,
normal with the fitted coefficients as mean and the covariance of mgcv's
[`vcov()`](https://rdrr.io/r/stats/vcov.html) for the fit's penalties
(the residual variance times the inverse of the penalized
cross-products), independently for each strategy; each set gives fitted
values and their EVPPI, and the standard error is the standard deviation
of the 1,000 EVPPIs. It shows how precisely the samples determine the
regressions, not the estimates' tendency to be too high when few samples
change the decision, nor any doubt about the form of the regression: an
estimate can be two standard errors above the true value. A parameter
without uncertainty in the PSA has a standard error of 0, and a group of
five or more (a Gaussian process) has none (`NA`). With a seed, the
draws of each parameter or group start again from the same point of the
seeded random numbers, past the PSA's own uniforms, so that a standard
error does not depend on the other estimates and its draws do not depend
on the samples; the session's random number state is restored
afterwards. Samples drawn in R and made a PSA by
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) may have
taken more uniforms than are skipped (see its `seed`): the draws are
then independent of them only with a seed other than theirs. A standard
error itself varies by about 2% with the draws.

## References

Strong M, Oakley JE, Brennan A. Estimating multiparameter partial
expected value of perfect information from a probabilistic sensitivity
analysis sample: a nonparametric regression approach. Med Decis Making.
2014;34(3):311-326.
[doi:10.1177/0272989X13505910](https://doi.org/10.1177/0272989X13505910)

Strong M, Oakley JE. An efficient method for computing single-parameter
partial expected value of perfect information. Med Decis Making.
2013;33(6):755-766.
[doi:10.1177/0272989X12465123](https://doi.org/10.1177/0272989X12465123)

## See also

[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
[`pex_plot_evppi()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 5000, seed = 1)
pex_evppi(psa)
#>    parameter
#> 1    c_med_A
#> 2    rr_comb
#> 3       n_AA
#> 4       n_AB
#> 5       n_AC
#> 6       n_AD
#> 7       n_BB
#> 8       n_BC
#> 9       n_BD
#> 10      n_CC
#> 11      n_CD
#> 12   c_med_B
#> 13   c_med_C
#>                                                                      description
#> 1                  Medical and community costs in state A per year (1701 + 1055)
#> 2  Relative risk of progression with combination therapy (95% CI 0.365 to 0.710)
#> 3                       Annual transitions observed from A to A (of 1734 from A)
#> 4                                        Annual transitions observed from A to B
#> 5                                        Annual transitions observed from A to C
#> 6                                    Annual transitions observed from A to death
#> 7                       Annual transitions observed from B to B (of 1258 from B)
#> 8                                        Annual transitions observed from B to C
#> 9                                    Annual transitions observed from B to death
#> 10                      Annual transitions observed from C to C (of 1749 from C)
#> 11                                   Annual transitions observed from C to death
#> 12                 Medical and community costs in state B per year (1774 + 1278)
#> 13                 Medical and community costs in state C per year (6948 + 2059)
#>    n_parameters     evppi
#> 1             1 1.7973652
#> 2             1 0.2844403
#> 3             1 0.0000000
#> 4             1 0.0000000
#> 5             1 0.0000000
#> 6             1 0.0000000
#> 7             1 0.0000000
#> 8             1 0.0000000
#> 9             1 0.0000000
#> 10            1 0.0000000
#> 11            1 0.0000000
#> 12            1 0.0000000
#> 13            1 0.0000000
# A group of parameters, near the ICER, where the decision is uncertain
pex_evppi(psa, wtp = 6300,
          parameters = list("rr_comb", "c_med_A",
                            Costs = c("c_med_A", "c_med_B", "c_med_C")))
#>   parameter
#> 1     Costs
#> 2   c_med_A
#> 3   rr_comb
#>                                                                     description
#> 1                                                     c_med_A, c_med_B, c_med_C
#> 2                 Medical and community costs in state A per year (1701 + 1055)
#> 3 Relative risk of progression with combination therapy (95% CI 0.365 to 0.710)
#>   n_parameters    evppi
#> 1            3 800.6435
#> 2            1 717.4094
#> 3            1 254.9909
# With the standard errors of the estimates
pex_evppi(psa, wtp = 6300, parameters = c("rr_comb", "c_med_A"), se = TRUE)
#>   parameter
#> 1   c_med_A
#> 2   rr_comb
#>                                                                     description
#> 1                 Medical and community costs in state A per year (1701 + 1055)
#> 2 Relative risk of progression with combination therapy (95% CI 0.365 to 0.710)
#>   n_parameters    evppi       se
#> 1            1 717.4094 13.38618
#> 2            1 254.9909 18.97187
```
