# Patient histories of a simulation

A swimmer plot of a simulation's first patients (D305): each patient is
a line from time 0 to their last event, with a mark at each event, so
that the model's course for single patients can be checked and
explained. A simulation keeps the events of its first 50 patients of
each strategy.

## Usage

``` r
pex_plot_histories(results, strategy = NULL, n = 20L)
```

## Arguments

- results:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for a
  simulation (`type = "des"`).

- strategy:

  The strategy; by default the first.

- n:

  The number of patients drawn, at most 50.

## Value

The data drawn, invisibly.

## See also

[`pex_patient_spread()`](https://pexeasy.ipen.page/reference/pex_patient_spread.md)
