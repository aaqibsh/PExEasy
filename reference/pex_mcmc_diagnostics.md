# Diagnostics of MCMC chains

The split R-hat and the effective sample size of each parameter of
Markov chain Monte Carlo chains (item 216), as Gelman et al. define
them: R-hat compares the variance between and within the chains, each
cut in halves, and is near 1 when they agree (values above 1.01 to 1.05
call for longer runs); the effective sample size says how many
independent draws the correlated draws are worth (at least 100 per chain
is a common aim).

## Usage

``` r
pex_mcmc_diagnostics(x)
```

## Arguments

- x:

  The chains: a Bayesian curve from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  with `bayes`, a calibration from
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  by MCMC, or an array of draws x chains x parameters.

## Value

A data frame with a row per parameter: `parameter`, `mean`, `sd`, `rhat`
and `ess`.

## References

Gelman A, Carlin JB, Stern HS, Dunson DB, Vehtari A, Rubin DB. *Bayesian
Data Analysis*. 3rd edition. Chapman and Hall/CRC; 2013 (sections 11.4,
11.5).

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
[`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)

## Examples

``` r
set.seed(1)
draws <- array(rnorm(4000), c(1000, 2, 2),
               dimnames = list(NULL, NULL, c("a", "b")))
pex_mcmc_diagnostics(draws)
#>   parameter        mean       sd      rhat      ess
#> 1         a -0.01395503 1.037195 0.9994217 2080.264
#> 2         b  0.01601564 1.034629 1.0006794 1865.219
```
