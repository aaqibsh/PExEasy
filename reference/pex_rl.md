# A policy learned by simulation: reinforcement learning

Learns which strategy to choose in each state and cycle of a Markov
cohort model by trial and error (item 262). People are simulated through
the model's cycles in batches, at first choosing strategies at random
and then more and more often the one that has done best so far
(epsilon-greedy), and the value of each strategy in each state and cycle
is learned from what happened to them: after each batch, it is worked
out backward from the last cycle over all the transitions and values
seen so far (batch Q-learning, which gives the best policy for what was
seen). Where a strategy gives the same net benefit in the cycle as
`default` and next states that a chi-squared test cannot tell from the
default's, the two count as the same choice and `default` is kept. With
enough people the learned policy comes close to the best policy, which
[`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md) works out
from the model directly; the comparison shows how close, and the
learning curve how fast. The learned policy's value is exact: its cohort
is followed over the cycles. When the state is hidden,
[`pex_pomdp()`](https://pexeasy.ipen.page/reference/pex_pomdp.md) gives
the best policy by what is seen.

## Usage

``` r
pex_rl(
  model,
  wtp = NULL,
  episodes = 20000,
  batch = 1000,
  explore = c(1, 0.05),
  strategies = NULL,
  default = NULL,
  start = NULL,
  seed = 1,
  check = NULL
)
```

## Arguments

- model:

  A Markov cohort model (`type = "markov"`) without tunnels (formulas of
  the time in a state).

- wtp:

  The willingness to pay per QALY; the model's by default.

- episodes:

  The number of people simulated in all.

- batch:

  The number of people simulated between two updates of the values.

- explore:

  The chance of choosing a strategy at random in the first batch and in
  the last, falling in a straight line in between; one number keeps it
  the same throughout.

- strategies:

  The strategies to choose from; all by default.

- default:

  The strategy followed in the other states and on ties; the first of
  `strategies` by default.

- start:

  The strategy whose starting shares the values are counted from; the
  first of `strategies` by default.

- seed:

  The seed of the random numbers that choose the beliefs and the people,
  or `NULL`.

- check:

  For a simulation, the patients of the check of the learned policy (by
  default `batch`).

## Value

A `pex_rl`: `policy`, a row per state and cycle with the learned
strategy and the number of simulated people who met that choice; `map`,
the strategies as a matrix of states by cycles; `values`, the cost,
QALYs and net benefit per person of the learned policy, of the best
policy and of each strategy followed throughout; `curve`, the learned
policy's net benefit per person after each batch; `regret`, how much
less net benefit per person it gives than the best policy; `agreement`,
the share of the decisions people meet under the best policy at which
the learned strategy is as good as the best one; `check`, as in
[`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md); `choice`,
the learned strategy's number in every state (dead ones too) and cycle;
and `seed`. [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
draws the learning curve, or with `what = "policy"` the policy as a map.
For a simulation, a `pex_rl_sim`: `policy`, a row per strategy and state
with the option checked, the option learned, the decisions met and each
option's mean net benefit; `check`, the cost, QALYs and net benefit per
patient of the policy and of each option taken always, by strategy;
`gain`, the policy's net benefit per patient over the best option taken
always; `curve`, each batch's net benefit per patient; and `table`, the
policy as rows of a model's tables, for
`lookup(policy_<strategy>, state)` in place of `decide()`.

## Details

On a patient-level simulation (survey F08), `pex_rl()` learns the
choices that its formulas leave to
`decide(state, options, default = 1)`: one of `options` choices,
numbered from 1, for the patient's state at a decision point, a whole
number the formula works out, such as
`1 + (age >= 65) + 2 * progressed`;
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) and every
analysis take `default`. Each strategy learns its own choices. Patients
are simulated in batches, each batch a run with its own seed: a decision
is taken at random with the chance `explore`, else the option with the
best mean net benefit so far in its strategy and state, and each
decision's return is its patient's net benefit (Monte Carlo control; the
part before the decision is the same whichever option), exploration
using random numbers of its own. Patients' net benefits vary widely, so
the policy is then checked with `check` new patients: in each strategy
and state each other option is tried with the same patients and random
numbers, and replaces the learned one if its gain in net benefit per
patient is more than twice its standard error; the policy so checked is
compared with each option taken always, with the same random numbers
again. `strategies`, `default` and `start` are for Markov models.

## References

Watkins CJCH, Dayan P. Q-learning. *Machine Learning*.
1992;8(3-4):279-292.

Sutton RS, Barto AG. *Reinforcement Learning: An Introduction*. 2nd ed.
MIT Press; 2018.

## See also

[`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md),
[`pex_pomdp()`](https://pexeasy.ipen.page/reference/pex_pomdp.md)

## Examples

``` r
hiv <- pex_example("hiv")
learned <- pex_rl(hiv, wtp = 20000, episodes = 5000, batch = 500)
learned
#> Policy learned by simulation (reinforcement learning), at a willingness to pay of 20,000 per QALY:
#> 5,000 people in batches of 500, choosing at random 100% of the time at first and 5% at the end
#> 
#>          option     cost  qalys net_benefit
#>  Learned policy 50601.65 8.9374    128146.1
#>     Best policy 50601.65 8.9374    128146.1
#>     Monotherapy 44663.45 7.9912    115160.7
#>     Combination 50601.65 8.9374    128146.1
#> 
#> The learned policy gives 0 less net benefit per person than the best policy.
#> Its choices are as good as the best policy's at 100% of the decisions people meet under the best policy.
#> 
#> In each state:
#>   CD4 200-500: Combination in cycles 1-2; then Monotherapy in cycles 3-20
#>   CD4 below 200: Monotherapy in cycle 1; then Combination in cycle 2; then Monotherapy in cycles 3-20
#>   AIDS: Monotherapy in cycle 1; then Combination in cycle 2; then Monotherapy in cycles 3-20
#> 
#> A strategy followed throughout matches the engine to 7.3e-12.
plot(learned)
```
