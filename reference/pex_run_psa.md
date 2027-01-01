# Run a probabilistic sensitivity analysis

Samples all uncertain parameters with
[`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)
and runs the model once per sample. All samples are evaluated together
as vectors, in chunks of `chunk_size` samples to bound memory.

## Usage

``` r
pex_run_psa(
  model,
  n_sim = 1000L,
  seed = 12345L,
  chunk_size = 5000L,
  progress = NULL,
  cores = 1L,
  scenario = NULL,
  sampling = c("random", "latin", "sobol", "antithetic"),
  target_se = NULL,
  max_sim = 100000L,
  parameters = NULL,
  draws = NULL
)

# S3 method for class 'pex_psa'
as.data.frame(x, row.names = NULL, optional = FALSE, ...)

# S3 method for class 'pex_psa'
summary(object, comparator = NULL, wtp = NULL, ...)
```

## Arguments

- model:

  A `pex_model`.

- n_sim:

  Number of samples.

- seed:

  Random seed (see
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)).

- chunk_size:

  Maximum number of samples evaluated at once.

- progress:

  Optional function called as `progress(done, total)` after each chunk.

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

- scenario:

  `NULL` for the PSA of the base case, or the name of one of the model's
  scenarios (see the `scenarios` argument of
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)) for
  the PSA of that scenario: exactly the PSA of
  `pex_apply_scenario(model, scenario)`. A parameter whose value the
  scenario changes keeps its distribution and standard error, centred on
  the new value (its mean; its median for lognormal and its mode for
  triangular and PERT distributions); a uniform distribution is drawn
  from its minimum to its maximum, and a parameter of a set of samples
  from its samples, whatever the value. With the same seed, the other
  parameters take the same values in every sample as in the base case's
  PSA, so the two analyses differ by the scenario, not by the samples.

- sampling:

  `"random"` (simple Monte Carlo), `"latin"` (a Latin hypercube, which
  covers each distribution evenly), `"sobol"` (randomly shifted Sobol
  points, even in every pair of parameters too) or `"antithetic"`
  (mirrored pairs of samples); see
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md).

- target_se:

  With a number, the PSA takes as many samples as needed for the Monte
  Carlo standard error of the mean incremental net monetary benefit of
  each strategy against the comparator, at the model's threshold, to be
  at most this amount (item 100): it runs `n_sim` samples, estimates
  from their spread how many it needs and runs again with that many, at
  most five times and at most `max_sim` samples. The result is exactly
  the PSA of its final number of samples with `seed`, and its attribute
  `"precision"` gives the target, the standard error reached, the number
  of samples and whether the target was met. `NULL` (the default) runs
  `n_sim` samples.

- max_sim:

  The most samples `target_se` may take.

- parameters:

  Optional names of the parameters to sample (item 124): every other
  parameter with a distribution stays at its value, as if it were fixed,
  and its correlations are left out. A Dirichlet group or a set of
  samples is sampled whole or not at all. `NULL` (the default) samples
  every parameter with a distribution.

- draws:

  Optional, in R only (survey H37): a function of the drawn samples, a
  numeric matrix with a row per sample and a column per parameter, that
  returns them, changed as it likes, before any sample runs: values
  drawn from distributions PExEasy does not have, or by other code or
  programs. It must return a matrix of the same rows and columns, of
  finite numbers; values a parameter cannot take stop the run as they
  would in any sample. Model files never hold it, and the app does not
  offer it.

- x:

  A `pex_psa` object from `pex_run_psa()` or
  [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

- row.names, optional:

  Not used; for compatibility with the generic.

- ...:

  Not used.

- object:

  A `pex_psa` object.

- comparator:

  Comparator strategy; defaults to the model setting.

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

## Value

An object of class `pex_psa`: a list with the `model` (the model given,
with its scenarios), the `scenario` (its name, or `NULL`), `checks` (the
warnings of the scenario's model that the base case does not have, with
the parameter warnings about distributions but not those about DSA
ranges or the calibration; the rounding of its time horizon to whole
cycles; and its changes of uniform parameters and of parameters drawn
from samples, which the PSA does not use), then, for the base case too,
the sets of samples smaller than the PSA, whose samples are drawn with
replacement (section `"Samples"`): a data frame with `section`, `item`
and `message`; `n_sim`, `seed`, `sampling`, the sampled parameters
`params` (samples x parameters), matrices (samples x strategies) `cost`,
`qaly`, `ly` and their undiscounted versions, and `costs_by_year`: for a
cohort model whose budget impact can be computed, each sample's
undiscounted cost per person of each strategy, by cost category, in each
year after starting it up to the last year of the budget table (an array
of samples x years x strategies x cost categories, for
[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)),
and `NULL` otherwise. Use
[`summary()`](https://rdrr.io/r/base/summary.html),
[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md),
[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
[`pex_plot_ce_plane()`](https://pexeasy.ipen.page/reference/pex_plots.md)
and
[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md).
[`summary()`](https://rdrr.io/r/base/summary.html) compares each
strategy with the comparator in `pairwise`, with the shares of the
samples in each quadrant of the cost-effectiveness plane: `share_ne`
(more costly, more effective), `share_se` (dominant: more effective, not
more costly), `share_sw` (less costly, less effective), `share_nw`
(dominated) and `share_same_effect`.
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) makes a
`pex_psa` from the samples of a PSA made elsewhere.
[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) gives a
data frame with one row per sample: `sample` (its number;
`Sample number` when a parameter is called `sample`), the value of each
parameter in the sample (a parameter without a distribution keeps its
value), then each strategy's discounted costs, QALYs and life years
(none for a PSA made by
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md)), in
columns named `Cost (<strategy>)`, `QALYs (<strategy>)` and
`Life years (<strategy>)`.

## Examples

``` r
psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
summary(psa)
#> PSA results, mean (95% interval) over 200 samples
#>  Strategy    Cost                       QALYs                 
#>  Monotherapy 47,687 (19,059 to 125,874) 8.011 (7.600 to 8.435)
#>  Combination 53,372 (25,093 to 132,534) 8.943 (8.419 to 9.391)
#> 
#> Compared with Monotherapy
#>  Strategy    Inc. cost               Inc. QALYs             ICER 
#>  Combination 5,684 (1,472 to 12,087) 0.932 (0.500 to 1.260) 6,101
#>  P(cost-effective)
#>  1.000            
#> 
#> Share of samples in each quadrant of the cost-effectiveness plane
#>   Combination: more costly, more effective 98%; dominant 2%; less costly, less effective 0%; dominated 0% 
#> 
#> Probability each strategy is optimal at GBP 20,000 per QALY:
#>   Monotherapy: 0.000
#>   Combination: 1.000 
# Only the treatment effect drawn, the others at their values (item 124)
rr_only <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1,
                       parameters = "rr_comb")
head(as.data.frame(psa))
#>   sample     n_AA     n_AB     n_AC     n_AD     n_BB     n_BC     n_BD
#> 1      1 1228.643 338.1951 120.1249 20.58081 760.0947 513.4172 13.40267
#> 2      2 1239.165 335.3431 106.2963 23.38254 682.5904 522.6313 17.28520
#> 3      3 1257.172 350.4548 134.7888 12.75620 783.1106 504.9812 21.18571
#> 4      4 1298.285 338.2751 129.8578 19.56785 748.6294 550.9756 16.45124
#> 5      5 1221.348 332.9099 133.5753 26.04506 714.4888 485.3678 16.78144
#> 6      6 1296.206 350.5384 122.1700 25.96371 743.1607 472.8570 18.94922
#>       n_CC     n_CD   rr_comb   c_med_A   c_med_B    c_med_C c_zido c_lami
#> 1 1286.208 414.3475 0.3918232 5661.3832 2762.9011   554.7346   2278 2086.5
#> 2 1325.451 402.7080 0.4779355 9417.9046 8817.7796   486.5134   2278 2086.5
#> 3 1384.371 399.6135 0.5260688 5558.2369  420.3224 32456.2298   2278 2086.5
#> 4 1300.445 466.1237 0.5166534 1586.7587 2270.1175 14256.5762   2278 2086.5
#> 5 1308.410 457.7948 0.5323659  587.3483 8198.9582   289.8450   2278 2086.5
#> 6 1344.031 417.7308 0.5060086  236.6815 1780.4275  7058.7435   2278 2086.5
#>   Cost (Monotherapy) Cost (Combination) QALYs (Monotherapy) QALYs (Combination)
#> 1           30245.53           40674.29            8.028316            9.197374
#> 2           46206.51           58407.91            8.137398            9.136057
#> 3          110528.86          115225.40            8.343846            9.248094
#> 4           51724.13           56307.63            7.742616            8.678074
#> 5           24888.58           30160.79            7.600469            8.505920
#> 6           33316.51           37640.26            8.115824            9.061130
#>   Life years (Monotherapy) Life years (Combination)
#> 1                 8.028316                 9.197374
#> 2                 8.137398                 9.136057
#> 3                 8.343846                 9.248094
#> 4                 7.742616                 8.678074
#> 5                 7.600469                 8.505920
#> 6                 8.115824                 9.061130
# The PSA of a scenario
short <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1,
                     scenario = "Time horizon 10 years")
summary(short)
#> PSA results of scenario 'Time horizon 10 years', mean (95% interval) over 200 samples
#>  Strategy    Cost                       QALYs                 
#>  Monotherapy 41,702 (17,432 to 107,639) 6.837 (6.605 to 7.062)
#>  Combination 46,026 (22,517 to 103,378) 7.474 (7.189 to 7.740)
#> 
#> Compared with Monotherapy
#>  Strategy    Inc. cost                Inc. QALYs             ICER 
#>  Combination 4,324 (-2,361 to 10,933) 0.637 (0.345 to 0.861) 6,793
#>  P(cost-effective)
#>  0.995            
#> 
#> Share of samples in each quadrant of the cost-effectiveness plane
#>   Combination: more costly, more effective 94%; dominant 6%; less costly, less effective 0%; dominated 0% 
#> 
#> Probability each strategy is optimal at GBP 20,000 per QALY:
#>   Monotherapy: 0.005
#>   Combination: 0.995 
```
