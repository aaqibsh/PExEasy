# Run the PSA of every subgroup and of their population

Runs the probabilistic sensitivity analysis (PSA) of the base case, of
each subgroup of a model and of the population the subgroups make up,
with the same number of samples and seed. A subgroup's PSA is that of
its model, as
[`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
runs it; a parameter whose value the subgroup changes keeps its
distribution, centered on the new value, as in the PSA of a scenario
([`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)).
The parameters the subgroups do not change take the same values in every
sample of every analysis, and the population's costs, QALYs and life
years in a sample are the subgroups' in that sample, weighted by their
shares.

## Usage

``` r
pex_run_psa_subgroups(
  model,
  n_sim = 1000L,
  seed = 12345L,
  chunk_size = 5000L,
  progress = NULL,
  cores = 1L,
  sampling = c("random", "latin", "sobol", "antithetic")
)

# S3 method for class 'pex_psa_subgroups'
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

  A `pex_psa_subgroups` object.

- comparator:

  Comparator strategy; defaults to the model setting.

- wtp:

  Willingness-to-pay threshold; defaults to the model setting.

- ...:

  Not used.

## Value

An object of class `pex_psa_subgroups`: a list with the `model`, the
subgroups' `weights` (their shares of the population) and `runs`, the
`pex_psa` objects of the base case (`"Base case"`), of each subgroup and
of the population (`"Population"`), named after them. A subgroup that
changes nothing has the base case's PSA. The population's samples of the
parameters are the base case's: those the subgroups do not change are
every subgroup's, and the others come from the same random numbers in
every subgroup. Every subgroup is checked and run once before the first
sample is drawn. [`summary()`](https://rdrr.io/r/base/summary.html),
[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) and
[`pex_plot_ceac()`](https://pexeasy.ipen.page/reference/pex_plots.md)
work as for
[`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md),
with a column `subgroup`.

## See also

[`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
for the subgroups' results without uncertainty.

## Examples

``` r
m <- pex_set_subgroups(pex_example("thr"),
                       data.frame(age_init = c(50, 70), sex = c(0, 1)),
                       names = c("Women 50", "Men 70"), weights = c(2, 1))
all <- pex_run_psa_subgroups(m, n_sim = 100, seed = 1)
all
#> PSA of the base case, 2 subgroups and their population, 100 samples each, at GBP 20,000 per QALY
#> Means; INMB: incremental net monetary benefit against Standard; P(optimal): probability of being the most cost-effective
#>  Subgroup   Strategy Cost QALYs  INMB       P(optimal)
#>  Base case  Standard 506  14.606 comparator 0.010     
#>             NP1      610  14.649 757        0.990     
#>  Women 50   Standard 606  19.310 comparator 0.000     
#>             NP1      639  19.418 2,137      1.000     
#>  Men 70     Standard 486  8.388  comparator 0.030     
#>             NP1      605  8.411  333        0.970     
#>  Population Standard 566  15.669 comparator 0.000     
#>             NP1      628  15.749 1,536      1.000     
pex_plot_ceac(pex_ceac(all, wtp = seq(0, 10000, 500)))
```
