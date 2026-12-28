# More ready-made pieces: screening, stopping rules and tunnels

Three more pieces of cohort models (item 237), added with their
parameters and formulas in one step, as
[`pex_add_adverse_event()`](https://pexeasy.ipen.page/reference/pex_add_adverse_event.md)'s
are.

## Usage

``` r
pex_add_screening(
  model,
  strategy,
  healthy,
  missed,
  detected,
  prevalence,
  sensitivity,
  specificity = 1,
  cost_test = 0,
  cost_false_positive = 0,
  name = "screening"
)

pex_add_stopping_rule(
  model,
  strategy,
  at,
  continue = 0,
  categories = character(0),
  hr = NULL
)

pex_add_tunnel(model, state, cycles, to)
```

## Arguments

- model:

  A `pex_model`: a Markov model, or for `pex_add_stopping_rule()` also a
  partitioned survival model.

- strategy:

  The strategies that screen (`pex_add_screening()`), or the strategy
  whose treatment stops (`pex_add_stopping_rule()`).

- healthy, missed, detected:

  The states where the healthy, the patients whose disease screening
  misses (or who are not screened) and those whose disease it finds
  start; three different states.

- prevalence, sensitivity, specificity:

  The share with the disease, and the test's sensitivity and
  specificity.

- cost_test:

  The cost of a test per person screened.

- cost_false_positive:

  The cost of a false positive, such as further tests.

- name:

  The programme's name; its letters and digits make the parameters'
  names.

- at:

  The years after the start at which the treatment stops.

- continue:

  The share who continue the treatment after `at`.

- categories:

  The cost categories of the strategy's values that stop with the
  treatment, such as its drug costs.

- hr:

  The name of the parameter or calculation that holds the treatment's
  hazard ratio, or `NULL`.

- state:

  The state to leave.

- cycles:

  The most cycles spent in the state.

- to:

  The state that all who are left move to.

## Value

The model with the piece added.

## Details

- `pex_add_screening()`: a screening programme before a Markov model.
  The screened strategies' patients start in `detected` (prevalence x
  sensitivity), `missed` (prevalence x (1 - sensitivity)) or `healthy`
  (1 - prevalence); the other strategies' patients with the disease all
  start in `missed`. It adds the parameters `prev_<name>`,
  `sens_<name>`, `spec_<name>`, `c_test_<name>` and `c_fp_<name>`, sets
  every strategy's starting shares (`initial_shares`, replacing those it
  had), and counts at the start, in the cost category `screening`, each
  screened person's test and, for the healthy, the cost of a false
  positive with probability 1 - specificity.

- `pex_add_stopping_rule()`: a strategy's treatment stopped at `at`
  years for all but a share `continue` (those who respond, say). It adds
  the parameters `stop_<strategy>_at` and `stop_<strategy>_continue` and
  the calculation `on_<strategy>`, the share still treated in each cycle
  (read at the middle of the cycle, so the treatment stops in the cycle
  that starts at `at`). The strategy's values in `categories` are
  multiplied by it; with `hr`, in a Markov model, the ratio takes its
  effect only in those still treated: `<hr>_on_<strategy>` = on x hr +
  (1 - on) takes its place in every formula, the cohort's average ratio,
  which leaves out that those who stay on treatment may differ from
  those who stop.

- `pex_add_tunnel()`: a Markov model's state left after at most `cycles`
  cycles: in the last of them, all who have not left otherwise move to
  `to`. It writes the strategies' transitions out of the state with
  `cycle_in_state` (the state is then split into tunnel states, one per
  cycle in it) and sets its `max_cycle_in_state` to at least `cycles`.
  The number of cycles is written in the formulas: change it there.

Parameters added are fixed: give them distributions for the PSA. A piece
that would leave the model with errors it did not have is refused, and
the message names them.

## Examples

``` r
m <- pex_example("hiv")
m <- pex_add_stopping_rule(m, "Combination", at = 2, continue = 0.5,
                           categories = "drug")
pex_run(m)
#> PExEasy base case: HIV: combination versus monotherapy 
#> 
#>  Strategy    Cost   QALYs Life years
#>  Monotherapy 44,663 7.991 7.991     
#>  Combination 45,363 8.937 8.937     
#> 
#> 2 warning(s); see $checks.
#> 
#> Use summary() for incremental results.
s <- pex_example("sick_sicker")
s <- pex_add_tunnel(s, "Sick", cycles = 3, to = "Sicker")
s <- pex_add_screening(s, "AB", healthy = "Healthy", missed = "Sicker",
                       detected = "Sick", prevalence = 0.2,
                       sensitivity = 0.8, specificity = 0.9,
                       cost_test = 50, cost_false_positive = 300)
pex_run(s)
#> PExEasy base case: Sick-Sicker: four treatment strategies 
#> 
#>  Strategy Cost    QALYs  Life years
#>  SoC      204,379 17.662 24.091    
#>  A        373,252 18.148 24.091    
#>  B        377,155 18.090 24.306    
#>  AB       505,816 19.965 24.974    
#> 
#> 4 warning(s); see $checks.
#> 
#> Use summary() for incremental results.
```
