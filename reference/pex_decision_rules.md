# Decision rules and risk attitudes over a tree's paths

Ranks the strategies of a decision tree by rules other than the expected
value (item 184): the worst outcome on any path that people take
(maximin, the cautious choice), the best (maximax), the largest regret
(minimax regret: the strategies share the tree, so at each end node that
anyone reaches, a strategy's regret is how much worse its outcome there
is than the best strategy's), and, with a risk tolerance, the certainty
equivalent of an exponential utility, the sure value a decision maker
who dislikes risk would take instead of the strategy's spread of
outcomes (Raiffa 1968): -R log(sum p exp(-x / R)) for outcomes x with
chances p and risk tolerance R. A larger R is closer to indifference to
risk, where the certainty equivalent is the expected value.

## Usage

``` r
pex_decision_rules(
  model,
  outcome = c("nmb", "qaly", "cost"),
  wtp = NULL,
  risk_tolerance = NULL
)
```

## Arguments

- model:

  A decision tree.

- outcome:

  `"nmb"` (net monetary benefit at `wtp`), `"qaly"` or `"cost"` (less is
  better: the rules take minus the cost).

- wtp:

  The threshold of the net monetary benefit; by default the model's.

- risk_tolerance:

  For the certainty equivalent, the risk tolerance R, in the outcome's
  units; `NULL` for none.

## Value

A data frame with a row per strategy: `expected`, `worst`, `best`,
`regret` (the largest, as a positive amount) and, with a risk tolerance,
`certainty_equivalent`, in the outcome's units (costs as costs);
attribute `choice`, the strategy each rule picks.

## References

Raiffa H. Decision analysis: introductory lectures on choices under
uncertainty. Addison-Wesley; 1968.

## See also

[`pex_risk_profile()`](https://pexeasy.ipen.page/reference/pex_risk_profile.md),
[`pex_tree_rollback()`](https://pexeasy.ipen.page/reference/pex_tree_rollback.md)

## Examples

``` r
r <- pex_decision_rules(pex_example("migraine_tree"), "cost")
r
#>              strategy  expected   worst  best regret
#> 1         Sumatriptan 22.058057 1172.26 16.10  29.56
#> 2 Caffeine-Ergotamine  4.714972 1157.48  1.32   0.00
attr(r, "choice")
#>              expected               maximin               maximax 
#> "Caffeine-Ergotamine" "Caffeine-Ergotamine" "Caffeine-Ergotamine" 
#>        minimax_regret 
#> "Caffeine-Ergotamine" 
```
