# Number needed to treat

The absolute risk reduction (ARR) of each strategy against the
comparator and the number needed to treat (NNT) at chosen years (D263):
the risk is the share of the cohort in `states` at each year, as the
model's trace has it, by default the dead states, so the share who have
died by then. The ARR is the comparator's risk minus the strategy's, and
the NNT is \\1 / ARR\\: how many people the strategy must treat instead
of the comparator for one fewer to be in those states at that year. A
negative ARR is a risk increase, whose inverse is the number needed to
harm (NNH). Between the ends of cycles the trace is read by linear
interpolation.

## Usage

``` r
pex_nnt(x, years = NULL, states = NULL, outcome = NULL, comparator = NULL)
```

## Arguments

- x:

  Results of a base case
  ([`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)) of a
  Markov, partitioned survival or decision tree model.

- years:

  The years at which to compare; by default 1, 5, 10 and 20 that are
  within the time horizon, and the time horizon.

- states:

  The states whose share is the risk; by default the dead states.

- outcome:

  The name of an outcome counted in its own units, instead of states.

- comparator:

  The strategy compared with; by default the model's.

## Value

A data frame with `strategy`, `compared_to`, `year` (`NA` for an
outcome), `risk`, `risk_comparator`, `arr` (the comparator's risk less
the strategy's; for an outcome of which more are better, the strategy's
less the comparator's), `nnt` (\\1 / \|ARR\|\\, `Inf` when the risks are
equal) and `effect` (`"treat"` where the strategy does better, `"harm"`
where it does worse, `"none"`), for each strategy but the comparator.

## Details

With `outcome`, an outcome counted in its own units (D255), such as
infections, the risk is its undiscounted total per person over the time
horizon: the probability of the event when it happens once at most. This
is the way for a decision tree, which has no time.

## See also

[`pex_outcomes()`](https://pexeasy.ipen.page/reference/pex_outcomes.md)

## Examples

``` r
pex_nnt(pex_run(pex_example("hiv")), years = c(5, 10))
#>      strategy compared_to year      risk risk_comparator        arr      nnt
#> 1 Combination Monotherapy    5 0.1703371       0.2552147 0.08487753 11.78168
#> 2 Combination Monotherapy   10 0.6088617       0.6791617 0.07029996 14.22476
#>   effect
#> 1  treat
#> 2  treat
```
