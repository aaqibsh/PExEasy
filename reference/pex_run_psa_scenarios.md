# Run the PSA of every scenario

Runs the probabilistic sensitivity analysis (PSA) of the base case and
of each scenario of a model with the same number of samples and seed:
the base case's is that of
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
and each scenario's that of `pex_run_psa(model, scenario = <its name>)`.
The parameters a scenario does not change take the same values in every
sample of every analysis, so the analyses differ by the scenarios, not
by the samples.

## Usage

``` r
pex_run_psa_scenarios(
  model,
  scenarios = NULL,
  n_sim = 1000L,
  seed = 12345L,
  chunk_size = 5000L,
  progress = NULL,
  cores = 1L,
  sampling = c("random", "latin", "sobol", "antithetic")
)

# S3 method for class 'pex_psa_scenarios'
summary(object, comparator = NULL, wtp = NULL, ...)
```

## Arguments

- model:

  A `pex_model`.

- scenarios:

  Names of the scenarios; all by default.

- n_sim:

  Number of samples.

- seed:

  Random seed (see
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)).

- chunk_size:

  Maximum number of samples evaluated at once.

- progress:

  Optional function called as `progress(done, total)` after each chunk,
  with the samples run in all the analyses.

- cores:

  Number of the computer's cores to run a patient-level simulation's
  samples on, from 1 to the cores available. With more than one,
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md)
  runs the samples in that many R sessions, which take a few seconds to
  start; the results are the same, as the simulation engine seeds each
  sample by its number. Each of those sessions loads the installed
  PExEasy, so more than one core needs PExEasy loaded with
  [`library(PExEasy)`](https://github.com/aaqibsh/PExEasy) (not
  `devtools::load_all()`). A cohort model's samples are evaluated
  together as vectors, so it does not use them. Not available in the web
  version. `"plan"` runs a simulation's samples on the future plan the
  session has set, such as a cluster of computers
  (`future::plan(future::cluster, workers = ...)`), left as it is (item
  241).

- sampling:

  `"random"` (simple Monte Carlo), `"latin"` (a Latin hypercube, which
  covers each distribution evenly), `"sobol"` (randomly shifted Sobol
  points, even in every pair of parameters too) or `"antithetic"`
  (mirrored pairs of samples); see
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md).

- object:

  A `pex_psa_scenarios` object.

- comparator:

  Comparator strategy; defaults to the model setting.

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- ...:

  Not used.

## Value

An object of class `pex_psa_scenarios`: a list with the `model` and
`runs`, the `pex_psa` objects of the base case (`"Base case"`) and of
each scenario, named after them. Every scenario is checked and run once
before the first sample is drawn.
[`summary()`](https://rdrr.io/r/base/summary.html) gives each analysis's
mean costs and QALYs, the incremental net benefit of each strategy and
the probability that each strategy is the most cost-effective at a
threshold, with the warnings of the scenarios' models;
[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) gives
their acceptability curves, with a column `scenario`, which
[`pex_plot_ceac()`](https://pexeasy.ipen.page/reference/pex_plots.md)
draws side by side.

## See also

[`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
for the scenarios' results without uncertainty.

## Examples

``` r
all <- pex_run_psa_scenarios(pex_example("hiv"), n_sim = 200, seed = 1)
all
#> PSA of the base case and 3 scenarios, 200 samples each, at GBP 20,000 per QALY
#> Means; INMB: incremental net monetary benefit against Monotherapy; P(optimal): probability of being the most cost-effective
#>  Scenario               Strategy    Cost   QALYs INMB       P(optimal)
#>  Base case              Monotherapy 47,687 8.011 comparator 0.000     
#>                         Combination 53,372 8.943 12,949     1.000     
#>  Time horizon 10 years  Monotherapy 41,702 6.837 comparator 0.005     
#>                         Combination 46,026 7.474 8,407      0.995     
#>  Lamivudine for 3 years Monotherapy 47,687 8.011 comparator 0.000     
#>                         Combination 56,164 9.399 19,289     1.000     
#>  Discount rates 3.5%    Monotherapy 54,975 6.607 comparator 0.015     
#>                         Combination 61,649 7.302 7,210      0.985     
pex_plot_ceac(pex_ceac(all, wtp = seq(0, 20000, 500)))
```
