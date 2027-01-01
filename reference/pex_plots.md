# Plot PExEasy results

Base-graphics plots of model results:

- `pex_plot_trace()`: the cohort trace (share of the cohort in each
  state over time), one panel per strategy. A patient-level simulation
  has one when its setting `state_item` names the item that holds each
  patient's health state: the share of its patients in each value of the
  item, with a patient whose simulation has ended in the state of their
  last event if no patient spends time in it (such as a state set at
  death), and otherwise in Dead.

- `pex_plot_survival()`: the curves of
  [`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md),
  one panel per curve (in a partitioned survival model, each survival
  curve as the model used it, then overall survival; in a Markov model,
  overall survival; in a patient-level simulation, the step curve of the
  share whose simulation has not ended) and one line per strategy, with
  the observed survival saved with the model (see
  [`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md))
  as points in the strategy's colour; the time axis extends to the last
  observed point. Returns a data frame per strategy: `time` (years at
  each cycle boundary, or in a simulation at 0 and at each time a
  simulation ends) and one column per curve.

- `pex_plot_tornado()`: a tornado diagram from
  [`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md).

- `pex_plot_ce_plane()`: the cost-effectiveness plane of a PSA, with the
  mean and the threshold line, the share of the samples in each quadrant
  in its corner and the share below the line in the legend.

- `pex_plot_frontier()`: the discounted costs and QALYs of each
  strategy, with the efficiency frontier of
  [`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md):
  filled markers on the frontier, open markers off it. With more than 8
  strategies the points are drawn in one colour and only those on the
  frontier are named.

- `pex_plot_ceac()`: cost-effectiveness acceptability curves from
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md), with
  the strategy that is optimal on average highlighted (the acceptability
  frontier); for the PSAs of every scenario
  ([`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md))
  or subgroup
  ([`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)),
  one panel per scenario or subgroup, side by side.

- `pex_plot_expected_loss()`: expected loss curves from
  [`pex_expected_loss()`](https://pexeasy.ipen.page/reference/pex_expected_loss.md),
  per person or for a population, with the strategy that is optimal on
  average highlighted (its loss is the EVPI). By default the vertical
  axis is on a log scale, because a dominated strategy can lose a
  hundred times more than the strategies near the frontier; a loss of 0
  cannot be drawn on it and is left out (a linear scale is used when no
  loss is above 0).

- `pex_plot_evpi()`: EVPI from
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md), per
  person or for a population.

- `pex_plot_evppi()`: EVPPI of each parameter, and of each group of
  parameters in a second colour, from
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md), per
  person or for a population, with the EVPI (the most any parameter can
  be worth) as a dashed line. With standard errors (`se = TRUE`), a line
  across each bar spans 1.96 standard errors either side of its EVPPI,
  not below 0 (none for a group of five or more, which has no standard
  error).

- `pex_plot_evsi()`: the EVSI from
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
  against the number of people in the study (in each group of a trial),
  on a log scale, per person or for a population, with the EVPPI of the
  study's parameters (its limit for a large study) as a dashed line.
  With standard errors, a band spans 1.96 of them either side of each
  estimate, not below 0 (a bar for a size alone).

- `pex_plot_enbs()`: the population EVSI, the study's cost and the
  expected net benefit of sampling (ENBS) from
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md)
  against the number of people in the study (in each group of a trial),
  on a log scale, with the best size circled when its ENBS is above 0.
  With standard errors, those of the population EVSI (the costs are
  known), a band spans 1.96 of them either side of each ENBS. With
  uncertain costs, bands span 1.96 standard deviations either side of
  the cost, not below 0, and of the ENBS.

- `pex_plot_convergence()`: the mean incremental net monetary benefit of
  each strategy against the number of PSA samples, from
  [`pex_convergence()`](https://pexeasy.ipen.page/reference/pex_convergence.md),
  with its 95% Monte Carlo interval as a band. The vertical axis covers
  the last 95% of the samples, so the wide interval of the first few
  does not flatten the rest.

- `pex_plot_replicate()`: each run's result from
  [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md),
  for each number of patients, as points spread across its group in the
  order of the runs, with the mean as a horizontal line, the mean plus
  and minus one standard deviation as a vertical line and the
  coefficient of variation (CV) above, as in
  [`summary()`](https://rdrr.io/r/base/summary.html) of the runs.
  Returns a data frame with the `patients`, the `run` and the plotted
  `value` (an ICER is missing, and not drawn, in a run where both
  strategies have the same QALYs).

- `pex_plot_horizon()`: the incremental net monetary benefit, costs or
  QALYs of each strategy against the comparator for every time horizon,
  from
  [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md).
  The vertical axis includes 0, so a strategy pays off from the horizon
  where its line crosses the zero line.

- `pex_plot_scenarios()`: one bar per scenario from
  [`pex_compare_scenarios()`](https://pexeasy.ipen.page/reference/pex_compare_scenarios.md)
  (for one strategy), drawn from zero, with the base case in grey and
  marked by a dashed line. An ICER that is not defined has no bar and
  names the quadrant instead (for example dominant); the ICER of a
  strategy that is less costly and less effective is marked as a saving
  per QALY lost.

- `pex_plot_subgroups()`: one bar per subgroup from
  [`pex_compare_subgroups()`](https://pexeasy.ipen.page/reference/pex_compare_subgroups.md)
  (for one strategy), as for scenarios, with the population in grey and
  marked by a dashed line. Above 30 subgroups, whose bars could not be
  labelled, it draws the share of the population in each range of the
  outcome (a histogram weighted by the subgroups' shares) and the
  population's value as a dashed line; subgroups whose ICER is not a
  cost per QALY gained are left out of an ICER histogram and counted
  below it.

- `pex_plot_threshold()`: the incremental net monetary benefit over the
  range searched by
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md),
  with the thresholds as dashed lines and the base case as a point.

- `pex_plot_twoway()`: the strategy with the highest net monetary
  benefit over the grid of
  [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md),
  with white lines where it changes, the names inside the regions where
  they fit and the base case as a point. Between grid values each
  strategy's net benefit is interpolated bilinearly, for the drawing
  only. With `show = "inmb"`, the incremental net monetary benefit of
  `strategy` versus the comparator in bands, in tints of the
  comparator's colour below 0 and of the strategy's above, with a line
  at 0; with `show = "probability"` (a two-way PSA), the probability
  that `strategy` is cost-effective in bands of 20%, with a line at 50%.
  With samples, net benefits are expected net benefits.

- `pex_plot_oneway()`: with `parameter`, or with one parameter in the
  analysis of
  [`pex_oneway()`](https://pexeasy.ipen.page/reference/pex_oneway.md),
  every strategy's net monetary benefit over its range, the highest in a
  wide grey band, with dashed lines where the optimal strategy changes
  and a dotted line at the base case. Otherwise a bar for each parameter
  from its lowest to its highest value, coloured by the strategy optimal
  over each part, with the values where it changes above it and the base
  case as a point; the parameters whose range changes the optimal
  strategy come first.

- `pex_plot_budget_impact()`: the cost of each year with the current and
  with the new mix of treatments, from
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md),
  with the budget impact (new minus current) over each year when the
  labels fit. For the budget impact of a PSA, each year's budget impact:
  a bar at its mean over the samples and a whisker over its 95%
  interval, with the means beside the whiskers when the labels fit. For
  the budget impact of a scenario analysis, a bar for the total budget
  impact of the base case (grey, with a dashed line) and of each
  scenario over the years of the budget, and "not computed" for a
  scenario whose time horizon is shorter than the budget.

## Usage

``` r
pex_plot_trace(results, strategy = NULL)

pex_plot_survival(results, strategy = NULL)

pex_plot_tornado(tornado, n = 15L, currency = NULL)

pex_plot_ce_plane(psa, intervention, comparator = NULL, wtp = NULL)

pex_plot_frontier(results)

pex_plot_ceac(ceac, currency = NULL)

pex_plot_expected_loss(loss, currency = NULL, log_y = TRUE)

pex_plot_evpi(evpi, currency = NULL)

pex_plot_evppi(evppi, n = 15L, currency = NULL)

pex_plot_evppi_curve(curve, n = 6L, currency = NULL)

pex_plot_evsi(evsi, currency = NULL)

pex_plot_enbs(enbs, currency = NULL)

pex_plot_convergence(conv, currency = NULL)

pex_plot_replicate(
  replicate,
  outcome = "icer",
  strategy = NULL,
  comparator = NULL,
  wtp = NULL
)

pex_plot_horizon(
  horizon,
  outcome = c("inmb", "inc_cost", "inc_qaly"),
  currency = NULL
)

pex_plot_scenarios(
  comparison,
  outcome = c("inmb", "icer", "inc_cost", "inc_qaly"),
  currency = NULL
)

pex_plot_subgroups(
  comparison,
  outcome = c("inmb", "icer", "inc_cost", "inc_qaly"),
  currency = NULL
)

pex_plot_threshold(threshold)

pex_plot_twoway(
  twoway,
  show = c("optimal", "inmb", "probability"),
  strategy = NULL
)

pex_plot_oneway(oneway, parameter = NULL)

pex_plot_budget_impact(impact, currency = NULL)
```

## Arguments

- results:

  A `pex_results` object from
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

- strategy:

  Strategies to plot; all by default. For `pex_plot_replicate()` and the
  maps of `pex_plot_twoway()`, one strategy: by default the first that
  is not the comparator.

- tornado:

  A data frame from
  [`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md).

- n:

  Maximum number of parameters shown.

- currency:

  Currency label for axis titles (for the budget impact, the model's by
  default).

- psa:

  A `pex_psa` object from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  or [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- intervention, comparator:

  Strategies compared on the CE plane (the comparator also by
  `pex_plot_replicate()`); the comparator defaults to the model setting.

- wtp:

  Threshold for the CE plane line and the INMB of
  `pex_plot_replicate()`; defaults to the model setting.

- ceac:

  A data frame from
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md).

- loss:

  A data frame from
  [`pex_expected_loss()`](https://pexeasy.ipen.page/reference/pex_expected_loss.md).

- log_y:

  Draw the vertical axis on a log scale.

- evpi:

  A data frame from
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md).

- evppi:

  A data frame from
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md).

- curve:

  A data frame from
  [`pex_evppi_curve()`](https://pexeasy.ipen.page/reference/pex_evppi_curve.md);
  its plot draws the EVPPI of the `n` parameters or groups with the
  largest at any threshold, and the EVPI dashed.

- evsi:

  A data frame from
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md).

- enbs:

  A data frame from
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md).

- conv:

  A data frame from
  [`pex_convergence()`](https://pexeasy.ipen.page/reference/pex_convergence.md).

- replicate:

  A `pex_replicate` object from
  [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md).

- outcome:

  `"inmb"` (incremental net monetary benefit, the default), `"icer"`
  (scenarios and subgroups only), `"inc_cost"` or `"inc_qaly"`. For
  `pex_plot_replicate()`, the same against the comparator, with `"icer"`
  the default, or `"cost"`, `"qaly"` or `"ly"` of any strategy.

- horizon:

  A data frame from
  [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md).

- comparison:

  A data frame from
  [`pex_compare_scenarios()`](https://pexeasy.ipen.page/reference/pex_compare_scenarios.md)
  or
  [`pex_compare_subgroups()`](https://pexeasy.ipen.page/reference/pex_compare_subgroups.md)
  with one strategy.

- threshold:

  A `pex_threshold` object from
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md).

- twoway:

  A `pex_twoway` object from
  [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md).

- show:

  For `pex_plot_twoway()`, the map: `"optimal"` (the optimal strategy,
  the default), `"inmb"` or `"probability"` (of `strategy`).

- oneway:

  A `pex_oneway` object from
  [`pex_oneway()`](https://pexeasy.ipen.page/reference/pex_oneway.md).

- parameter:

  For `pex_plot_oneway()`, the parameter whose net benefits to draw; by
  default the bars of every parameter.

- impact:

  A `pex_budget_impact` or `pex_budget_scenarios` object from
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md).

## Value

The plotted data, invisibly.

## Examples

``` r
m <- pex_example("hiv")
pex_plot_trace(pex_run(m))

pex_plot_survival(pex_run(pex_example("cancer_psm")))

psa <- pex_run_psa(m, n_sim = 300, seed = 1)
pex_plot_ce_plane(psa, "Combination")

pex_plot_ceac(pex_ceac(psa, seq(0, 20000, 500)))
```
