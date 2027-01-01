# The best policy when the state is hidden: a partially observable Markov decision process

Like [`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md),
chooses a strategy at each cycle of a Markov cohort model, but for when
the health state is not seen (item 262): what is seen at the end of each
cycle is an observation, such as a test result, whose chances depend on
the state reached. The policy chooses by the belief, the probabilities
of the states given everything seen so far, which Bayes' rule updates
after each cycle. Strategies can test differently: with a matrix of
chances per strategy, the observation at the end of a cycle comes from
the strategy used in it, and a strategy without a test has one
observation, which tells nothing.

## Usage

``` r
pex_pomdp(
  model,
  observe,
  wtp = NULL,
  strategies = NULL,
  default = NULL,
  start = NULL,
  beliefs = 300,
  simulate = 10000,
  seed = 1
)
```

## Arguments

- model:

  A Markov cohort model (`type = "markov"`) without tunnels (formulas of
  the time in a state).

- observe:

  What is seen at the end of each cycle: a matrix with a row per state,
  named by the states, and a column per observation, named by the
  observations, each row the chances of the observations in that state
  (adding up to 1); a data frame with a column `state` and a column per
  observation; or a list of these named by the strategies, one for each.
  Dead states left out are seen as themselves.

- wtp:

  The willingness to pay per QALY; the model's by default.

- strategies:

  The strategies to choose from; all by default.

- default:

  The strategy followed in the other states and on ties; the first of
  `strategies` by default.

- start:

  The strategy whose starting shares the values are counted from; the
  first of `strategies` by default.

- beliefs:

  The number of beliefs at which the policy is worked out in each cycle,
  besides the states themselves: more give a better policy and take
  longer.

- simulate:

  The number of people whose beliefs are followed to value the policy
  once the cohort's distinct beliefs are too many to follow.

- seed:

  The seed of the random numbers that choose the beliefs and the people,
  or `NULL`.

## Value

A `pex_pomdp`: `values`, the cost, QALYs and net benefit per person of
the policy (with the standard error of its net benefit), of the best
policy if the state were seen, and of each strategy followed throughout;
`first`, the strategy chosen at the start; `shares`, the share of the
living on each strategy in each cycle; `trace`, the shares in each state
under the policy; `alpha` and `alpha_strategy`, the plans per cycle (a
belief's strategy is that of the plan with the largest sum of the belief
times the plan); `exact`, whether the value is exact; `bound`, the value
of the plan chosen at the start, which the policy's value is at least;
and `check`, the largest difference between a strategy followed
throughout and the engine's results and, when the value is exact,
between the value from the plans and the values summed directly; and
`seed`. [`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws
the policy as a map of the belief and the cycle when two states can be
confused, and the shares on each strategy otherwise.

## Details

The policy is worked out by point-based value iteration (Pineau et al.
2003), from the last cycle back to the first, at a set of beliefs in
each cycle: each state for sure, a grid over the states that the
observations can confuse, and beliefs reached from the start, first by
choosing strategies at random and then by following the first policy
found. Each of its plans has an exact value and the plans that follow
one strategy throughout are kept, so the policy is worth at least the
best strategy followed throughout; it is the exact best policy when the
observations show the state. More `beliefs` give a policy closer to the
best one.

The policy's value is that of its plan at the start, which is exact,
plus what its later choices gain over the plan's own next steps, never
less: summed over the cohort's beliefs while they are few (up to
`simulate`, and at least 20,000), then averaged over `simulate` people
drawn from them, with a standard error, small as the gains are. The best
policy if the state were seen
([`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md) with a
choice in every state) bounds it from above: the difference is the value
of knowing the state. The values per cycle are the engine's, as in
[`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md), with its
within-cycle correction, discounting and values at the start. The first
choice is made from the starting shares, before anything is seen.

## References

Kaelbling LP, Littman ML, Cassandra AR. Planning and acting in partially
observable stochastic domains. *Artificial Intelligence*.
1998;101(1-2):99-134.

Pineau J, Gordon G, Thrun S. Point-based value iteration: an anytime
algorithm for POMDPs. In: *Proceedings of the 18th International Joint
Conference on Artificial Intelligence*. 2003:1025-1032.

Ayer T, Alagoz O, Stout NK. A POMDP approach to personalize mammography
screening decisions. *Operations Research*. 2012;60(5):1019-1034.

## See also

[`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md),
[`pex_rl()`](https://pexeasy.ipen.page/reference/pex_rl.md)

## Examples

``` r
# The Sick-Sicker model when a test tells Sick from Sicker 4 times in 5
seen <- rbind(Healthy = c(well = 1, ill = 0, worse = 0),
              Sick = c(well = 0, ill = 0.8, worse = 0.2),
              Sicker = c(well = 0, ill = 0.2, worse = 0.8))
policy <- pex_pomdp(pex_example("sick_sicker"), seen, beliefs = 60)
policy
#> Best policy when the state is hidden, at a willingness to pay of 100,000 per QALY
#> (partially observable Markov decision process: 75 cycles, 4 strategies, 4 things that can be seen)
#> 
#>                              option     cost   qalys net_benefit
#>       Best policy with what is seen 245455.4 23.7276     2127300
#>  Best policy if the state were seen 241157.7 23.8092     2139763
#>                                 SoC 154535.4 21.3465     1980111
#>                                   A 289954.7 22.1490     1924947
#>                                   B 263883.9 22.8417     2020285
#>                                  AB 385650.6 23.8117     1995517
#> 
#> Seeing the state would be worth 12,462.81 more per person; what is seen gives 107,015.5 more than the best strategy followed throughout.
#> At the start: A.
#> Share of the living on each strategy, by cycle:
#>  cycle SoC    A  B  AB
#>      1  0% 100% 0%  0%
#>     16 15%  64% 2% 20%
#>     31 28%  53% 2% 17%
#>     45 37%  47% 1% 14%
#>     60 44%  41% 1% 13%
#>     75 55%  45% 0%  0%
#> 
#> The policy was worked out at up to 60 beliefs per cycle; its value is from 10,000 people's beliefs (standard error 0.12).
#> A strategy followed throughout matches the engine to 5.8e-11.
plot(policy)
```
