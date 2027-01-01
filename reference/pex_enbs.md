# Expected net benefit of sampling

Weighs the value of a study against its cost for each number of people
in it: the expected net benefit of sampling (ENBS) is the population
EVSI, from
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md), minus
the study's cost. A study is worth running only if its ENBS is above 0,
and the size with the highest ENBS is the best of those estimated.

## Usage

``` r
pex_enbs(
  evsi,
  setup_cost,
  cost_per_person,
  population = NULL,
  setup_cost_range = NULL,
  cost_per_person_range = NULL,
  smooth = FALSE,
  wtp = NULL,
  groups = NULL,
  costs = c("normal", "lognormal"),
  seed = 1
)
```

## Arguments

- evsi:

  A result of
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md), or an
  EVSI estimated elsewhere: a data frame of the sizes `n`, the EVSI per
  person `evsi` and, if known, its standard errors `se` (see Details).

- setup_cost:

  The cost of setting up the study, whatever its size: a number of 0 or
  more.

- cost_per_person:

  The cost of each person in the study (in both groups of a trial): a
  number of 0 or more.

- population:

  Number of people the decision affects, e.g. from
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md).
  By default, the population the EVSI was estimated for, which must then
  not be 1 (a value per person); a population given with an EVSI for
  another population rescales it.

- setup_cost_range, cost_per_person_range:

  Optional 95% intervals of the costs, when they are uncertain: each the
  lower and upper ends, two numbers of 0 or more that hold the cost,
  which stays the estimate. `NULL` (the default) for a known cost.

- smooth:

  `TRUE` to smooth the ENBS over the sizes and read the best size off
  the smoothed curve (four sizes or more); `FALSE`, the default, takes
  the best of the sizes estimated.

- wtp, groups:

  Only for an EVSI estimated elsewhere: the threshold it was estimated
  at (by default the single value of its column `k`, if it has one), and
  the number of groups of `n` people in the study, 1 by default (2 for a
  trial of two groups of `n` each).

- costs:

  How an uncertain cost is distributed: `"normal"` (the default, as
  voi's) or `"lognormal"` (D415; see Details), which takes each cost's
  mean in `cost` and `enbs`.

- seed:

  With log-normal costs, the seed of the draws.

## Value

A data frame of class `pex_enbs` with one row per size, in the EVSI's
order: `n` (as in the EVSI), `people` (`n`, or `2 * n` for a trial),
`evsi` (for the population), `cost`, `enbs` and, when the EVSI has
standard errors (`pex_evsi(se = TRUE)`), `se`: the standard error of the
population EVSI (and of the ENBS, when the costs are known). With an
interval of a cost, also `cost_sd`, the standard deviation of the
study's cost; `enbs_sd`, that of the ENBS; and `p_worth`, the
probability that a study of that size is worth its cost (both `NA` where
the EVSI's standard error is). With `smooth = TRUE`, also `enbs_smooth`,
the smoothed ENBS of each size. Its attributes are `best_n` (the size
with the highest ENBS, the smallest of tied sizes, or the whole number
with the highest smoothed ENBS), `best_enbs` (its ENBS, smoothed if
smoothed), `near` (the smallest and largest sizes whose ENBS is within
5% of the highest), `smooth` (with `smooth = TRUE`: the smoothed curve
as its knots, logarithms of sizes, and its values there, which
`stats::splinefun(knots, values, method = "natural")` joins),
`population`, `setup_cost`, `cost_per_person`, the intervals given
(`setup_cost_range`, `cost_per_person_range`), and the EVSI's `wtp`,
`evpi` and `evppi` (both for the population; `NA` for an EVSI estimated
elsewhere, whose design is `"given"`, with `groups`), `design`,
`parameters`, `sd` and `seed`.

## Details

The study's cost is the setup cost plus the cost per person times the
people in it: `n`, or `2 * n` for a trial of two groups of `n` people
(`"trial_binary"`). The population EVSI is the EVSI per person times the
number of people the decision affects, usually summed over the years it
applies with discounting, as by
[`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md).

The ENBS of each size is as in the voi package's `enbs()` without
smoothing: the best size is the best of those given, so a finer grid of
sizes gives a finer answer. As the EVSI estimates are noisy, the sizes
whose ENBS is within 5% of the highest (voi's `pcut`) are given too:
they are nearly as good, and another PSA could make one of them the
best. To reproduce voi's ENBS of a trial, give half its cost per
participant, which it multiplies by `n`, the size of each group, and its
population, which it discounts continuously
(`pex_population(continuous = TRUE)`).

With `smooth = TRUE`, the ENBS is smoothed over the sizes, which needs
four sizes or more, as voi's `enbs(smooth = TRUE)` does: a penalized
cubic regression spline of the ENBS on the logarithm of the size, with
at most six knots (one fewer than the sizes) at evenly spaced sizes and
its penalty chosen by generalized cross-validation. The best size is
then the whole number of people, from the smallest size to the largest,
with the highest smoothed ENBS, and the sizes near it are read off the
same curve: smoothing finds a best size between those estimated and
through the noise of their estimates. (voi fits a thin plate spline of
the ENBS on the size itself, with mgcv, so its smoothed best size
differs a little.)

A cost is known unless given a 95% interval (`setup_cost_range`,
`cost_per_person_range`). With known costs, an EVSI with standard errors
(`pex_evsi(se = TRUE)`) gives the ENBS's. An uncertain cost is taken as
normal, with a standard deviation of its interval's width over 2 x 1.96
(voi divides by 4, which makes it 2% smaller), and the costs as
independent of each other and of the EVSI's estimate. Only an interval's
width is used, the cost being the mean, so an interval that is far from
symmetric about its cost is not reproduced. The standard deviation of
the ENBS of a size is then the square root of the sum of the squares of
those of the setup cost, of the cost of the people in the study and of
the population EVSI (its standard error, where there is one), and the
probability that a study of that size is worth its cost is that of an
ENBS above 0 under a normal distribution with that standard deviation,
as voi's `enbs()` works them out. With `costs = "lognormal"` (D415), an
uncertain cost is instead log-normal, its median the cost given and its
spread the interval's width on the log scale, log(upper / lower) / (2 x
1.96), so that it cannot fall below 0 and is skewed as study budgets
are: the ENBS takes each cost's mean, above its median, and the standard
deviation of the ENBS and the probability that a study is worth its cost
come from 100,000 draws of the costs and of the EVSI's estimate, with
the seed `seed`.

An EVSI estimated elsewhere, such as by voi's `evsi()` with its moment
matching or importance sampling, which
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) does not
offer, is given as a data frame of the sizes `n` and the EVSI per person
`evsi`, with standard errors `se` if known, together with `wtp`, the
threshold it was estimated at, and `groups`, the number of groups of `n`
people in the study (voi's `n` is the size of each group). voi's result
at several thresholds has their column `k`, whose rows at `wtp` are
taken. Such an ENBS has the design `"given"`, without the EVSI's EVPI
and EVPPI, so
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) and
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md),
which check an ENBS against their PSA, do not take it.

## References

Ades AE, Lu G, Claxton K. Expected value of sample information
calculations in medical decision modeling. Med Decis Making.
2004;24(2):207-227.
[doi:10.1177/0272989X04263162](https://doi.org/10.1177/0272989X04263162)

## See also

[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md),
[`pex_plot_enbs()`](https://pexeasy.ipen.page/reference/pex_plots.md)

## Examples

``` r
psa <- pex_run_psa(pex_example("thr"), n_sim = 2000, seed = 1)
ev <- pex_evsi(psa, "u_successP", "normal_known", sd = 0.2, wtp = 2200)
# 40,000 operations a year for 10 years, discounted at 3.5% a year
en <- pex_enbs(ev, setup_cost = 100000, cost_per_person = 500,
               population = pex_population(40000, years = 10))
en
#> Expected net benefit of sampling (ENBS) at 2,200 per QALY
#> Study: the mean of measurements of 'u_successP', each with a standard deviation of 0.2
#> Population 344,307.5; the study costs 100,000 to set up and 500 per person
#> 
#>  People Population EVSI Study cost      ENBS
#>      10         383,632    105,000   278,632
#>      25         787,297    112,500   674,797
#>      50       1,087,712    125,000   962,712
#>     100       1,334,794    150,000 1,184,794
#>     250       1,555,694    225,000 1,330,694
#>     500       1,651,071    350,000 1,301,071
#>   1,000       1,706,635    600,000 1,106,635
#> 
#> The best of these sizes is 250 people (ENBS 1,330,694).
#> The smallest and largest sizes with an ENBS within 5% of it are 250 and 500 people.
pex_plot_enbs(en, currency = "GBP")

# The same costs, uncertain: the probability that each size is worth its
# cost, with bands around the cost and the ENBS
unsure <- pex_enbs(ev, setup_cost = 100000, cost_per_person = 500,
                   population = pex_population(40000, years = 10),
                   setup_cost_range = c(60000, 140000),
                   cost_per_person_range = c(300, 700))
unsure
#> Expected net benefit of sampling (ENBS) at 2,200 per QALY
#> Study: the mean of measurements of 'u_successP', each with a standard deviation of 0.2
#> Population 344,307.5; the study costs 100,000 (95% interval 60,000 to 140,000) to set up and 500 (95% interval 300 to 700) per person
#> 
#>  People Population EVSI Study cost      ENBS Standard deviation of the ENBS
#>      10         383,632    105,000   278,632                         20,434
#>      25         787,297    112,500   674,797                         20,567
#>      50       1,087,712    125,000   962,712                         21,037
#>     100       1,334,794    150,000 1,184,794                         22,817
#>     250       1,555,694    225,000 1,330,694                         32,670
#>     500       1,651,071    350,000 1,301,071                         54,952
#>   1,000       1,706,635    600,000 1,106,635                        104,064
#>  Probability worth its cost
#>                        >99%
#>                        >99%
#>                        >99%
#>                        >99%
#>                        >99%
#>                        >99%
#>                        >99%
#> 
#> The best of these sizes is 250 people (ENBS 1,330,694).
#> The smallest and largest sizes with an ENBS within 5% of it are 250 and 500 people.
#> The probability that a study of 250 people is worth its cost is >99%.
pex_plot_enbs(unsure, currency = "GBP")

# Smoothed over the sizes: the best size between those estimated
pex_enbs(ev, setup_cost = 100000, cost_per_person = 500,
         population = pex_population(40000, years = 10), smooth = TRUE)
#> Expected net benefit of sampling (ENBS) at 2,200 per QALY
#> Study: the mean of measurements of 'u_successP', each with a standard deviation of 0.2
#> Population 344,307.5; the study costs 100,000 to set up and 500 per person
#> 
#>  People Population EVSI Study cost      ENBS Smoothed ENBS
#>      10         383,632    105,000   278,632       278,663
#>      25         787,297    112,500   674,797       674,554
#>      50       1,087,712    125,000   962,712       963,371
#>     100       1,334,794    150,000 1,184,794     1,184,038
#>     250       1,555,694    225,000 1,330,694     1,331,218
#>     500       1,651,071    350,000 1,301,071     1,300,774
#>   1,000       1,706,635    600,000 1,106,635     1,106,716
#> 
#> Smoothed over the sizes, the best size is 315 people (smoothed ENBS 1,338,614).
#> The smallest and largest sizes with a smoothed ENBS within 5% of it are 151 and 576 people.
# An EVSI estimated elsewhere, as voi's evsi() gives it (made-up values,
# per person), of trials of two groups of n people each
given <- data.frame(n = c(50, 100, 200, 400), evsi = c(0.8, 1.2, 1.5, 1.6))
pex_enbs(given, setup_cost = 100000, cost_per_person = 500,
         population = pex_population(40000, years = 10), wtp = 20000,
         groups = 2)
#> Expected net benefit of sampling (ENBS) at 20,000 per QALY
#> Study: one whose EVSI was estimated outside PExEasy
#> Population 344,307.5; the study costs 100,000 to set up and 500 per person (two groups of each size)
#> 
#>  People per group Population EVSI Study cost    ENBS
#>                50         275,446    150,000 125,446
#>               100         413,169    200,000 213,169
#>               200         516,461    300,000 216,461
#>               400         550,892    500,000  50,892
#> 
#> The best of these sizes is 200 people per group (ENBS 216,461).
#> The smallest and largest sizes with an ENBS within 5% of it are 100 and 200 people per group.
```
