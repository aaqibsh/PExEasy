# Check a model with black-box tests

Runs the checks that reviewers of health economic models make by hand,
as listed in published verification checklists such as TECH-VER. The
model is run again with every utility set to 1, with every cost set to 0
and without discounting, and its results are compared with what they
must then be. Its base case is checked for QALYs above life years,
people still alive at the end of the time horizon, life expectancy and
quality of life above the general population's and strategies with the
same results. The treatment effects given are set to their null values,
after which the strategies should give the same life years and QALYs.
Last, the PSA's draws of each parameter are compared with its value and,
given a PSA, its mean results with the base case.

## Usage

``` r
pex_verify(
  model,
  effects = NULL,
  country = NULL,
  age = NULL,
  male_share = 0.5,
  psa = NULL
)
```

## Arguments

- model:

  A `pex_model` from
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md).

- effects:

  A named vector of the parameters of the treatment effects and their
  null values, such as `c(hr_os = 1, rr_response = 1)`: with these
  values, the strategies should give the same life years and QALYs.
  Without it the check is not run.

- country, age, male_share:

  The country (as in
  [`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)),
  the age at the start and the share of men, to compare each strategy's
  undiscounted life years with the life expectancy of the general
  population, and its quality of life (its undiscounted QALYs per
  undiscounted life year) with the general population's at that age, by
  the UK's EQ-5D-5L norms of
  [`pex_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)
  (D241); without a country and an age these checks are not run.

- psa:

  Optional results of
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  for the base case of this model, to compare the PSA's mean costs and
  QALYs with the base case.

## Value

A data frame of class `pex_verify` with a row per check and columns
`check` (what is checked), `status` (`"pass"`; `"check"`, when what was
found may be a mistake or intended; `"fail"`, when the results break a
rule they must follow; or `"not run"`, when the check needs an argument
that was not given or the model could not run) and `message` (what was
found). Its attribute `"model"` is the model.

## Details

The first three checks hold for every model that the engine runs
correctly: a failure points to a problem in PExEasy rather than in the
model, and a pass documents the engine for reviewers. The others point
to likely mistakes in the model that may also be intended: a status of
`"check"` asks for a look, not for a change.

A decision tree, which has no time, gets the checks of its costs, its
strategies, the effects and the PSA. A patient-level simulation is not
run again, as its results vary with the patients drawn, so it gets only
the check of the PSA's draws.

## See also

[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
for the errors and warnings of the inputs and
[`pex_checklist()`](https://pexeasy.ipen.page/reference/pex_checklist.md)
for what a model needs before its results are used.

## Examples

``` r
pex_verify(pex_example("hiv"), effects = c(rr_comb = 1), country = "GBR",
           age = 40)
#> Verification checks: 7 pass, 2 to check, 0 fail, 1 not run
#> 
#> [Pass] QALYs equal life years when every utility is 1: With every utility set
#>     to 1 and no QALYs counted once, each strategy's QALYs equal its life
#>     years.
#> [Pass] Costs are 0 when every cost is 0: With every cost set to 0, every
#>     strategy costs 0.
#> [Pass] Discounted results equal undiscounted ones without discounting: With
#>     discount rates of 0, each strategy's discounted costs, QALYs and life
#>     years equal its undiscounted ones.
#> [Pass] QALYs do not exceed life years: No strategy's undiscounted QALYs
#>     exceed its undiscounted life years.
#> [Check] Almost no one is alive at the end of the time horizon: At the end of
#>     the time horizon (20 years), part of the cohort is still alive:
#>     Monotherapy 3.2%; Combination 4.1%. A lifetime horizon counts their
#>     remaining costs and QALYs; a shorter one may be intended.
#> [Pass] Life expectancy is below the general population's: Each strategy's
#>     undiscounted life years are below the general population's life
#>     expectancy (at age 40 in United Kingdom, 42.4 years).
#> [Not run] Quality of life is below the general population's: Every strategy's
#>     QALYs equal its life years, as with a utility of 1 in each state: the
#>     model counts life years, with no quality of life to compare.
#> [Pass] Strategies differ in their results: No two strategies give the same
#>     costs and QALYs.
#> [Pass] Strategies give the same health with the effects at their null values:
#>     With rr_comb = 1, every strategy gives the same life years and QALYs.
#> [Check] The PSA draws each parameter around its value: The PSA draws these
#>     parameters around means away from their values: rr_comb (value 0.509,
#>     mean of the draws 0.5153). The PSA's results then center away from the
#>     base case. This is expected of a lognormal distribution, whose value is
#>     its median, of a skewed triangular or beta-PERT one, whose value is its
#>     most likely value, of a truncated normal one and of a uniform one not
#>     centered on its value; otherwise check the distribution's inputs.
```
