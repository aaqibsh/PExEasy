# Fit the moves of multi-state data

Fits a survival curve to every move between states of multi-state data,
whatever their structure (item 138): illness-death models, models with
recovery, several stages of progression. The data take the long form of
the mstate package (`msprep()`) and of flexsurv's multi-state models: a
row per person and move they could make from the state they are in, with
the time they entered the state (`start`), the time they left it or were
censored (`stop`), and whether they made this move then (`status` 1) or
not (0, they made another move or were censored). Each move is fitted
with
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
the other ways out of the state counted as censoring (cause-specific
hazards), and
[`pex_multistate_model()`](https://pexeasy.ipen.page/reference/pex_multistate_model.md)
builds the cohort model of the fitted moves.

## Usage

``` r
pex_fit_multistate(
  data,
  from,
  to,
  start,
  stop,
  status,
  distributions = .pex_mle_default,
  clock = "reset",
  group = NULL,
  states = NULL,
  unit = "years",
  ...
)
```

## Arguments

- data:

  A data frame in the long form above.

- from, to, start, stop, status:

  The names of the columns of the state the row is in, the state of the
  move, the times of entering and leaving the state (in `unit`, from the
  start of the study) and whether the move was made (1 or `TRUE`) or not
  (0 or `FALSE`).

- distributions:

  The distributions to fit to each move, as in
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).

- clock:

  `"reset"` to fit each move on the time since entering its state (a
  semi-Markov, or clock-reset, model: the model's formulas use
  `time_in_state`), or `"forward"` to fit it on the time since the
  start, each person counted from their entry into the state (a Markov,
  or clock-forward, model, with delayed entry: the formulas use `time`).

- group:

  Optional name of a column of groups, such as the arms of a trial,
  which become the model's strategies.

- states:

  Optional names of the states: a character vector named by the states
  as the data give them (such as
  `c("1" = "Well", "2" = "Ill", "3" = "Dead")`), or one name per state
  in the sorted order of the data's states.

- unit:

  The unit of the times, as in
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).

- ...:

  Other arguments of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  such as `weights`, `covariates` and `at`.

## Value

A list of class `pex_multistate_fits`: `transitions`, a data frame of
the moves (`name`, the curves' name; `from`, `to`, `rows`, `events`),
`fits`, the fits of each move with events (named by `name`), `table`,
each move's distributions with their log-likelihood, AIC and BIC, and
`states`, the states' names.

## See also

[`pex_multistate_model()`](https://pexeasy.ipen.page/reference/pex_multistate_model.md),
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)

## Examples

``` r
set.seed(1)
n <- 300
ill <- rexp(n, 0.3)
die <- rexp(n, 0.1)
cens <- runif(n, 2, 8)
first <- pmin(ill, die, cens)
after <- first + rexp(n, 0.4)
ms <- rbind(
  data.frame(id = 1:n, from = "Well", to = "Ill", start = 0, stop = first,
             status = as.numeric(first == ill)),
  data.frame(id = 1:n, from = "Well", to = "Dead", start = 0, stop = first,
             status = as.numeric(first == die)),
  data.frame(id = 1:n, from = "Ill", to = "Dead", start = first,
             stop = pmin(after, cens), status = as.numeric(after <= cens))[
               first == ill, ])
fits <- pex_fit_multistate(ms, "from", "to", "start", "stop", "status",
                           distributions = c("exponential", "weibull"))
fits
#> Moves of a multi-state model, clock reset (time since entering the state)
#>  Move         Curve       Rows Events Best        AIC  
#>  Well to Ill  m_well_ill  300  187    Weibull     814.1
#>  Well to Dead m_well_dead 300   67    exponential 432.7
#>  Ill to Dead  m_ill_dead  187  112    exponential 460.1
```
