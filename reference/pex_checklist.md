# List what a model needs before its results are used

Goes through the tasks a sound model needs done: a name, two or more
strategies, the source and the uncertainty of each parameter, a utility
in each alive state, costs, no errors, the warnings reviewed and, for a
model with survival curves, observed survival to compare them with. The
app shows the tasks left as *Next steps* and all of them at step 8
*Check*, and
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
lists them.

## Usage

``` r
pex_checklist(model, checks = NULL)
```

## Arguments

- model:

  A `pex_model` from
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md).

- checks:

  The checks of the same model, from
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  or the `checks` of the results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md); by
  default they are computed.

## Value

A data frame of class `pex_checklist` with a row per task and columns
`item` (the task), `status` (`"done"`, `"to do"` or `"check"`),
`message` (what was found) and `step` (where the app does the task).

## Details

A task is `"to do"` when what was found changes the results or their
use: the model has no name of its own (it is called "Untitled model"),
one strategy, parameters without a source (their column `source`), an
alive state without a utility in a strategy (a missing utility counts as
0), no costs, or errors. It is `"check"` when what was found may be
intended: warnings, parameters fixed in the PSA (a list price is
certain), or survival curves with no observed survival that can be used.
The two tasks on parameters are left out of a model without parameters,
and the task on observed survival out of a model without survival
curves: neither a partitioned survival model nor one whose calculations
or transitions use a survival helper such as
[`tp_weibull()`](https://pexeasy.ipen.page/reference/pex_survival.md).
In a patient-level simulation, the tasks on utilities and costs are to
add an outcome of kind `"qaly"` and one of kind `"cost"`, and there is
no task on observed survival. In a decision tree, they are to give every
strategy QALYs at its nodes and to add a cost at a node, and there is no
task on observed survival either.

## See also

[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
for the errors and warnings.

## Examples

``` r
pex_checklist(pex_example("cancer_psm"))
#> Checklist: 1 to do, 2 to check, 6 done
#> 
#> To do:
#>   Give the source of each parameter (Build > 5. Parameters): 13 parameters
#>     have no source: 'pfs_shape', 'pfs_scale', 'os_shape', 'os_scale',
#>     'hr_pfs' and 8 more. Say in the Source column where each value comes
#>     from: a study, a database or an assumption.
#> 
#> To check:
#>   Give uncertain parameters a distribution (Build > 5. Parameters): 2
#>     parameters are fixed in the PSA: 'c_soc' and 'c_new'. Give each a
#>     distribution unless its value is certain, such as a list price.
#>   Compare the survival with observed data (Results > Survival): No observed
#>     data to compare the model's curves with: enter Kaplan-Meier estimates
#>     from the trial at a few times.
#> 
#> Done:
#>   Name the model (Build > 1. Start): The model is called 'Advanced cancer:
#>     partitioned survival (illustrative)'.
#>   Compare two or more strategies (Build > 4. Strategies): The model compares
#>     2 strategies.
#>   Give each alive state a utility (Build > 7. Costs and utilities): Every
#>     alive state has a utility in every strategy.
#>   Add costs (Build > 7. Costs and utilities): 3 states have costs.
#>   Fix the errors (Build > 8. Check): The model has no errors.
#>   Review the warnings (Build > 8. Check): The model has no warnings.
```
