# Headroom: the highest price that could be cost-effective

For early health technology assessment (D265), the value-based price of
a strategy as the model has it and its headroom: the value-based price
if the strategy worked as well as it possibly could, with the parameters
in `best` set to their best values, such as a hazard ratio of 0 or a
cure rate of 1 (Cosh et al. 2007). No price above the headroom can be
cost-effective at that threshold, whatever the evidence later shows.
Both come from the base case: the price that makes the strategy's net
monetary benefit equal to the best of the others', with costs linear in
the price (checked as in
[`pex_price_curve()`](https://pexeasy.ipen.page/reference/pex_price_curve.md)).

## Usage

``` r
pex_headroom(model, parameter, best = NULL, strategy = NULL, wtp = NULL)
```

## Arguments

- model:

  A Markov, partitioned survival or decision tree model.

- parameter:

  The name of the parameter that is the price.

- best:

  A named numeric vector of the parameters' best values, for the
  headroom; `NULL` gives the value-based price only.

- strategy:

  The strategy priced; by default the only one whose costs change with
  the price.

- wtp:

  One or more thresholds per QALY; by default the model's.

## Value

A data frame with `wtp`, `value_based_price`, `headroom` (`NA` without
`best`), `qaly_gain` and `qaly_gain_best` (the strategy's QALYs minus
the best of the others' as the model has it, and with `best`), and the
attributes `parameter`, `strategy`, `best`, `base_price` and `currency`.

## References

Cosh E, Girling A, Lilford R, McAteer H, Young T (2007). Investing in
new medical technologies: a decision framework. *Journal of Commercial
Biotechnology* 13: 263-271.

## See also

[`pex_price_curve()`](https://pexeasy.ipen.page/reference/pex_price_curve.md)

## Examples

``` r
pex_headroom(pex_example("hiv"), "c_lami", best = c(rr_comb = 0),
             wtp = c(20000, 30000))
#>     wtp value_based_price headroom qaly_gain qaly_gain_best
#> 1 20000          9236.986 18791.93 0.9461822       1.927448
#> 2 30000         14447.174 29304.94 0.9461822       1.927448
```
