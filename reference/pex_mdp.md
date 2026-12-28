# The best policy: a strategy for each state and cycle

Solves a Markov cohort model as a Markov decision process (item 146):
for each health state and each cycle, the strategy whose next step gives
the most expected net monetary benefit from then on, at a
willingness-to-pay threshold. A strategy chosen in a state for a cycle
brings that state's row of its transitions and its costs and QALYs for
the cycle, so the policy can mix the strategies: for example start a
treatment only in a later state, or stop it after some years. The model
itself is not changed; its usual comparison of strategies stays the main
result, and the policy shows what timing would be best.

## Usage

``` r
pex_mdp(
  model,
  wtp = NULL,
  strategies = NULL,
  states = NULL,
  default = NULL,
  start = NULL
)
```

## Arguments

- model:

  A Markov cohort model (`type = "markov"`) without tunnels (formulas of
  the time in a state).

- wtp:

  The willingness to pay per QALY; the model's by default.

- strategies:

  The strategies to choose from; all by default.

- states:

  The states in which a choice is made; all but the dead states by
  default.

- default:

  The strategy followed in the other states and on ties; the first of
  `strategies` by default.

- start:

  The strategy whose starting shares the values are counted from; the
  first of `strategies` by default.

## Value

A `pex_mdp`: `policy`, a row per state and cycle with the chosen
strategy and its `margin` (how much more net benefit per person it gives
from that cycle on than the next best strategy); `map`, the chosen
strategies as a matrix of states by cycles; `values`, the cost, QALYs
and net benefit per person of the policy and of each strategy followed
throughout; `trace`, the shares in each state under the policy; and
`check`, the largest difference between a strategy followed throughout
and the engine's results for it.
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the
policy as a map.

## Details

The policy comes from backward induction (Bellman's dynamic
programming): from the last cycle back to the first, each state's value
is the most, over the strategies, of the cycle's net benefit plus the
value of where its transitions lead. The values per cycle and state are
the engine's, with its within-cycle correction, discounting, values at
the start and on entering a state, and the general population's
mortality and utilities, so a policy that follows one strategy
everywhere gives that strategy's results (`check`). States in which no
choice is made follow `default`. Ties go to `default`, then to the first
strategy.

## References

Bellman R. *Dynamic Programming*. Princeton University Press; 1957.

Alagoz O, Hsu H, Schaefer AJ, Roberts MS. Markov decision processes: a
tool for sequential decision making under uncertainty. *Medical Decision
Making*. 2010;30(4):474-483.

## See also

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md),
[`pex_optimize()`](https://pexeasy.ipen.page/reference/pex_optimize.md)

## Examples

``` r
# The HIV model's monotherapy or combination therapy, chosen state by state
policy <- pex_mdp(pex_example("hiv"), wtp = 20000)
policy
#> Best policy at a willingness to pay of 20,000 per QALY (Markov decision process, 20 cycles, 2 strategies to choose from)
#> 
#>       option     cost  qalys net_benefit
#>  Best policy 50601.65 8.9374    128146.1
#>  Monotherapy 44663.45 7.9912    115160.7
#>  Combination 50601.65 8.9374    128146.1
#> 
#> The policy gives 0 more net benefit per person than the best strategy followed throughout.
#> 
#> In each state:
#>   CD4 200-500: Combination in cycles 1-2; then Monotherapy in cycles 3-20
#>   CD4 below 200: Combination in cycles 1-2; then Monotherapy in cycles 3-20
#>   AIDS: Combination in cycles 1-2; then Monotherapy in cycles 3-20
#> 
#> A strategy followed throughout matches the engine to 7.3e-12.
plot(policy)
```
