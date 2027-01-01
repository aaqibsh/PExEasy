# Convert between rates, probabilities and odds

Standard conversions for health economic models. They are vectorised and
are available inside PExEasy formulas.

## Usage

``` r
test_positive(prevalence, sensitivity, specificity)

ppv(prevalence, sensitivity, specificity)

npv(prevalence, sensitivity, specificity)

rate_to_prob(rate, time = 1)

prob_to_rate(prob, time = 1)

rescale_prob(prob, from = 1, to = 1)

median_to_rate(median)

prob_to_odds(prob)

odds_to_prob(odds)

apply_hr(prob, hr)

apply_rr(prob, rr)

apply_or(prob, or)

apply_or_surv(surv, or)

competing_prob(prob, ...)

pick_value(i, ...)

combine_prob(...)

rescale_competing(prob, ..., from, to, alone = FALSE)
```

## Arguments

- prevalence, sensitivity, specificity:

  The probability of the condition before the test, and the test's
  sensitivity and specificity.

- rate:

  Non-negative rate per unit of time.

- time:

  Length of the period the probability or rate refers to.

- prob:

  Probability in \[0, 1\] (\[0, 1) for `prob_to_odds()`). For
  `competing_prob()`, the first way's probability alone; for
  `rescale_competing()`, its share over the period `from`.

- from, to:

  Length of the original and the target period.

- median:

  Median time to the event, in years (or any unit: the rate is per the
  same unit).

- odds:

  Non-negative odds (`Inf` gives 1).

- hr:

  Non-negative hazard ratio.

- rr:

  Non-negative relative risk.

- or:

  Non-negative odds ratio.

- surv:

  The survival of a reference curve at a time, such as
  `surv_weibull(time, shape, scale)`.

- ...:

  For `competing_prob()`, the probabilities of the other ways out alone;
  for `rescale_competing()`, their shares over the period `from`. In any
  order. For `pick_value()`, the values to pick from.

- i:

  For `pick_value()`, the position of the value to pick: a whole number
  of at least 1 (past the last value, the last one), or a vector of
  them, such as the cycle of each row.

- alone:

  `TRUE` for the first way's probability alone in a period `to`, rather
  than with the other ways competing.

## Value

A numeric vector.

## Details

- `rate_to_prob()`: \\p = 1 - e^{-r t}\\, assuming a constant rate.

- `prob_to_rate()`: \\r = -\log(1 - p) / t\\.

- `rescale_prob()`: converts a probability over a period `from` to a
  period `to` (same units), \\1 - (1 - p)^{to / from}\\. For example, an
  annual probability of 0.2 for monthly cycles is
  `rescale_prob(0.2, from = 1, to = 1/12)`.

- `prob_to_odds()` and `odds_to_prob()`: \\o = p / (1 - p)\\ and back.

- `apply_hr()`: applies a hazard ratio to a probability assuming
  constant hazards within the period, \\1 - (1 - p)^{HR}\\.

- `apply_rr()`: multiplies a probability by a relative risk. The result
  can exceed 1; PExEasy stops if it is used as a transition probability.

- `apply_or()`: applies an odds ratio,
  `odds_to_prob(prob_to_odds(p) * or)`.

- `apply_or_surv()`: applies an odds ratio to the odds of the event by a
  time on a reference curve, `S / (S + or * (1 - S))`, the proportional
  odds curve of survival `S` (item 165); the probability of the event in
  a cycle is then
  `1 - apply_or_surv(S(time + cycle_length), or) / apply_or_surv(S(time), or)`,
  written with the reference curve.

- `competing_prob()`: for a state with two or more ways out, the
  probability of leaving by the first way in a cycle, from each way's
  probability alone, the probability of leaving by it in the cycle if it
  were the only way out (as a curve fitted with the other ways censored
  gives it), the way's own first. The probability of leaving, \\1 -
  \prod_k (1 - p_k)\\, is shared between the ways in proportion to their
  cumulative hazards in the cycle, \\H_k = -\log(1 - p_k)\\. This is
  exact when the hazards keep the same ratio within the cycle, as
  constant hazards do; the probabilities used as they are would count
  some people twice. Ways that are certain on their own (a probability
  of 1) share the probability of leaving equally. Write one for each
  way, with the same probabilities: `competing_prob(p1, p2)` and
  `competing_prob(p2, p1)`.

- `combine_prob()`: the probability of an event from two or more
  independent probabilities of it, \\1 - \prod_k (1 - p_k)\\, such as
  the risk of a fall from two causes (item 131).

- `pick_value()`: the value at a position among values given in order,
  such as a cost for each year after diagnosis,
  `pick_value(cycle, c1, c2, c3)`: a parameter that is a vector, each of
  its elements a parameter with its own distribution (item 224). The
  position is a whole number of at least 1; past the last value, the
  last one stays.

- `rescale_competing()`: the same from the shares of a cohort that left
  by each way over a period `from`, observed with the ways competing,
  for a period `to`: with constant hazards, the probability of leaving,
  \\1 - (1 - Q)^{to / from}\\ with \\Q\\ the sum of the shares, split in
  proportion to the shares. Each share converted on its own with
  `rescale_prob()` would not give the shares back (Gidwani and Russell
  2020). With `alone = TRUE`, it gives the first way's probability alone
  in a period `to`, \\1 - (1 - Q)^{(q_1 / Q)(to / from)}\\, which
  `apply_hr()` can change before `competing_prob()` combines the ways.
  `from` and `to` must be named. Shares that add up to more than 1 are
  refused: in a PSA, draw the share that left and each way's part of it
  rather than each share on its own.

- `test_positive()`, `ppv()` and `npv()`: Bayes' revision of a
  probability by a test, from the prevalence \\p\\, the sensitivity
  \\se\\ and the specificity \\sp\\: the probability of a positive
  result, \\se\\p + (1 - sp)(1 - p)\\; of the condition after a positive
  result, \\se\\p / (se\\p + (1 - sp)(1 - p))\\; and of no condition
  after a negative result, \\sp(1 - p) / (sp(1 - p) + (1 - se)p)\\. They
  give the branches of a test in a decision tree; where no one has a
  result, the probability after it is 0.

A value within 1e-9 of a limit it may take counts as that limit, as a
transition probability does: `1 - 0.32 - 0.68`, which a computer works
out as -1.1e-16, is 0 to `apply_hr()`, and `0.34 + 0.56 + 0.1` is 1.
Values further out are refused.

## References

Fleurence RL, Hollenbeak CS. Rates and probabilities in economic
modelling: transformation, translation and appropriate application.
*PharmacoEconomics*. 2007;25(1):3-6.

Gidwani R, Russell LB. Estimating transition probabilities from
published evidence: a tutorial for decision modelers.
*PharmacoEconomics*. 2020;38(11):1153-1164.
[doi:10.1007/s40273-020-00937-z](https://doi.org/10.1007/s40273-020-00937-z)

## Examples

``` r
rate_to_prob(0.1)
#> [1] 0.09516258
prob_to_rate(0.2, time = 5)
#> [1] 0.04462871
rescale_prob(0.2, from = 1, to = 1 / 12)
#> [1] 0.01842347
median_to_rate(4) # an exponential curve with a median of 4 years
#> [1] 0.1732868
apply_hr(0.2, hr = 0.7)
#> [1] 0.1446123
apply_or(0.2, or = 1.5)
#> [1] 0.2727273

# Progression and death, with their probabilities alone in a cycle
competing_prob(0.2, 0.1) # to progression
#> [1] 0.1901961
competing_prob(0.1, 0.2) # to death
#> [1] 0.08980389

# Of 124 candidates for a transplant, 92 had one and 23 died within 3
# years (Gidwani and Russell 2020): the probabilities in a year
rescale_competing(92 / 124, 23 / 124, from = 3, to = 1)
#> [1] 0.4662943
rescale_competing(23 / 124, 92 / 124, from = 3, to = 1)
#> [1] 0.1165736
# A test of sensitivity 0.9 and specificity 0.8 at a prevalence of 0.1
test_positive(0.1, 0.9, 0.8)
#> [1] 0.27
ppv(0.1, 0.9, 0.8)
#> [1] 0.3333333
npv(0.1, 0.9, 0.8)
#> [1] 0.9863014
```
