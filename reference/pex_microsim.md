# Run a Markov model person by person

Runs a Markov model as a microsimulation (D292): each of `n` people
starts in a state drawn from the starting shares and moves each cycle by
a draw from their own state's row of transition probabilities. Formulas
see each person's own `cycle_in_state` and `time_in_state`, so a risk
that changes with the time spent in a state needs no tunnel states and
no limit on the cycles tracked. Costs, QALYs and life years count as in
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md), with the
start, end or trapezoid correction and the model's discounting, and each
strategy's mean comes with its Monte Carlo standard error.

## Usage

``` r
pex_microsim(model, n = 1000L, seed = 1L)
```

## Arguments

- model:

  A Markov model with transition probabilities.

- n:

  The number of people.

- seed:

  The seed of the draws; the same seed gives the same people.

## Value

A list of class `pex_microsim` with `summary` (each strategy's mean
`cost`, `qaly` and `ly`, discounted and not, and the standard errors
`cost_se`, `qaly_se`) and `people` (each person's totals).

## Details

Transitions given as rates, Simpson's rule, the general population's
floor on death and utilities that fall with age are not run person by
person: the function refuses them.

## See also

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)

## Examples

``` r
ms <- pex_microsim(pex_example("hiv"), n = 2000)
ms$summary
#>      strategy     cost   qaly     ly cost_undisc qaly_undisc ly_undisc  cost_se
#> 1 Monotherapy 44608.50 7.9820 7.9820    63770.55      7.9820    7.9820 502.0350
#> 2 Combination 49370.63 8.7115 8.7115    70295.86      8.7115    8.7115 456.3355
#>     qaly_se
#> 1 0.1064307
#> 2 0.1025421
```
