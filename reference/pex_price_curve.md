# The probability of being cost-effective at each price

Prices a strategy from a probabilistic analysis (D264): with the price,
a parameter of the model, set to each value in `prices` in every sample
of `psa` (the other parameters as they were sampled), the probability
that the strategy has the highest net monetary benefit at each threshold
in `wtp`, and the value-based price at each threshold: the price at
which the strategy's expected net benefit equals the best of the
others'.

## Usage

``` r
pex_price_curve(psa, parameter, prices = NULL, wtp = NULL, strategy = NULL)

# S3 method for class 'pex_price_curve'
print(x, ...)

# S3 method for class 'pex_price_curve'
plot(x, ...)
```

## Arguments

- psa:

  A probabilistic analysis of a Markov, partitioned survival or decision
  tree model
  ([`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)).

- parameter:

  The name of the parameter that is the price.

- prices:

  The prices to show; by default 51 from 0 to twice the base case's
  price, or to the highest value-based price if that is higher.

- wtp:

  One or more thresholds per QALY; by default the model's.

- strategy:

  The strategy priced; by default the only one whose costs change with
  the price.

- x:

  A `pex_price_curve` object.

- ...:

  Not used.

## Value

An object of class `pex_price_curve`: `curve` (a data frame of `wtp`,
`price` and `probability`), `vbp` (a data frame of `wtp`,
`value_based_price`, the expected net benefit's, and `price_50`, the
price at which the probability is 50%, `NA` where the curve does not
cross it), `parameter`, `strategy`, `base_price`, `currency` and `n_sim`
(the samples).

## Details

The samples are run again at two prices, the base case's and twice it
(or 0 and 1 for a base price of 0), and each sample's costs at any other
price are read on the line through them: costs are linear in a price, as
in \\C = a + b p\\. A run of the base case at a third price checks that
the model's costs are linear in this parameter, and the QALYs must not
change with it.

## See also

[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
[`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)

## Examples

``` r
# \donttest{
psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
x <- pex_price_curve(psa, "c_lami", wtp = c(20000, 30000))
x$vbp
#>     wtp value_based_price price_50
#> 1 20000          9218.915   9327.9
#> 2 30000         14350.615  14488.6
plot(x)

# }
```
