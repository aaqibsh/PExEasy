# Curve uncertainty by resampling patients

The bootstrap of a fitted survival curve (D303): the patients are
resampled with replacement, within each group so that the groups keep
their sizes, and the curve is fitted again to each resample, beside the
normal approximation that
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
gives each curve's parameters. The parameters' values over the resamples
are a set of samples that a PSA can draw the curve's parameters from
together, with whatever shape their joint distribution has:
[`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)
adds them to a model that holds the curve (from
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)).

## Usage

``` r
pex_bootstrap_fit(
  data,
  time,
  event,
  name,
  distribution,
  group = NULL,
  n_boot = 500L,
  seed = 1L,
  progress = NULL,
  also = NULL,
  ...
)
```

## Arguments

- data:

  A data frame with one row per person.

- time, event:

  Names of the columns of `data` with each person's time (above 0) and
  whether it ended with the event (1 or `TRUE`) or was censored (0 or
  `FALSE`).

- name:

  Prefix of the parameter names, as in
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md).

- distribution:

  The distribution (or spline) to fit, one of those of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).

- group:

  Name of a column of `data` whose values are groups, such as treatment
  arms, or `NULL` for one curve. The first group (the first level of a
  factor, otherwise the first value in sorted order) is the reference.
  Each group needs at least one event. The column cannot be named
  `survival`, `probability` or `cure_fraction`, nor, in a cure model,
  `estimate`, `lower` or `upper`: the curves' tables have columns of
  those names beside it.

- n_boot:

  The number of resamples.

- seed:

  The seed of the resampling; the session's random numbers are restored
  afterwards.

- progress:

  Optional function of the resamples done and their number.

- also:

  Other endpoints of the same patients to refit on each resample (item
  179), such as overall survival beside progression-free survival: a
  list of lists, each with `time`, `event`, `name` and `distribution`.
  Their parameters join the samples, so that the PSA keeps the
  correlation between the endpoints that the shared patients give them.

- ...:

  Other arguments of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  such as `unit`, `clock`, `cure`, `covariates` or `background`.

## Value

A list of class `pex_bootstrap`: `curve`, the curve fitted to the data
(`curves`, every endpoint's with `also`); `samples`, a matrix of the
parameters' values (named as the curve's parameters), a row per resample
whose fit converged; `failed`, the number of resamples whose fit did
not; and `table`, each parameter's estimate, its standard error by the
normal approximation and its standard deviation over the resamples, both
on the scale of its estimation (log for positive parameters), with the
resamples' 2.5% and 97.5% percentiles.

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
[`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)

## Examples

``` r
set.seed(1)
t <- rweibull(150, 1.2, 4)
d <- data.frame(time = pmin(t, 5), event = as.numeric(t <= 5))
boot <- pex_bootstrap_fit(d, "time", "event", "os", "weibull", n_boot = 50)
boot$table
#>          parameter estimate scale  se_normal sd_bootstrap    lower    upper
#> os_shape  os_shape 1.284487   log 0.08264994   0.08761012 1.083521 1.570393
#> os_scale  os_scale 3.831736   log 0.07362391   0.08231289 3.301405 4.381989
```
