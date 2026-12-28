# A stress test at extreme percentiles

Runs the model with several parameters at once at an extreme percentile
of their PSA distributions (item 175): each parameter at the end that
lowers the incremental net monetary benefit of `strategy` against the
comparator (the worst case), and at the end that raises it (the best
case), the ends found by moving each parameter alone. Where a one-way
analysis moves one parameter at a time, this asks how the result holds
up when the unlikely happens to several at once.

## Usage

``` r
pex_stress_test(
  model,
  parameters = NULL,
  percentile = 0.025,
  strategy = NULL,
  comparator = NULL,
  wtp = NULL
)

# S3 method for class 'pex_stress_test'
print(x, ...)
```

## Arguments

- model:

  A cohort model or a decision tree.

- parameters:

  The parameters to move; by default every parameter with a PSA
  distribution of its own (not fixed, not a Dirichlet group's share and
  not drawn from a set of samples).

- percentile:

  The lower percentile, such as 0.025 (the upper is one minus it).

- strategy, comparator:

  The strategies compared; by default the first strategy that is not the
  comparator, and the model's comparator.

- wtp:

  The threshold of the net monetary benefit; by default the model's.

- x:

  A result of `pex_stress_test()`.

- ...:

  Not used.

## Value

A list of class `pex_stress_test`: `parameters`, a data frame of each
parameter's `base`, `worst` and `best` values with the incremental net
benefit at each end alone; and `cases`, the base, worst and best cases'
incremental cost, QALYs, net monetary benefit and ICER.

## See also

[`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md),
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)

## Examples

``` r
st <- pex_stress_test(pex_example("hiv"), wtp = 6300)
st
#> Stress test of 'Combination' against 'Monotherapy': 13 parameters at their 2.5th or 97.5th percentiles at once (WTP 6,300)
#>        case inc_cost inc_qaly     inmb    icer
#>   Base case   5938.2  0.94618    22.75  6276.0
#>  Worst case   8825.5  0.56553 -5262.70 15606.0
#>   Best case  -1547.3  1.19880  9099.50 -1290.7
```
