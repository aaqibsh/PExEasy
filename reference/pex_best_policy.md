# The best choice at each decision of a tree

Runs every policy of a tree's decisions
([`pex_tree_policies()`](https://pexeasy.ipen.page/reference/pex_tree_policies.md))
and gives, for each strategy, the policy with the most net monetary
benefit at a threshold and its choice at each decision node (item 183):
the optimal policy as a table, as decision-analysis software gives it.
[`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
with `reduce = TRUE` draws the reduced tree of a policy, with the chosen
branches only.

## Usage

``` r
pex_best_policy(
  model,
  decisions,
  wtp = NULL,
  outcome = c("nmb", "qaly", "cost")
)
```

## Arguments

- model:

  A decision tree (`type = "decision_tree"`).

- decisions:

  The names of the nodes where a choice is made, each with two branches
  or more.

- wtp:

  The threshold; by default the model's.

- outcome:

  `"nmb"` (net monetary benefit at `wtp`), `"qaly"` (most) or `"cost"`
  (least).

## Value

A data frame with a row per strategy and decision: `strategy`, the best
`policy` (the strategy of the policies' model), `decision`, the chosen
`branch`, and the policy's `cost`, `qaly` and `nmb`; attribute
`policies`, the policies' model.

## See also

[`pex_tree_policies()`](https://pexeasy.ipen.page/reference/pex_tree_policies.md),
[`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)

## Examples

``` r
best <- pex_best_policy(pex_example("migraine_tree"), "Emergency room")
best
#>              strategy                            policy       decision
#> 1         Sumatriptan         Sumatriptan: Relief in ER Emergency room
#> 2 Caffeine-Ergotamine Caffeine-Ergotamine: Relief in ER Emergency room
#>         branch      cost         qaly      nmb
#> 1 Relief in ER 21.980760 0.0011413804 35.08826
#> 2 Relief in ER  4.606372 0.0005511723 22.95225
svg <- pex_diagram_svg(attr(best, "policies"), best$policy[1L], reduce = TRUE)
```
