# Bootstrap of an adjustment for treatment switching

Repeats an adjustment for treatment switching
([`pex_rpsftm()`](https://pexeasy.ipen.page/reference/pex_rpsftm.md),
[`pex_two_stage()`](https://pexeasy.ipen.page/reference/pex_two_stage.md)
or [`pex_ipcw()`](https://pexeasy.ipen.page/reference/pex_ipcw.md)) on
resamples of the patients, drawn with replacement within each arm, for
95% percentile intervals of the hazard ratio of the experimental arm
against the control arm without switching and of the method's own
estimate (psi, or the time ratio of switching), as NICE DSU Technical
Support Document 16 advises (L44): an interval from one stage alone
leaves out the uncertainty of the other.

## Usage

``` r
pex_switching_bootstrap(x, n = 500L, seed = 12345L, progress = NULL)

# S3 method for class 'pex_switching_bootstrap'
print(x, ...)
```

## Arguments

- x:

  The result of
  [`pex_rpsftm()`](https://pexeasy.ipen.page/reference/pex_rpsftm.md),
  [`pex_two_stage()`](https://pexeasy.ipen.page/reference/pex_two_stage.md)
  or [`pex_ipcw()`](https://pexeasy.ipen.page/reference/pex_ipcw.md).

- n:

  Number of resamples.

- seed:

  Seed of the random numbers, or `NULL` to use the current ones.

- progress:

  Optional function of the resample's number and `n`, called after each
  resample.

- ...:

  Not used.

## Value

A list of class `pex_switching_bootstrap`: `method`, `table` (each
quantity's estimate and 95% percentile interval), `samples` (the
resamples' estimates) and `failed` (resamples on which the method did
not run, left out).

## See also

[`pex_rpsftm()`](https://pexeasy.ipen.page/reference/pex_rpsftm.md),
[`pex_two_stage()`](https://pexeasy.ipen.page/reference/pex_two_stage.md),
[`pex_ipcw()`](https://pexeasy.ipen.page/reference/pex_ipcw.md)

## Examples

``` r
set.seed(1)
n <- 300
d <- data.frame(arm = rep(c("control", "new"), each = n / 2))
d$progression <- rweibull(n, 1.2, ifelse(d$arm == "new", 2, 1.4))
d$switched <- d$arm == "control" & runif(n) < 0.5
death <- d$progression + rweibull(n, 1.1, 1.5) * ifelse(d$switched, 1.6, 1)
d$time <- pmin(death, 6)
d$event <- as.numeric(death <= 6)
d$progression[d$progression >= d$time] <- NA
d$switched <- d$switched & !is.na(d$progression)
x <- pex_two_stage(d, "time", "event", "arm", "new", "progression",
                   "switched")
pex_switching_bootstrap(x, n = 50)
#> Bootstrap of the two-stage adjustment for treatment switching: 50 resamples
#>      quantity estimate lower  upper
#>  hazard ratio    0.552 0.424 0.6945
#>    time ratio    1.838 1.367 2.3942
```
