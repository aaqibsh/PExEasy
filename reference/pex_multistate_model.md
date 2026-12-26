# A cohort model from fitted multi-state moves

Builds the Markov cohort model of the moves that
[`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md)
fitted (item 138): its states are the data's, each move's probability in
a cycle comes from its curve, the ways out of a state compete within
each cycle
([`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)),
and the curves' parameters, correlations and distributions come with
them
([`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)),
so that the model's DSA and PSA vary them. Every alive state has a
utility of 1, so that QALYs are life years; add costs and utilities to
make it a model of cost-effectiveness. A semi-Markov model (clock
`"reset"`) tracks the time in each state with tunnel states.

## Usage

``` r
pex_multistate_model(
  fits,
  distributions = NULL,
  initial = NULL,
  dead = NULL,
  cycle_length = 1/12,
  n_cycles = 240L,
  name = "Multi-state model"
)
```

## Arguments

- fits:

  The result of
  [`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md).

- distributions:

  The distribution of each move: `NULL` for each move's converged
  distribution of lowest AIC, one distribution for every move, or a
  character vector named by the moves' curve names
  (`fits$transitions$name`), the others taking the lowest AIC.

- initial:

  The state everyone starts in (the first state of the data by default),
  or the shares that start in each state, a numeric vector named by the
  states.

- dead:

  The states that are death, whose time counts towards no life years: by
  default every state with no way out.

- cycle_length, n_cycles:

  The model's cycle length in years and number of cycles.

- name:

  The model's name.

## Value

A Markov model, with the attribute `fits`, the curve of each move.

## See also

[`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md)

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
  data.frame(from = "Well", to = "Ill", start = 0, stop = first,
             status = as.numeric(first == ill)),
  data.frame(from = "Well", to = "Dead", start = 0, stop = first,
             status = as.numeric(first == die)),
  data.frame(from = "Ill", to = "Dead", start = first,
             stop = pmin(after, cens), status = as.numeric(after <= cens))[
               first == ill, ])
fits <- pex_fit_multistate(ms, "from", "to", "start", "stop", "status",
                           distributions = c("exponential", "weibull"))
model <- pex_multistate_model(fits, n_cycles = 120)
pex_run(model)$summary
#>   strategy cost     qaly       ly cost_undisc qaly_undisc ly_undisc
#> 1      All    0 4.265816 4.265816           0    4.265816  4.265816
```
