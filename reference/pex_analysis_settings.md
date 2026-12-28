# Analysis settings saved with a PExEasy model

Collects the choices made on the analysis pages of the app, which are
saved with the model so that opening it again brings them back: the
probabilistic analysis and its scenario, the threshold and two-way
analyses, the population of the value of information, the cost
categories of the budget impact and the repeated runs of a simulation.
They change no result of the model. In R they are what the app shows and
what
[`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
passes to the analyses; the analysis functions keep their own arguments
and defaults.

## Usage

``` r
pex_analysis_settings(
  psa_samples = 1000,
  psa_seed = 12345,
  wtp_max = 1e+05,
  threshold_parameter = NA,
  threshold_strategy = NA,
  threshold_low = NA,
  threshold_high = NA,
  twoway_x = NA,
  twoway_x_low = NA,
  twoway_x_high = NA,
  twoway_y = NA,
  twoway_y_low = NA,
  twoway_y_high = NA,
  twoway_grid = 31,
  population_people = NA,
  population_years = 10,
  population_discount = NA,
  budget_categories = NULL,
  replicate_runs = 20,
  replicate_patients = NULL,
  psa_scenario = NA,
  psa_sampling = "random",
  general_qalys = NA,
  psa_target_se = NA,
  decimal_mark = "."
)
```

## Arguments

- psa_samples:

  Number of samples of the probabilistic analysis (the app runs 10 to
  20,000).

- psa_seed:

  Random seed of the probabilistic analysis; `NA` sets no seed, so each
  run draws other samples.

- wtp_max:

  Highest willingness to pay per QALY of the acceptability and expected
  loss curves (the app uses 100,000 when it is missing or not above 0).

- threshold_parameter, threshold_strategy:

  The parameter and the strategy of the threshold analysis
  ([`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md));
  `NA` uses the first parameter and the first strategy that is not the
  comparator.

- threshold_low, threshold_high:

  The range searched; `NA` uses the parameter's DSA low or high value.

- twoway_x, twoway_y:

  The two parameters of the two-way analysis
  ([`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md));
  `NA` uses the first and the second parameter.

- twoway_x_low, twoway_x_high, twoway_y_low, twoway_y_high:

  Their ranges; `NA` uses the parameter's DSA low or high value.

- twoway_grid:

  Number of values of each parameter of the two-way analysis (the app
  offers 21, 31 and 51).

- population_people:

  People who start treatment each year, for the value of information of
  a population
  ([`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md));
  `NA` gives values per person.

- population_years:

  Years over which the decision applies.

- population_discount:

  Annual discount rate of the population, e.g. `0.035` for 3.5%; `NA`
  uses the model's discount rate for costs (the scenario's, for the PSA
  of a scenario in the app).

- budget_categories:

  Names of the cost categories of the budget impact
  ([`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md));
  `NULL` includes them all.

- replicate_runs:

  Number of runs of the repeated runs of a simulation
  ([`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)).

- replicate_patients:

  Numbers of patients of the repeated runs; `NULL` uses the model's
  number of patients.

- psa_scenario:

  Name of the scenario whose probabilistic analysis the app runs
  ([`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md));
  `NA` runs that of the base case.

- psa_sampling:

  How the probabilistic analysis draws its samples: `"random"` (simple
  Monte Carlo), `"latin"` (a Latin hypercube), `"sobol"` (randomly
  shifted Sobol points) or `"antithetic"` (mirrored pairs); see
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md).

- general_qalys:

  The expected QALYs of the general population of the same age and sex
  over the rest of their lives, discounted as the model's, for the
  severity of the condition
  ([`pex_severity()`](https://pexeasy.ipen.page/reference/pex_severity.md));
  `NA` gives no severity weight.

- psa_target_se:

  A target for the Monte Carlo standard error of the mean incremental
  net monetary benefit: with a number, the app's PSA, and the R
  script's, takes as many samples as it needs, starting from
  `psa_samples`
  ([`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)'s
  `target_se`); `NA` runs `psa_samples`.

- decimal_mark:

  The decimal mark of the app's tables, pasted numbers and imports:
  `"."` (0.5) or `","` (0,5); numbers are stored the same either way
  (item 135).

## Value

A list of analysis settings, for the `analysis_settings` argument of
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md).

## Details

A missing value (`NA`) is a blank box in the app, which means what the
app does with it, as described for each argument. Ranges are checked
when an analysis is run, as in the app. A saved name that is not in the
model (a parameter or strategy removed since) is not shown in the app
and is kept until another is chosen.

## See also

[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md),
[`pex_to_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)

## Examples

``` r
m <- pex_example("hiv")
m$analysis_settings <- pex_analysis_settings(psa_samples = 5000,
                                             threshold_parameter = "rr_comb")
# The R script runs the PSA with 5,000 samples and the threshold analysis
cat(grep("psa <-|threshold <-", strsplit(pex_to_r_script(m), "\n")[[1]],
         value = TRUE), sep = "\n")
#> # threshold <- pex_threshold(model, "rr_comb", "Combination")
#> # psa <- pex_run_psa(model, n_sim = 5000, seed = 12345)
```
