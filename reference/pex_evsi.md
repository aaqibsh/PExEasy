# Expected value of sample information

Estimates the expected value of sample information (EVSI) per person:
how much a study of a given design would be worth at one
willingness-to-pay threshold, for each of several numbers of people in
it. A study learns less about its parameters than perfect information
would, so its EVSI lies between 0 and the EVPPI of those parameters,
which it approaches as the study grows. Times the population, it is the
most such a study could be worth: the first step towards choosing its
size.

## Usage

``` r
pex_evsi(
  psa,
  parameters,
  design = c("binary", "trial_binary", "normal_known", "trial_normal", "poisson",
    "gamma_known", "survival", "trial_survival"),
  n = c(10, 25, 50, 100, 250, 500, 1000),
  sd = NULL,
  wtp = NULL,
  population = 1,
  seed = psa$seed,
  se = FALSE,
  followup = NULL,
  rate = NULL,
  method = c("regression", "importance", "gaussian", "moment_matching"),
  n_datasets = 1000L,
  q = 30L,
  n_inner = 1000L
)
```

## Arguments

- psa:

  A `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- parameters:

  Names of the parameters the study informs: two for `"trial_binary"`
  and `"trial_normal"`, one for the other designs given by name, and one
  or more for a design of one's own.

- design:

  The study: `"binary"`, `"trial_binary"`, `"normal_known"`,
  `"trial_normal"`, `"poisson"`, `"gamma_known"`, `"survival"` or
  `"trial_survival"`, or a function of `inputs` and `n` for a study of
  one's own design (see Details).

- n:

  Numbers of people in the study (in each group for the two trials),
  whole numbers of at least 1.

- sd:

  For `"normal_known"`, `"trial_normal"` and `"gamma_known"` only: the
  standard deviation of one observation, a number above 0.

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- population:

  Number of people the decision affects, usually from
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md);
  the default 1 gives values per person.

- seed:

  Random seed of the study's data and of the draws of the standard
  errors; by default the PSA's. `NULL` continues the session's random
  numbers.

- se:

  Whether to estimate the standard error of each size's EVSI: `TRUE` or
  `FALSE`.

- followup:

  For `"poisson"`, `"survival"` and `"trial_survival"` only: the years
  each person is followed, a number above 0; 1 by default.

- rate:

  For `"trial_survival"` only: the event rate per year in the
  comparator's group, a number above 0.

- method:

  How the EVSI is estimated (item 142): `"regression"` (Strong and
  others' nonparametric regression, the default), `"importance"`
  (Menzies' importance sampling, each dataset's net benefits the PSA's
  weighted by the study's likelihood), `"gaussian"` (Jalal and
  Alarid-Escudero's Gaussian approximation, the regression read at each
  sample shrunk towards the mean) or `"moment_matching"` (Heath,
  Manolopoulou and Baio's, which runs the model again for prior draws of
  each dataset, so it needs the PSA of a cohort model from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)).
  Only the regression takes `se = TRUE` and a design of one's own; the
  Gaussian approximation takes the designs of one parameter.

- n_datasets:

  For `"importance"` only: the number of the PSA's first samples whose
  studies are simulated, a whole number of at least 1.

- q, n_inner:

  For `"moment_matching"` only: the number of datasets, spread evenly
  over the first parameter's samples, and the number of prior draws of
  every parameter run for each, whole numbers of at least 1.

## Value

A data frame with `n` (the distinct numbers of people, in increasing
order), `evsi` (per person times `population`) and, with `se = TRUE`,
`se` (its standard error, times `population`), with attributes `wtp`,
`evpi` and `evppi` (the EVPI and the EVPPI of `parameters` together, at
the same threshold, times `population`), `population`, `design`,
`parameters`, `sd` (`NULL` for the designs without one), `followup`
(`NULL` but for the designs with one), `rate` (`NULL` but for
`"trial_survival"`) and `seed`.

## Details

The EVSI is estimated from the PSA alone, with no new runs of the model,
by the regression of Strong et al. (2015), the default of the voi
package's `evsi()`. For each PSA sample, the study's data are simulated
from the sample's parameter values and summed up in a statistic that
holds all their information; each strategy's incremental net benefit
against the comparator is regressed on the statistic as in
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) (on
two statistics as on a group of two parameters); and the EVSI is the
mean of the largest fitted net benefit (the comparator's being 0) minus
the largest mean net benefit. The designs are voi's built-in studies:

- `"binary"`: `n` people, each with an event of probability `p` (one
  parameter whose PSA values are between 0 and 1); the statistic is the
  number with the event, binomial with size `n` and probability `p`.

- `"trial_binary"`: two groups of `n` people, with probabilities `p1`
  and `p2` (two such parameters); the statistics are the numbers with
  the event in each group. The regression on both needs five distinct
  values of each, which a small study of a rare event may not give: when
  the count with fewer values (the first group's on a tie) takes fewer
  than five, the net benefit is regressed on the other count separately
  for each of its values.

- `"normal_known"`: `n` observations, each normal with mean `theta` (one
  parameter) and standard deviation `sd`; the statistic is their mean,
  normal with mean `theta` and standard deviation `sd / sqrt(n)`.

- `"trial_normal"`: two groups of `n` observations, normal with means
  `theta1` and `theta2` (two parameters) and the same standard deviation
  `sd`; the statistics are the two means, regressed on as on a group of
  two parameters (D247).

- `"poisson"`: events at a rate `lambda` per year (one parameter whose
  PSA values are at least 0) among `n` people followed for `followup`
  years each; the statistic is the number of events, Poisson with mean
  `n * followup * lambda`: a study of a rate over person-years, such as
  of exacerbations or of an event rare enough that few people leave the
  study by having it (D247).

- `"gamma_known"`: `n` observations, each gamma with mean `theta` (one
  parameter whose PSA values are above 0) and standard deviation `sd`,
  such as costs; the statistic is their mean, gamma with shape
  `n * theta^2 / sd^2` and rate `n * theta / sd^2` (D247).

- `"survival"`: the time to an event of `n` people followed for
  `followup` years each, at a constant rate `lambda` per year (one
  parameter whose PSA values are above 0); the statistic is the
  estimated log rate, normal with mean `log(lambda)` and variance
  `1 / d`, where `d = n * (1 - exp(-lambda * followup))` is the number
  of events expected (the large-sample distribution of the exponential
  model's estimate) (D296).

- `"trial_survival"`: a trial of two groups of `n` people followed for
  `followup` years, the comparator's group with an event rate `rate` per
  year and the other with a hazard ratio `hr` against it (one parameter
  whose PSA values are above 0); the statistic is the estimated log
  hazard ratio, normal with mean `log(hr)` and variance
  `1 / d0 + 1 / d1`, with `d0` and `d1` the events expected in each
  group (D296). Both survival designs need some events in each group:
  with fewer than about ten expected, the normal approximation is rough.

The statistics come from uniform random numbers by inverse CDF,
`qbinom(u, n, p)`, `theta + sd / sqrt(n) * qnorm(u)`,
[`qpois()`](https://rdrr.io/r/stats/Poisson.html) and
[`qgamma()`](https://rdrr.io/r/stats/GammaDist.html), with the same
uniforms for every `n`, so that the EVSI changes smoothly with the size.
The uniforms follow the PSA's own: after `set.seed(seed)`, as many are
skipped as the PSA has samples times parameters, plus those that drew
the rows of its sets of samples, so the study's data are independent of
the parameters' values, and the session's random number state is
restored afterwards. With `seed = NULL` they continue the session's
random numbers instead. Samples drawn in R and made a PSA by
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) may have
taken more uniforms (two per draw of
[`stats::rnorm()`](https://rdrr.io/r/stats/Normal.html), for one): the
study's data are then independent of them only with a seed other than
theirs.

As for the EVPPI, the estimates vary with the samples and tend to be too
high, most when few samples change the best strategy or a small study of
a rare event gives counts with few values: an estimate can then be far
too high, fall as the study grows or exceed the EVPPI, which true values
cannot. Use more samples until the EVSI rises with the size of the study
and stays below the EVPPI. With 5,000 samples of `pex_example("thr")`
(seed 12345) at 2,200 per QALY, a binary study of 25 people of
`omrPTHR`, a risk of 2% on average, gives 1.12 per person; three PSAs of
50,000 give 0.03 to 0.21.

With `se = TRUE`, each size's EVSI has a standard error, as voi's
`evsi(se = TRUE)` gives for its regressions by mgcv: 1,000 draws of each
strategy's regression coefficients from their approximate posterior, as
for the EVPPI (see
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)), each
giving an EVSI; the standard error is their standard deviation. A
trial's fits for each value of one count share one residual variance, as
one model would. It shows how precisely the samples determine the
regression, not the estimates' bias: in the example above, the study of
25 people gives 1.12 with a standard error of 0.46. The draws of each
size start again from the same point of the seeded random numbers, past
the study's uniforms.

A study of one's own design (item 233) is a function of `inputs`, a data
frame of the PSA's samples of every parameter (a row per sample), and
`n`, the people in the study, that simulates the study's data for each
sample and returns their summary: a number per sample, or a matrix of
two columns, such as the events in each group of a trial. Its EVSI is
then estimated by the regression of the net benefits on that summary, as
for the designs above. The function draws its own random numbers, which
start at the same point for every size with a `seed`, so that the EVSI
changes smoothly with the size; only the regression method takes it.

## References

Strong M, Oakley JE, Brennan A, Breeze P. Estimating the expected value
of sample information using the probabilistic sensitivity analysis
sample: a fast, nonparametric regression-based method. Med Decis Making.
2015;35(5):570-583.
[doi:10.1177/0272989X15575286](https://doi.org/10.1177/0272989X15575286)

## See also

[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md),
[`pex_plot_evsi()`](https://pexeasy.ipen.page/reference/pex_plots.md);
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) and
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
take the result with the PSA it was estimated from.

## Examples

``` r
psa <- pex_run_psa(pex_example("thr"), n_sim = 2000, seed = 1)
# A study of the utility after a successful operation, near the ICER,
# where the decision is uncertain
ev <- pex_evsi(psa, "u_successP", "normal_known", sd = 0.2, wtp = 2200)
ev
#>      n     evsi
#> 1   10 1.114215
#> 2   25 2.286609
#> 3   50 3.159130
#> 4  100 3.876751
#> 5  250 4.518327
#> 6  500 4.795339
#> 7 1000 4.956717
pex_plot_evsi(ev, currency = "GBP")
```
