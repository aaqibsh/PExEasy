# What each event of a simulation changes

Lists the reactions of a patient-level simulation by event, in the form
of
[`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md):
what the start of each patient's simulation and each event change, with
the formula and the condition of each change. That function reads the
code of the reactions; this one reads the model's rows, so it also has
the start, which the code schedules in
[`add_tte()`](https://pexeasy.ipen.page/reference/add_tte.md), and
removals of events.

## Usage

``` r
pex_event_effects(model)
```

## Arguments

- model:

  A patient-level simulation (a `pex_model` with `type = "des"`).

## Value

A data frame with a row per reaction: those at the start first, then
those of each event in the order of the events table, each group in the
order of the reactions (rows of an event that is not in the table, which
the checks report, come last). Columns:

- event:

  The event, or `""` for the start.

- strategy:

  The strategy the row is for, or `""` for all.

- action:

  The row's action.

- type:

  What it changes: `"item"` (`set`, `set_random_n`), `"event"`
  (`schedule`, `change_time`, `remove`), `"resource"` (`release`) or
  `"end"` (the patient's simulation). Missing for an action that is none
  of these.

- name:

  The item, event or resource it changes (`""` for an end).

- definition:

  The formula: the new value or time, or for a release the event the
  next patient in the queue has.

- condition:

  The row's condition, or `""` for always.

[`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md)'s
`conditional_flag` is TRUE for the rows with a condition and, at events,
for the rows of one strategy.

## See also

[`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
draws the events of a strategy and what each changes.

## Examples

``` r
fx <- pex_event_effects(pex_example("ssd_sim"))
fx[fx$type == "event", c("event", "action", "name", "definition")]
#>    event      action   name
#> 1           schedule   sick
#> 2           schedule sicker
#> 3           schedule  death
#> 7 sicker change_time  death
#>                                                                                                                            definition
#> 1                                                                                                                                   0
#> 2 draw_tte(1, dist = "exp", coef1 = coef_noint, beta_tx = ifelse(strategy == "int", HR_int, 1), seed = random_seed_sicker_i[patient])
#> 3                                                                                                                          time_death
#> 7                                                                                 max(time + (get_event("death") - time) * 0.8, time)
# The events that change an item, and how:
fx[fx$name == "q_default", c("event", "definition")]
#>    event  definition
#> 4 sicker util.sicker
#> 8  death           0
```
