# A decision tree of diagnostic test strategies

Builds a decision tree in which people with or without the condition are
tested and end as true or false positives or negatives (D290), for
strategies of one test or several in a row. With `rule = "all"` a later
test is done only after a positive result and a person is positive when
every test is (confirming positives); with `"any"` a later test is done
only after a negative result and a person is positive when any test is.
Tests are taken as independent given the condition. Every number is a
parameter (prevalence, each test's sensitivity, specificity and cost,
and the cost and QALYs of each result), so that the analyses can vary
it, and the tree can start a Markov model with
[`pex_join_tree()`](https://pexeasy.ipen.page/reference/pex_join_tree.md).

## Usage

``` r
pex_diagnostic_tree(
  tests,
  strategies,
  prevalence,
  rule = "all",
  outcomes = NULL
)
```

## Arguments

- tests:

  A data frame with `name`, `sensitivity`, `specificity` and `cost` of
  each test.

- strategies:

  A named list: for each strategy, the tests done in order
  (`character(0)` for no testing, whose people are all negative).

- prevalence:

  The share of the people tested who have the condition.

- rule:

  `"all"` or `"any"`, one for every strategy or one each.

- outcomes:

  A data frame with `result` (`"TP"`, `"FN"`, `"FP"` and `"TN"`), `cost`
  and `qaly`: the consequences of each result; by default 0.

## Value

A decision tree model.

## Details

Screening every few years in a Markov model is a detection probability
that applies in screening years only, such as
`ifelse(abs(time / 3 - round(time / 3)) < 1e-9, sens_A, 0)` for every
three years from the start, in a transition from a not-yet-detected
state.

## See also

[`pex_join_tree()`](https://pexeasy.ipen.page/reference/pex_join_tree.md),
[`pex_tree_rollback()`](https://pexeasy.ipen.page/reference/pex_tree_rollback.md)

## Examples

``` r
tests <- data.frame(name = c("A", "B"), sensitivity = c(0.9, 0.8),
                    specificity = c(0.8, 0.95), cost = c(10, 20))
tree <- pex_diagnostic_tree(tests, list(None = character(0), A = "A",
                                        "A then B" = c("A", "B")), 0.1)
pex_run(tree)$summary
#>   strategy cost qaly ly cost_undisc qaly_undisc ly_undisc
#> 1     None  0.0    0  0         0.0           0         0
#> 2        A 10.0    0  0        10.0           0         0
#> 3 A then B 15.4    0  0        15.4           0         0
```
