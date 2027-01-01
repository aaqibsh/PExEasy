# Build a simulation from an event log

Builds a patient-level simulation from records of patient, activity and
time (item 249), as process mining does: each activity becomes an event;
after an activity, the next one is drawn with the chances seen in the
log (or the patient leaves, as those whose records end there did), and
the time to it is drawn from a distribution fitted to the times seen
between the two. The first activity is drawn with the shares that
patients' records begin with, at time 0. Visit records give Markov
transitions in
[`pex_multistate_data()`](https://pexeasy.ipen.page/reference/pex_multistate_data.md);
this builds the simulation instead.

## Usage

``` r
pex_simulation_from_log(
  log,
  patient = "patient",
  activity = "activity",
  time = "time",
  distribution = c("exponential", "weibull", "lognormal"),
  costs = NULL,
  utilities = NULL,
  min_n = 5L,
  patients = 1000L,
  name = "A simulation from an event log"
)
```

## Arguments

- log:

  A data frame with a row per record.

- patient, activity, time:

  The names of the columns of the patient, the activity and its time: a
  number of years, or a date, which is counted in years (365.25 days).

- distribution:

  The distribution of the times between activities: `"exponential"`,
  `"weibull"` or `"lognormal"`.

- costs:

  The cost of each activity, a named numeric vector, or `NULL`.

- utilities:

  The utility after each activity, a named numeric vector, or `NULL` for
  1 (QALYs are then the years in the records' process).

- min_n:

  The fewest times of a pair for a Weibull or lognormal fit.

- patients:

  The simulation's patients in each strategy.

- name:

  The model's name.

## Value

A `pex_model` of type `"des"` with one strategy, `"Observed"`, and the
attribute `transitions`: each pair's `from`, `to` (blank: the patient
leaves), `n`, `probability`, `distribution` and `mean_time`.

## Details

The chances after each activity are a Dirichlet group whose counts are
those of the log (`dirichlet`), so the PSA varies them with the log's
size, and an exponential mean time has a gamma distribution with the
standard error of a mean of exponential times, mean / sqrt(n). Weibull
and lognormal times are fitted by maximum likelihood when a pair has at
least `min_n` times, all above 0, and are fixed; other pairs take the
exponential. Costs per activity are counted when it happens, and an
activity's utility holds until the next. Each activity's count is an
outcome in its own units (`n_<activity>`), to compare with the log.

## Examples

``` r
set.seed(2)
n <- 60
log <- data.frame(patient = rep(seq_len(n), each = 3),
                  activity = rep(c("referral", "clinic", "surgery"), n),
                  time = c(t(cbind(0, rexp(n, 8), 0))))
log$time <- ave(log$time, log$patient, FUN = cumsum)
late <- log$activity == "surgery"
log$time[late] <- log$time[late] + rexp(n, 4)
m <- pex_simulation_from_log(log, costs = c(clinic = 150, surgery = 4000))
attr(m, "transitions")
#>       from      to  n probability distribution mean_time
#> 1 referral  clinic 60           1  exponential 0.1367939
#> 2   clinic surgery 60           1  exponential 0.2443422
#> 3  surgery         60           1                     NA
```
