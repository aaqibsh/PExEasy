# Set a drug's price terms: discounts, agreements and generic prices

Writes the terms of a price agreement and a later generic price into the
formulas that use a cost parameter (D276): a confidential discount, free
doses in the first years or after some years (a dose cap), a refund for
the patients who do not respond, and a price drop when the patent ends.
Each term becomes a parameter, such as `c_drug_discount`, so that the
one-way, threshold and probabilistic analyses can vary it, and each use
of the cost in the state values (and in values at the start or on
arriving) becomes `(c_drug * (1 - c_drug_discount) * ...)`. Calculations
that use it are rewritten too.

## Usage

``` r
pex_set_price_terms(
  model,
  parameter,
  discount = 0,
  free_first = 0,
  free_after = Inf,
  refund = 0,
  refund_years = 0,
  generic_year = Inf,
  generic_drop = 0,
  strategy = NULL
)
```

## Arguments

- model:

  A Markov or partitioned survival model.

- parameter:

  The cost parameter, such as `"c_drug"`.

- discount:

  The share taken off the price, such as 0.25.

- free_first:

  Years from the start in which the drug is free.

- free_after:

  Years after which the drug is free (a dose cap).

- refund, refund_years:

  The share of the cost refunded in the first `refund_years`, such as
  the share of patients who do not respond when their response is
  assessed.

- generic_year, generic_drop:

  The year from which the generic price applies and the share by which
  the price falls then.

- strategy:

  The strategies whose values are rewritten; by default all.
  Calculations are rewritten only when every strategy is.

## Value

The model with the new parameters and rewritten formulas.

## Details

Time is the model's time from the start, in years, at the start of each
cycle. For a drug given from the start this is the time on treatment
and, for the generic price, the calendar time; a drug started later,
such as a second line, needs the time in its state instead
(`time_in_state`).

## See also

[`pex_drug_cost()`](https://pexeasy.ipen.page/reference/pex_drug_cost.md),
[`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)

## Examples

``` r
m <- pex_example("hiv")
m2 <- pex_set_price_terms(m, "c_lami", discount = 0.2, free_after = 2)
m2$state_values[m2$state_values$value == "drug", ][1:2, ]
#>      strategy         state value expression
#> 3 Monotherapy   CD4 200-500  drug     c_zido
#> 6 Monotherapy CD4 below 200  drug     c_zido
```
