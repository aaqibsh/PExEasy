# Write a report of a PEx Easy model

Writes one web page that documents the model in full (settings, health
states, strategies, parameters and every formula), its checks and its
results, with the one-way, threshold, two-way, scenario and
probabilistic sensitivity analyses and the subgroup analysis it is given
and, for a patient-level simulation, its repeated runs
([`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)).
The page has no scripts and loads nothing from the internet: plots are
embedded images and state diagrams are SVG. Open it in a web browser to
read it, or print it from the browser as a PDF.

## Usage

``` r
pex_report(
  model,
  file = NULL,
  dsa = NULL,
  scenarios = NULL,
  psa = NULL,
  wtp = NULL,
  threshold = NULL,
  twoway = NULL,
  population = 1,
  replicate = NULL,
  subgroups = NULL,
  calibration = NULL,
  evsi = NULL,
  enbs = NULL,
  evppi_se = FALSE
)
```

## Arguments

- model:

  A `pex_model` without errors.

- file:

  Path of the HTML file to write, or `NULL` to only return the text.

- dsa, scenarios, psa:

  Optional results of
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md),
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  and
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  for this model, added to the report. Results that were run on another
  version of the model are refused; the observed survival, which changes
  no result, may differ.

- wtp:

  Thresholds for the acceptability curves and the EVPI of the PSA; by
  default 101 values from 0 to five times the model's threshold (or to
  100,000 when the threshold is 0).

- threshold, twoway:

  Optional results of
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  and
  [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md)
  for this model, each one result or a list of them (as for `dsa`,
  results of another version of the model are refused).

- population:

  Number of people the decision affects, for the value of information of
  the PSA (see
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md));
  the default 1 gives values per person.

- replicate:

  Optional result of
  [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  for this simulation (refused, as for `dsa`, when run on another
  version of the model): its Monte Carlo error is added after the
  results, with the table of
  [`summary()`](https://rdrr.io/r/base/summary.html) and the plot of
  [`pex_plot_replicate()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  for the ICER of each strategy against the comparator (for the cost
  with one strategy).

- subgroups:

  Optional result of
  [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
  for this model (refused, as for `dsa`, when run on another version of
  the model): the subgroups, their shares and changes, and the
  comparison of each strategy with the comparator in every subgroup and
  in the population.

- calibration:

  Optional result of
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  for this model, whose base case may or may not use the calibrated
  values (refused when the model differs otherwise in what changes
  results, or in its calibration targets or parameters to calibrate):
  the method, the fit, the calibrated values and the shares at the
  targets. The comparison of the base case with the model's calibration
  targets is in the results whenever the model has targets.

- evsi:

  Optional result of
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
  estimated from `psa`, or a list of them: the value of each study, for
  `population`, after the EVPPI. A result is refused when it was
  estimated from another PSA (its EVPI at its threshold differs from
  that of `psa`) or for a population of 0. With one strategy, the values
  of information are left out.

- enbs:

  Optional result of
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md), or a
  list of them, each from an EVSI estimated from `psa` and for
  `population`: the net benefit of each size of each study, after the
  EVSI. A result is refused when its EVSI was estimated from another
  PSA, as for `evsi`, or when it is for another population or for a
  population of 1 (a value per person, which cannot be weighed against
  the cost of a study).

- evppi_se:

  `TRUE` to estimate the EVPPIs of the PSA with their standard errors
  (see
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)),
  shown in the table and as lines across the bars; slower. Their draws
  follow the PSA's seed; without one, they continue the session's random
  numbers, and the standard errors differ from one report to the next. A
  study's standard errors come with its result in `evsi` or `enbs`.

## Value

The HTML text, invisibly.

## See also

[`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
and
[`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
to share the model itself.

## Examples

``` r
m <- pex_example("hiv")
path <- tempfile(fileext = ".html")
pex_report(m, path, dsa = pex_run_dsa(m))
# utils::browseURL(path)
```
