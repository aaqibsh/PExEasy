# Cost-effectiveness alongside a trial

The cost-effectiveness of a trial's arms from each patient's costs and
QALYs (D314): the mean costs and QALYs of each arm, with the QALYs
adjusted for baseline utility by regression where `baseline` is given
(Manca et al., 2005), and a non-parametric bootstrap within arms
(Briggs, Wonderling and Mooney, 1997) for their uncertainty. The
bootstrap's means are returned as a PSA made elsewhere
([`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md)), so the
acceptability curve, the cost-effectiveness plane and the value of
information work on them as on any PSA.

## Usage

``` r
pex_trial_cea(
  data,
  group,
  cost,
  qaly,
  baseline = NULL,
  comparator = NULL,
  n_boot = 1000,
  seed = 1,
  wtp = 20000,
  currency = "GBP"
)
```

## Arguments

- data:

  A data frame with a row per patient.

- group, cost, qaly:

  The names of the columns of the arm, the total cost and the QALYs (for
  example from
  [`pex_qaly_auc()`](https://pexeasy.ipen.page/reference/pex_qaly_auc.md)).

- baseline:

  The name of the column of baseline utility, to adjust the QALYs for,
  or `NULL`.

- comparator:

  The arm the others are compared with; the first arm in the data by
  default.

- n_boot:

  The number of bootstrap samples.

- seed:

  The random seed of the bootstrap.

- wtp, currency:

  The willingness to pay per QALY and the currency of the PSA made from
  the bootstrap.

## Value

A `pex_trial_cea` object: `estimate`, a data frame with each arm's
number of patients, mean cost and (adjusted) mean QALYs, the increments
against the comparator with 95% percentile intervals from the bootstrap,
and the ICER; and `psa`, the bootstrap as a `pex_psa` object.

## References

Briggs AH, Wonderling DE, Mooney CZ. Pulling cost-effectiveness analysis
up by its bootstraps: a non-parametric approach to confidence interval
estimation. Health Econ. 1997;6(4):327-340.

Ramsey SD, Willke RJ, Glick H, et al. Cost-effectiveness analysis
alongside clinical trials II - an ISPOR Good Research Practices Task
Force report. Value Health. 2015;18(2):161-172.
[doi:10.1016/j.jval.2015.02.001](https://doi.org/10.1016/j.jval.2015.02.001)

## See also

[`pex_qaly_auc()`](https://pexeasy.ipen.page/reference/pex_qaly_auc.md),
[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md)

## Examples

``` r
set.seed(1)
d <- data.frame(arm = rep(c("Usual care", "New"), each = 60),
                cost = c(rgamma(60, 4, 0.004), rgamma(60, 4, 0.0033)),
                baseline = runif(120, 0.5, 0.8))
d$qaly <- 0.3 + 0.8 * d$baseline + ifelse(d$arm == "New", 0.04, 0) +
  rnorm(120, 0, 0.05)
x <- pex_trial_cea(d, "arm", "cost", "qaly", baseline = "baseline",
                   n_boot = 200)
x
#> Cost-effectiveness alongside a trial: 200 bootstrap samples, QALYs adjusted for baseline utility
#>         Arm  N  Cost  QALYs Incremental cost (95% CI)
#>  Usual care 60   942 0.8193                          
#>         New 60 1,186 0.8728           244 (64 to 409)
#>  Incremental QALYs (95% CI)  ICER
#>                                  
#>   0.0535 (0.0329 to 0.0709) 4,568
pex_ceac(x$psa, wtp = c(0, 20000, 50000))
#>     wtp   strategy prob optimal
#> 1     0 Usual care    1    TRUE
#> 2     0        New    0   FALSE
#> 3 20000 Usual care    0   FALSE
#> 4 20000        New    1    TRUE
#> 5 50000 Usual care    0   FALSE
#> 6 50000        New    1    TRUE
```
