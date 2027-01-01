# Run a simulation step by step

Runs a patient-level simulation's base case in steps: start it, run some
of its events, see where it is, change a value from then on, save it to
a file to go on later, and finish it.

## Usage

``` r
pex_simulation_start(
  model,
  clock = c("model", "shared"),
  patients = NULL,
  seed = NULL
)

pex_simulation_step(
  run,
  events = NULL,
  until = NULL,
  patient = NULL,
  at = NULL,
  when = NULL
)

pex_simulation_state(run, patient = NULL, n = 10)

pex_simulation_change(run, input, value)

pex_simulation_finish(run)

pex_simulation_save(run, file)

pex_simulation_load(file)
```

## Arguments

- model:

  A patient-level simulation (`type = "des"`), as for
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md).

- clock:

  `"model"` (the default) or `"shared"`: see Details.

- patients, seed:

  Optional: the number of patients and the seed of the run, in place of
  the model's settings.

- run:

  A run from `pex_simulation_start()` or `pex_simulation_load()`.

- events:

  The most events to run: a whole number of at least 1, or `Inf` for all
  of them. By default one event, or with `until` or `patient` all the
  events before that stop.

- until:

  On one clock: stop before the first event after this time, on the
  simulation's clock; the run also stops where a strategy ends.

- patient:

  In `pex_simulation_step()`, with one patient at a time: stop before
  this patient starts. In `pex_simulation_state()`: the patient whose
  values to show (by default the patient of the last event).

- at:

  Event names: stop after the next event of one of them.

- when:

  A formula, as text: stop after the next event at which it is true for
  the patient whose event it was (see Details).

- n:

  The number of next events to show.

- input:

  The name of a parameter or an item of the model.

- value:

  Its new value: a formula, as text, or a number.

- file:

  A path to write or read.

## Value

`pex_simulation_start()` and `pex_simulation_load()` return the run, an
object of class `pex_simulation_run` that changes as it runs;
`pex_simulation_step()` and `pex_simulation_change()` return it
invisibly. `pex_simulation_state()` returns a list of class
`pex_simulation_state`: `status` (the clock, the strategy being run, its
time, the events run, the patient, whether the run has finished),
`next_events` (`patient`, `event`, `time`), `patient` (a patient's
values: `name`, `value`), `resources` and `changes` (`time`, `input`,
`value`). `pex_simulation_finish()` returns the results, as
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) does.
`pex_simulation_save()` returns the path invisibly.

## Details

The run is the base case that
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) runs, with
the same patients and random numbers, so a run finished in steps gives
the results
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) gives,
however often it stopped and wherever it was saved and loaded, unless
values were changed as it ran. Its strategies run one after the other.

With `clock = "model"`, the patients run as the model runs them: one at
a time, each through all its strategies, unless the model has resources,
whose patients run together on one clock. With `clock = "shared"`, all
the patients of a strategy run together on one clock, their events in
the order of their times. The results are then those of the model's own
runs, except where a patient keeps a stream of random numbers from one
strategy to the next: on one clock, each strategy starts the stream
again.

`pex_simulation_change()` gives a parameter or an item a new value from
the run's current time on, for every patient (item 258), as a row of the
model's `timed_changes` would. A parameter's formula is computed for
each patient and the calculations are computed again from it; an item's
formula is computed for each patient with the patient's own values.
Values computed before, such as the times of events already drawn or
items set at a patient's start, keep their values until the model sets
them again. Patients and strategies run before the change are not run
again: the change is kept in the run (the `changes` of
`pex_simulation_state()`), to put in the model's `timed_changes` and run
the model again.

Breakpoints (survey M14): `at` stops the run after the next event of the
names it gives, and `when` after the next event at which its formula, of
the values of the patient whose event it was, is true, such as
`"cost > 5000 & time < 2"`. The formula is a model formula (the
simulation's items, outcomes, parameters and calculations, `time` and
`patient`, and the functions of the formula reference), checked as one;
a name the patient has no value for yet makes it false. Given together,
the run stops at the first event of `at` at which `when` is true. With
[`pex_formula_parts()`](https://pexeasy.ipen.page/reference/pex_formula_parts.md),
a formula's parts can then be looked at.

A saved run is a JSON file of plain values: the model, the changes made,
the random numbers, each patient's values, the events waiting and the
resources. Loading it translates the model again, as running it does,
and runs nothing from the file. Load it with the version of PExEasy that
saved it.

## See also

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md),
[`pex_patient_history()`](https://pexeasy.ipen.page/reference/pex_patient_history.md)

## Examples

``` r
# \donttest{
run <- pex_simulation_start(pex_example("ssd_sim"), patients = 50)
pex_simulation_step(run, events = 20)
pex_simulation_state(run)
#> Simulation run step by step (one patient at a time)
#>   strategy 'noint' (2 of 2), time 0; 20 events run; patient 4 of 50
#> 
#> Next events:
#>  patient  event     time
#>        4 sicker 1.191399
#>        4  death 2.524095
#> 
#> Patient 4:
#>                  name                  value
#>                  time                      0
#>  random_seed_sicker_i <integer of length 50>
#>   random_seed_death_i <numeric of length 50>
#>            time_death                2.52409
#>               fl.sick                      1
#>             q_default                    0.8
#>             c_default                   3000
pex_simulation_step(run, at = "death", when = "time < 5")
pex_simulation_change(run, "cost.sicker", "cost.sicker * 0.5")
#> Warning: pex_simulation_change(): part of the run ran before this change (earlier patients or strategies) and is not run again; to see the change in every strategy, put the run's changes in the model's timed_changes and run it again.
path <- tempfile(fileext = ".json")
pex_simulation_save(run, path)
later <- pex_simulation_load(path)
pex_simulation_finish(later)
#> PExEasy base case: Sick-Sicker-Dead simulation 
#> 
#>  Strategy Cost   QALYs Life years
#>  int      63,865 7.297 11.815    
#>  noint    52,985 6.927 11.694    
#> 
#> Means over 50 simulated patients in each strategy.
#> 
#> Use summary() for incremental results and Monte Carlo errors.
# }
```
