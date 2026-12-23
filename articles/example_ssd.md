# Example for a Sick-Sicker-Dead model

> This article comes from the
> [WARDEN](https://CRAN.R-project.org/package=WARDEN) package, whose
> code PExEasy includes (see
> [`?PExEasy`](https://pexeasy.ipen.page/reference/PExEasy-package.md)).
> Its functions work as in WARDEN, loaded with
> [`library(PExEasy)`](https://github.com/aaqibsh/PExEasy), except that
> each simulated patient draws random numbers of its own (see
> [`?run_sim`](https://pexeasy.ipen.page/reference/run_sim.md)), so the
> simulations’ results differ from those of WARDEN’s article.

## Introduction

This document runs a discrete event simulation model in the context of a
late oncology model to show how the functions can be used to generate a
model in only a few steps.

When running a DES, it’s important to consider speed. Simulation based
models can be computationally expensive, which means that using
efficient coding can have a substantial impact on performance.

### Main options

``` r

library(PExEasy)

library(dplyr)
#> 
#> Attaching package: 'dplyr'
#> The following objects are masked from 'package:stats':
#> 
#>     filter, lag
#> The following objects are masked from 'package:base':
#> 
#>     intersect, setdiff, setequal, union
library(ggplot2)
library(kableExtra)
#> 
#> Attaching package: 'kableExtra'
#> The following object is masked from 'package:dplyr':
#> 
#>     group_rows
library(purrr)
```

``` r

options(scipen = 999)
options(digits=3)
options(tibble.print_max = 50)
```

## General inputs with delayed execution

Initial inputs and flags that will be used in the model can be defined
below. We can define inputs that will only change across scenarios
(`sensitivity_inputs`), inputs which are common to all patients
(`common_all_inputs`) within a simulation, inputs that are unique to a
patient independently of the treatment (e.g. natural time to death,
defined in `common_pt_inputs`), and inputs that are unique to that
patient and that treatment (`unique_pt_inputs`). Items can be included
through the
[`add_item()`](https://pexeasy.ipen.page/reference/add_item.md)
function, and can be used in subsequent items. All these inputs are
generated before the events and the reaction to events are executed.
Furthermore, the program first executes `common_all_inputs`, then
`common_pt_inputs` and then `unique_pt_inputs`. So one could use the
items generated in `common_all_inputs` in `unique_pt_inputs`. Note that
inputs are “reset” after each patient, so if patient 1 arm “noint”
changes `util.sick` to be = 2, even if it’s a common parameter for
everyone, it would be reset to 1 for patient 1 arm “int”.

Note that time to death is set in the common_pt_inputs, but it could
also just be set in the `add_tte` function explained below. The user has
full flexibility on how to implement this type of inputs.

There are some auxiliary functions to help setting up inputs, like
[`input_block()`](https://pexeasy.ipen.page/reference/input_block.md)
(and [`pick_psa()`](https://pexeasy.ipen.page/reference/pick_psa.md),
see below the section on [Sensitivity Analysis](#sensitivity-analysis)).
Note that
[`input_block()`](https://pexeasy.ipen.page/reference/input_block.md)
can be directly loaded as parameters (in fact, a named list will be
loaded directly by R).

``` r

#We don't need to use sensitivity_inputs here, so we don't add that object

#Put objects here that do not change on any patient or intervention loop
#We use add_item and add_item to showcase how the user can implement the inputs (either works, add_item is just faster)
common_all_inputs <-add_item(input = {
                      util.sick   <- 0.8
                      util.sicker <- 0.5
                      cost.sick   <- 3000
                      cost.sicker <- 7000
                      cost.int    <- 1000
                      coef_noint  <- log(0.2)
                      coef_death  <- log(0.05)
                      HR_int      <- 0.7
                      drc         <- 0.035 #different values than what's assumed by default
                      drq         <- 0.035
                      random_seed_sicker_i <- sample.int(100000,npats,replace = FALSE)
                      random_seed_death_i <- runif(npats)
})  #to be used as seeds to draw the time to event for sicker, to ensure same luck for the same patient independently of the arm


#Put objects here that do not change as we loop through treatments for a patient
common_pt_inputs <- add_item(death= qexp(random_seed_death_i[i], exp(coef_death))) 

#Put objects here that change as we loop through treatments for each patient (e.g. events can affect fl.tx, but events do not affect nat.os.s)
unique_pt_inputs <- add_item(fl.sick = 1,
                             q_default = util.sick,
                             c_default = cost.sick + if(arm=="int"){cost.int}else{0}) 
```

## Events

### Add Initial Events

Events are added below through the
[`add_tte()`](https://pexeasy.ipen.page/reference/add_tte.md) function.
We use this function once applying to both interventions. We must define
several arguments: one to indicate the intervention, one to define the
names of the events used, one to define the names of other objects
created that we would like to store (optional, maybe we generate an
intermediate input which is not an event but that we want to save) and
the actual input in which we generate the time to event. Events and
other objects will be automatically initialized to `Inf`. We draw the
times to event for the patients. Note: the order of the `evts` argument
that appears first will be used as a reference of the order in which to
process events in the case of ties (so “sick” would be processed before
“sicker” if there is a tie in time to event.)

Note that the model will use the evnets defined in `evts` argument to
look for the objects both defined in the input list and in this
expression to allocate time to events. If an event is declared in `evts`
but not defined elsewhere, then they would be assumed TTE of `Inf` by
default.

This chunk is a bit more complex, so it’s worth spending a bit of time
explaining it.

The `init_event_list` object is populated by using the
[`add_tte()`](https://pexeasy.ipen.page/reference/add_tte.md) function
which applies to both arms, “int” strategy and “noint” strategy. We
first declare the `start` time to be `0`. Note this could also be
separated by arm if the user wants to have more clarity using two
`add_tte` functions (i.e.,
`add_tte(arm="noint"...) |> add_tte(arm="int"...)`).

We then proceed to generate the actual time to event. We use the
[`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) function
to generate the time to event, though one can set this up in any other
way (e.g., using [`rexp()`](https://rdrr.io/r/stats/Exponential.html)).
One should always be aware of how the competing risks interact with each
other. While we have abstracted from these type of corrections here, it
is recommended to have an understanding about how these affect the
results and have a look at the competing risks/semi-competing risks
literature.

``` r

init_event_list <- 
  add_tte(arm=c("noint","int"), evts = c("sick","sicker","death") ,input={
    sick <- 0
    sicker <- draw_tte(1,dist="exp", coef1=coef_noint, beta_tx = ifelse(arm=="int",HR_int,1), seed = random_seed_sicker_i[i]) #this way the value would be the same if it wasn't for the HR, effectively "cloning" patients luck
    
  })
```

### Add Reaction to Those Events

Once the initial times of the events have been defined, we also need to
declare how events react and affect each other. To do so, we use the
`evt_react_list` object and the
[`add_reactevt()`](https://pexeasy.ipen.page/reference/add_reactevt.md)
function. This function just needs to state which event is affected, and
the actual reaction (usually setting flags to 1 or 0, or creating
new/adjusting events).

There are a series of objects that can be used in this context to help
with the reactions. Apart from the global objects and flags defined
above, we can also use `curtime` for the current event time, `prevtime`
for the time of the previous event, `cur_evtlist` for the C++ event
queue, `arm` for the current treatment in the loop, `evt` for the
current event being processed, `i` expresses the patient iteration, and
`simulation` the specific simulation (relevant when the number of
simulations is greater than 1). Furthermore, one can also call any other
input/item that has been created before or create new ones. For example,
we could even modify a cost/utility item by changing it directly,
e.g. through assigning it directly `cost.idfs.tx <- 500`.

| Item | What does it do |
|----|----|
| `curtime` | Current event time (numeric) |
| `prevtime` | Time of the previous event (numeric) |
| `cur_evtlist` | External pointer of C++ events that is yet to happen for that patient |
| `evt` | Current event being processed (character) |
| `i` | Patient being iterated (numeric) |
| `arm` | Intervention being iterated (character) |
| `simulation` | Simulation being iterated (numeric) |
| `sens` | Sensitivity analysis being iterated (numeric) |

The functions to add/modify events and inputs use named vectors or
lists. Whenever several inputs/events are added or modified, it’s
recommended to group them within one function, as it reduces the
computation cost. So rather than use two
[`modify_event()`](https://pexeasy.ipen.page/reference/modify_event.md)
with a list of one element, it’s better to group them into a single
[`modify_event()`](https://pexeasy.ipen.page/reference/modify_event.md)
with a list of two elements.

The list of relevant functions to be used within
[`add_reactevt()`](https://pexeasy.ipen.page/reference/add_reactevt.md)
are:
[`new_event()`](https://pexeasy.ipen.page/reference/new_event.md)allows
to generate events and add them to the vector of events. It accepts more
than one event but a single event per event type.
[`modify_event()`](https://pexeasy.ipen.page/reference/modify_event.md)
allows to modify events (e.g. delay death). When adding an event, the
name of the events and the time of the events must be defined. When
using `modify_event`, one must indicate which events are affected and
what are the new times of the events. If the event specified does not
exist or has already occurred, it will return an error. `modify_event`
with `create_if_null = TRUE` argument will also generate events if they
don’t exist.
[`remove_event()`](https://pexeasy.ipen.page/reference/remove_event.md)
will remove an event from the event queue (could also be modified
instead and set to `Inf`).
[`get_event()`](https://pexeasy.ipen.page/reference/get_event.md) will
return the TTE of the specified event name.
[`has_event()`](https://pexeasy.ipen.page/reference/has_event.md) will
return a TRUE/FALSE flag depending on whether the given patient has a
specific event in the queue (will return TRUE even if time is `Inf`).
[`next_event()`](https://pexeasy.ipen.page/reference/next_event.md) will
return a list with the next event in the queue, with time, patient, and
event name (`patient_id`, `event_name`, and `time`).
[`next_event_pt()`](https://pexeasy.ipen.page/reference/next_event_pt.md)
will return a list with the next event in the queue for a specific
patient, with time, patient, and event name (`patient_id`, `event_name`,
and `time`).
[`queue_empty()`](https://pexeasy.ipen.page/reference/queue_empty.md)
will return TRUE if the queue of events is empty (no more events to
process, but `Inf` events are considered part of the queue)
[`queue_size()`](https://pexeasy.ipen.page/reference/queue_size.md)
allows to check the size of the queue of events, including `Inf` events.

Note that one could potentially omit part of the modeling set in
`init_event_list` and actually define new events dynamically through the
reactions (we do that below for the `"ae"` event). However, this can
have an impact in computation time, so if possible it’s always better to
use `init_event_list`.

To modify/create items, WARDEN now allows to assign them directly in the
code, which allows the code to run faster.

The model will run until `curtime` is set to `Inf`, so the event that
terminates the model (in this case, `os`), should modify `curtime` and
set it to `Inf`.

Finally, note that there could be two different ways of accumulating
continuous outcomes, backwards (i.e., in the example below, we would set
`q_default = util.sick` at the sicker event, and modify the `q_default`
value in the death event) and forwards (as in the example below). This
option can be modified in the
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) function
using the `accum_backwards` argument, which assumes forwards by default.

``` r

evt_react_list <-
  add_reactevt(name_evt = "sick",
               input = {}) |>
  add_reactevt(name_evt = "sicker",
               input = {
                 q_default <- util.sicker
                 c_default <- cost.sicker + if(arm=="int"){cost.int}else{0}
                 fl.sick   <- 0 
                 
                 modify_event(c(
                   "death" = max(
                     curtime + (get_event("death")-curtime)*0.8,
                     curtime)))
                 
               }) |>
  add_reactevt(name_evt = "death",
               input = {
                 q_default <- 0
                 c_default <- 0
                 curtime   <- Inf
               }) 


# Below how it would be set up if using `accum_backwards = TRUE` in `run_sim()` (and will give equal final results)
# Note that we set the value applied in the reaction right up to the event, changing the interpretation of the reaction
# It is also a slower method than the standard approach
#
# evt_react_list <-
#     add_reactevt(name_evt = "sick",
#                  input = {}) |>
#     add_reactevt(name_evt = "sicker",
#                  input = {
#                      q_default = util.sick
#                      c_default = cost.sick + if(arm=="int"){cost.int}else{0}
#                      fl.sick = 0
#                      modify_event(c("death" = max(get_event("death") - 0.5,curtime)))
#
#                  }) |>
#     add_reactevt(name_evt = "death",
#                  input = {
#                      c_dis <- if(fl.sick==1){cost.sick}else{cost.sicker}
#                      q_default = if(fl.sick==1){util.sick}else{util.sicker}
#                      c_default = c_dis + if(arm=="int"){cost.int}else{0}
#                      curtime = Inf
#                  }) 
```

#### Extract Interactions Within Events

As an additional optional step, to easily see the interactions between
the reactions of the events, we can also now use the
[`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md)
function to obtain a data.frame with all the relationships defined in
the reactions in the model. This functions looks at all assignments
(through `<-` or `=` or `assign`),
[`modify_event()`](https://pexeasy.ipen.page/reference/modify_event.md)
and [`new_event()`](https://pexeasy.ipen.page/reference/new_event.md)
and checks which elements are being defined there, their definition, and
whether they are triggered conditionally (e.g., `"if(a == 1){b = 2}"`).
Note it would be straightforward to build a network graph showcasing all
the interactions between events in terms of events affecting other
events, or to show which (and how) events affect specific items.

``` r


df_interactions <- extract_from_reactions(evt_react_list)

kable(df_interactions)
```

| event | name | type | conditional_flag | definition |
|:---|:---|:---|:---|:---|
| sicker | q_default | item | FALSE | util.sicker |
| sicker | c_default | item | FALSE | cost.sicker + if (arm == ‘int’) {cost.int} else {0} |
| sicker | fl.sick | item | FALSE | 0 |
| sicker | death | event | FALSE | max(curtime + (get_event(‘death’) - curtime) \* 0.8, curtime) |
| death | q_default | item | FALSE | 0 |
| death | c_default | item | FALSE | 0 |
| death | curtime | item | FALSE | Inf |

## Costs and Utilities

Costs and utilities are introduced below. However, it’s worth noting
that the model is able to run without costs or utilities.

Utilities/Costs/Other outputs are defined by declaring which object
belongs to utilities/costs/other outputs, and whether they need to be
discounted continuously or discretely (instantaneous). These will be
passed to the
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) function.

### Utilities

``` r


util_ongoing <- "q_default"
```

### Costs

``` r


cost_ongoing <- "c_default"
```

## Model

### Model Execution

The model can be run using the function
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) below. We
must define the number of patients to be simulated, the number of
simulations, whether we want to run a PSA or not, the strategy list, the
inputs, events and reactions defined above, utilities, costs and also if
we want any extra output and the level of ipd data desired to be
exported.

It is worth noting that the `psa_bool` argument does not run a PSA
automatically, but is rather an additional input/flag of the model that
we use as a reference to determine whether we want to use a
deterministic or stochastic input. As such, it could also be defined in
`common_all_inputs` as the first item to be defined, and the result
would be the same. However, we recommend it to be defined in
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md).

Note that the distribution chosen, the number of events and the
interaction between events can have a substantial impact on the running
time of the model.

Debugging can be implemented using the argument `debug` in the
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) function.

``` r

#Logic is: per patient, per intervention, per event, react to that event.
results <- run_sim(  
  npats=1000,                               # number of patients to be simulated
  n_sim=1,                                  # number of simulations to run
  psa_bool = FALSE,                         # use PSA or not. If n_sim > 1 and psa_bool = FALSE, then difference in outcomes is due to sampling (number of pats simulated)  
  arm_list = c("int", "noint"),             # intervention list
  common_all_inputs = common_all_inputs,    # inputs common that do not change within a simulation
  common_pt_inputs = common_pt_inputs,      # inputs that change within a simulation but are not affected by the intervention
  unique_pt_inputs = unique_pt_inputs,      # inputs that change within a simulation between interventions
  init_event_list = init_event_list,        # initial event list
  evt_react_list = evt_react_list,          # reaction of events
  util_ongoing_list = util_ongoing,
  cost_ongoing_list = cost_ongoing,
  ipd = 1
)
#> Analysis number: 1
#> Simulation number: 1
#> Time to run simulation 1: 0.76s
#> Time to run analysis 1: 0.76s
#> Total time to run: 0.76s
#> Simulation finalized;
```

## Post-processing of Model Outputs

### Summary of Results

Once the model has been run, we can use the results and summarize them
using the
[`summary_results_det()`](https://pexeasy.ipen.page/reference/summary_results_det.md)
to print the results of the last simulation (if `nsim = 1`, it’s the
deterministic case), and
[`summary_results_sim()`](https://pexeasy.ipen.page/reference/summary_results_sim.md)
to show the PSA results (with the confidence intervals). We can also use
the individual patient data generated by the simulation, which we
collect here to plot in the `psa_ipd` object.

``` r



summary_results_det(results[[1]][[1]]) #print first simulation
#>                         int    noint
#> costs              67887.65 59982.83
#> dcosts                 0.00  7904.83
#> lys                   10.56    10.45
#> dlys                   0.00     0.11
#> qalys                  6.53     6.22
#> dqalys                 0.00     0.31
#> ICER                     NA 73020.23
#> ICUR                     NA 25478.39
#> INMB                     NA  7607.98
#> costs_undisc      113529.74 99850.05
#> dcosts_undisc          0.00 13679.69
#> lys_undisc            16.65    16.42
#> dlys_undisc            0.00     0.23
#> qalys_undisc           9.80     9.34
#> dqalys_undisc          0.00     0.46
#> ICER_undisc              NA 59864.79
#> ICUR_undisc              NA 29932.39
#> INMB_undisc              NA  9171.29
#> c_default          67887.65 59982.83
#> dc_default             0.00  7904.83
#> c_default_undisc  113529.74 99850.05
#> dc_default_undisc      0.00 13679.69
#> q_default              6.53     6.22
#> dq_default             0.00     0.31
#> q_default_undisc       9.80     9.34
#> dq_default_undisc      0.00     0.46

summary_results_sim(results[[1]])
#>                                          int                   noint
#> costs                67,888 (67,888; 67,888) 59,983 (59,983; 59,983)
#> dcosts                              0 (0; 0)    7,905 (7,905; 7,905)
#> lys                        10.6 (10.6; 10.6)       10.4 (10.4; 10.4)
#> dlys                                0 (0; 0)    0.108 (0.108; 0.108)
#> qalys                      6.53 (6.53; 6.53)       6.22 (6.22; 6.22)
#> dqalys                              0 (0; 0)       0.31 (0.31; 0.31)
#> ICER                            NaN (NA; NA) 73,020 (73,020; 73,020)
#> ICUR                            NaN (NA; NA) 25,478 (25,478; 25,478)
#> INMB                            NaN (NA; NA)    7,608 (7,608; 7,608)
#> costs_undisc      113,530 (113,530; 113,530) 99,850 (99,850; 99,850)
#> dcosts_undisc                       0 (0; 0) 13,680 (13,680; 13,680)
#> lys_undisc                 16.6 (16.6; 16.6)       16.4 (16.4; 16.4)
#> dlys_undisc                         0 (0; 0)    0.229 (0.229; 0.229)
#> qalys_undisc                  9.8 (9.8; 9.8)       9.34 (9.34; 9.34)
#> dqalys_undisc                       0 (0; 0)    0.457 (0.457; 0.457)
#> ICER_undisc                     NaN (NA; NA) 59,865 (59,865; 59,865)
#> ICUR_undisc                     NaN (NA; NA) 29,932 (29,932; 29,932)
#> INMB_undisc                     NaN (NA; NA)    9,171 (9,171; 9,171)
#> c_default            67,888 (67,888; 67,888) 59,983 (59,983; 59,983)
#> dc_default                          0 (0; 0)    7,905 (7,905; 7,905)
#> c_default_undisc  113,530 (113,530; 113,530) 99,850 (99,850; 99,850)
#> dc_default_undisc                   0 (0; 0) 13,680 (13,680; 13,680)
#> q_default                  6.53 (6.53; 6.53)       6.22 (6.22; 6.22)
#> dq_default                          0 (0; 0)       0.31 (0.31; 0.31)
#> q_default_undisc              9.8 (9.8; 9.8)       9.34 (9.34; 9.34)
#> dq_default_undisc                   0 (0; 0)    0.457 (0.457; 0.457)

summary_results_sens(results)
#>        arm analysis analysis_name          variable                      value
#>     <char>    <int>        <char>            <fctr>                     <char>
#>  1:    int        1                           costs    67,888 (67,888; 67,888)
#>  2:  noint        1                           costs    59,983 (59,983; 59,983)
#>  3:    int        1                          dcosts                   0 (0; 0)
#>  4:  noint        1                          dcosts       7,905 (7,905; 7,905)
#>  5:    int        1                             lys          10.6 (10.6; 10.6)
#>  6:  noint        1                             lys          10.4 (10.4; 10.4)
#>  7:    int        1                            dlys                   0 (0; 0)
#>  8:  noint        1                            dlys       0.108 (0.108; 0.108)
#>  9:    int        1                           qalys          6.53 (6.53; 6.53)
#> 10:  noint        1                           qalys          6.22 (6.22; 6.22)
#> 11:    int        1                          dqalys                   0 (0; 0)
#> 12:  noint        1                          dqalys          0.31 (0.31; 0.31)
#> 13:    int        1                            ICER               NaN (NA; NA)
#> 14:  noint        1                            ICER    73,020 (73,020; 73,020)
#> 15:    int        1                            ICUR               NaN (NA; NA)
#> 16:  noint        1                            ICUR    25,478 (25,478; 25,478)
#> 17:    int        1                            INMB               NaN (NA; NA)
#> 18:  noint        1                            INMB       7,608 (7,608; 7,608)
#> 19:    int        1                    costs_undisc 113,530 (113,530; 113,530)
#> 20:  noint        1                    costs_undisc    99,850 (99,850; 99,850)
#> 21:    int        1                   dcosts_undisc                   0 (0; 0)
#> 22:  noint        1                   dcosts_undisc    13,680 (13,680; 13,680)
#> 23:    int        1                      lys_undisc          16.6 (16.6; 16.6)
#> 24:  noint        1                      lys_undisc          16.4 (16.4; 16.4)
#> 25:    int        1                     dlys_undisc                   0 (0; 0)
#> 26:  noint        1                     dlys_undisc       0.229 (0.229; 0.229)
#> 27:    int        1                    qalys_undisc             9.8 (9.8; 9.8)
#> 28:  noint        1                    qalys_undisc          9.34 (9.34; 9.34)
#> 29:    int        1                   dqalys_undisc                   0 (0; 0)
#> 30:  noint        1                   dqalys_undisc       0.457 (0.457; 0.457)
#> 31:    int        1                     ICER_undisc               NaN (NA; NA)
#> 32:  noint        1                     ICER_undisc    59,865 (59,865; 59,865)
#> 33:    int        1                     ICUR_undisc               NaN (NA; NA)
#> 34:  noint        1                     ICUR_undisc    29,932 (29,932; 29,932)
#> 35:    int        1                     INMB_undisc               NaN (NA; NA)
#> 36:  noint        1                     INMB_undisc       9,171 (9,171; 9,171)
#> 37:    int        1                       c_default    67,888 (67,888; 67,888)
#> 38:  noint        1                       c_default    59,983 (59,983; 59,983)
#> 39:    int        1                      dc_default                   0 (0; 0)
#> 40:  noint        1                      dc_default       7,905 (7,905; 7,905)
#> 41:    int        1                c_default_undisc 113,530 (113,530; 113,530)
#> 42:  noint        1                c_default_undisc    99,850 (99,850; 99,850)
#> 43:    int        1               dc_default_undisc                   0 (0; 0)
#> 44:  noint        1               dc_default_undisc    13,680 (13,680; 13,680)
#> 45:    int        1                       q_default          6.53 (6.53; 6.53)
#> 46:  noint        1                       q_default          6.22 (6.22; 6.22)
#> 47:    int        1                      dq_default                   0 (0; 0)
#> 48:  noint        1                      dq_default          0.31 (0.31; 0.31)
#> 49:    int        1                q_default_undisc             9.8 (9.8; 9.8)
#> 50:  noint        1                q_default_undisc          9.34 (9.34; 9.34)
#> 51:    int        1               dq_default_undisc                   0 (0; 0)
#> 52:  noint        1               dq_default_undisc       0.457 (0.457; 0.457)
#>        arm analysis analysis_name          variable                      value
#>     <char>    <int>        <char>            <fctr>                     <char>

psa_ipd <- bind_rows(map(results[[1]], "merged_df")) 

psa_ipd[1:10,] |>
  kable() |>
  kable_styling(bootstrap_options = c("striped", "hover", "condensed", "responsive"))
```

| evtname | evttime | prevtime | pat_id | arm | total_lys | total_qalys | total_costs | total_costs_undisc | total_qalys_undisc | total_lys_undisc | lys | qalys | costs | lys_undisc | qalys_undisc | costs_undisc | c_default | q_default | c_default_undisc | q_default_undisc | nexttime | simulation | sensitivity |
|:---|---:|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| sick | 0.00 | 0.00 | 1 | int | 12.22 | 7.31 | 81778 | 109635 | 9.22 | 15.85 | 3.995 | 3.196 | 15980 | 4.298 | 3.438 | 17190 | 15980 | 3.196 | 17190 | 3.438 | 4.30 | 1 | 1 |
| sicker | 4.30 | 0.00 | 1 | int | 12.22 | 7.31 | 81778 | 109635 | 9.22 | 15.85 | 8.225 | 4.112 | 65798 | 11.556 | 5.778 | 92445 | 65798 | 4.112 | 92445 | 5.778 | 15.85 | 1 | 1 |
| death | 15.85 | 4.30 | 1 | int | 12.22 | 7.31 | 81778 | 109635 | 9.22 | 15.85 | 0.000 | 0.000 | 0 | 0.000 | 0.000 | 0 | 0 | 0.000 | 0 | 0.000 | 15.85 | 1 | 1 |
| sick | 0.00 | 0.00 | 2 | int | 26.27 | 16.58 | 164329 | 486404 | 38.42 | 68.09 | 11.469 | 9.175 | 45875 | 14.586 | 11.668 | 58342 | 45875 | 9.175 | 58342 | 11.668 | 14.59 | 1 | 1 |
| sicker | 14.59 | 0.00 | 2 | int | 26.27 | 16.58 | 164329 | 486404 | 38.42 | 68.09 | 14.807 | 7.403 | 118454 | 53.508 | 26.754 | 428062 | 118454 | 7.403 | 428062 | 26.754 | 68.09 | 1 | 1 |
| death | 68.09 | 14.59 | 2 | int | 26.27 | 16.58 | 164329 | 486404 | 38.42 | 68.09 | 0.000 | 0.000 | 0 | 0.000 | 0.000 | 0 | 0 | 0.000 | 0 | 0.000 | 68.09 | 1 | 1 |
| sick | 0.00 | 0.00 | 3 | int | 4.38 | 3.39 | 18957 | 20668 | 3.67 | 4.74 | 4.010 | 3.208 | 16041 | 4.315 | 3.452 | 17261 | 16041 | 3.208 | 17261 | 3.452 | 4.32 | 1 | 1 |
| sicker | 4.32 | 0.00 | 3 | int | 4.38 | 3.39 | 18957 | 20668 | 3.67 | 4.74 | 0.364 | 0.182 | 2916 | 0.426 | 0.213 | 3407 | 2916 | 0.182 | 3407 | 0.213 | 4.74 | 1 | 1 |
| death | 4.74 | 4.32 | 3 | int | 4.38 | 3.39 | 18957 | 20668 | 3.67 | 4.74 | 0.000 | 0.000 | 0 | 0.000 | 0.000 | 0 | 0 | 0.000 | 0 | 0.000 | 4.74 | 1 | 1 |
| sick | 0.00 | 0.00 | 4 | int | 4.57 | 2.78 | 29915 | 32929 | 2.99 | 4.97 | 1.653 | 1.323 | 6613 | 1.702 | 1.362 | 6808 | 6613 | 1.323 | 6808 | 1.362 | 1.70 | 1 | 1 |

We can also check what has been the absolute number of events per
strategy.

| arm   | evtname |    n |
|:------|:--------|-----:|
| int   | death   | 1000 |
| int   | sick    | 1000 |
| int   | sicker  |  732 |
| noint | death   | 1000 |
| noint | sick    | 1000 |
| noint | sicker  |  792 |

### Plots

We now use the data output to plot the histograms/densities of the
simulation.

``` r


data_plot <- results[[1]][[1]]$merged_df |>
  filter(evtname != "sick") |>
  group_by(arm,evtname,simulation) |>
  mutate(median = median(evttime)) |>
  ungroup()

ggplot(data_plot) +
  geom_density(aes(fill = arm, x = evttime),
               alpha = 0.7) +
  geom_vline(aes(xintercept=median,col=arm)) +
  facet_wrap( ~ evtname, scales = "free") +
  scale_y_continuous(expand = c(0, 0)) +
  scale_x_continuous(expand = c(0, 0)) +
  theme_bw()
```

![](example_ssd_files/figure-html/post-processing_plots1-1.png)

We can also plot the patient level incremental QALY/costs.

``` r


data_qaly_cost<- psa_ipd[,.SD[1],by=.(pat_id,arm,simulation)][,.(arm,qaly=total_qalys,cost=total_costs,pat_id,simulation)]
data_qaly_cost[,ps_id:=paste(pat_id,simulation,sep="_")]


mean_data_qaly_cost <- data_qaly_cost |> group_by(arm) |> summarise(across(where(is.numeric),mean))

ggplot(data_qaly_cost,aes(x=qaly, y = cost, col = arm)) + 
  geom_point(alpha=0.15,shape = 21) +
  geom_point(data=mean_data_qaly_cost, aes(x=qaly, y = cost, fill = arm), shape = 21,col="black",size=3) +
  scale_y_continuous(expand = c(0, 0)) +
  scale_x_continuous(expand = c(0, 0)) +
  theme_bw()+
  theme(axis.text.x = element_text(angle = 90, vjust = .5))
```

![](example_ssd_files/figure-html/post-processing_plots-1.png)

## Sensitivity Analysis

### Inputs

We use
[`input_block()`](https://pexeasy.ipen.page/reference/input_block.md)
(from WARDEN v2.02) to simplify the approach on how to automatically
manage PSA and DSA.

`pick_psa` can be used to select the correct PSA distributions.

``` r

#Load some data
list_par <- list(parameter_name = list("util.sick","util.sicker","cost.sick","cost.sicker","cost.int","coef_noint","coef_death","HR_int"),
                              base_value = list(0.8,0.5,3000,7000,1000,log(0.2),log(0.05),0.7),
                              DSA_min = list(0.6,0.3,1000,5000,800,log(0.1),log(0.1),0.5),
                              DSA_max = list(0.9,0.7,5000,9000,2000,log(0.4),log(0.03),0.9),
                              PSA_dist = list("rnorm","rbeta_mse","rgamma_mse","rgamma_mse","rgamma_mse","rnorm","rnorm","rlnorm"),
                              a=list(0.8,0.5,3000,7000,1000,log(0.2),log(0.05),log(0.7)),
                              b=lapply(list(0.8,0.5,3000,7000,1000,log(0.2),log(0.05),log(0.7)), function(x) abs(x/5)),
                              scenario_1=list(0.6,0.3,1000,5000,800,log(0.1),log(0.03),0.5),
                              scenario_2=list(0.9,0.7,5000,9000,2000,log(0.4),log(0.2),log(0.1),0.9)
                              )
common_all_inputs <- input_block(
                       base        = list_par[["base_value"]],
                       psa         = pick_psa(list_par[["PSA_dist"]],rep(1,length(list_par[["PSA_dist"]])),list_par[["a"]],list_par[["b"]]),
                       sens        = list_par,
                       names_out   = list_par[["parameter_name"]],
                       dsa_names   = c("DSA_min","DSA_max")
            ) |>
  add_item(random_seed_sicker_i = sample(1:1000,1000,replace = FALSE),
           random_seed_death_i <- runif(npats)) #we don't add these variables to the sensitivity analysis
```

### Model Execution

``` r

results <- run_sim(  
  npats=100,                               # number of patients to be simulated
  n_sim=1,                                  # number of simulations to run
  psa_bool = FALSE,                         # use PSA or not. If n_sim > 1 and psa_bool = FALSE, then difference in outcomes is due to sampling (number of pats simulated)  
  arm_list = c("int", "noint"),             # intervention list
  common_all_inputs = common_all_inputs,    # inputs common that do not change within a simulation
  common_pt_inputs = common_pt_inputs,      # inputs that change within a simulation but are not affected by the intervention
  unique_pt_inputs = unique_pt_inputs,      # inputs that change within a simulation between interventions
  init_event_list = init_event_list,        # initial event list
  evt_react_list = evt_react_list,          # reaction of events
  util_ongoing_list = util_ongoing,
  cost_ongoing_list = cost_ongoing,
  sensitivity_names = c("DSA_min","DSA_max"),
  sensitivity_bool = TRUE,
  input_out = unlist(list_par[["parameter_name"]])
)
#> n_sensitivity auto-detected as 8 from input_block metadata
#> Analysis number: 1
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 1: 0.1s
#> Analysis number: 2
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Time to run analysis 2: 0.1s
#> Analysis number: 3
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 3: 0.09s
#> Analysis number: 4
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 4: 0.09s
#> Analysis number: 5
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Time to run analysis 5: 0.1s
#> Analysis number: 6
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 6: 0.09s
#> Analysis number: 7
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Time to run analysis 7: 0.1s
#> Analysis number: 8
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 8: 0.09s
#> Analysis number: 9
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 9: 0.09s
#> Analysis number: 10
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Time to run analysis 10: 0.1s
#> Analysis number: 11
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Time to run analysis 11: 0.1s
#> Analysis number: 12
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Time to run analysis 12: 0.1s
#> Analysis number: 13
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 13: 0.09s
#> Analysis number: 14
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Time to run analysis 14: 0.1s
#> Analysis number: 15
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 15: 0.1s
#> Analysis number: 16
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Time to run analysis 16: 0.1s
#> Total time to run: 1.58s
#> Simulation finalized;
```

Alternative deprecated approach using pick_val_v and setting manually
iterators

This approach does not use
[`input_block()`](https://pexeasy.ipen.page/reference/input_block.md),
but instead needs to set manually the iterators as part of the
sensitivity inputs, and then declare `pick_val_V()` and the relevant
arguments in
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) It has
been left as a valid approach to make sure older models using WARDEN
will still run.

In this case, inputs must be created first to change across sensitivity
analysis. To do so, the item list `sensitivity_inputs` can be used. In
this case, we also use
[`pick_val_v()`](https://pexeasy.ipen.page/reference/pick_val_v.md)
which allows the model to automatically pick the relevant value (no PSA,
PSA or sensitivity analysis) based on the corresponding boolean flags of
psa_bool and sensitivity_bool. In this case we also use the `sens`
iterator for each sensitivity analysis and the `n_sensitivity` which is
an argument in
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md).

Note that we have then just changed how the inputs are handled in
common_all_inputs, but the same could be done with unique_pt_inputs, but
in those cases, as the inputs change per patient, the
[`pick_val_v()`](https://pexeasy.ipen.page/reference/pick_val_v.md)function
should be applied within unique_pt_inputs to make sure they are
evaluated when it correspond.

Note that for the psa we are directly calling the distributions and
passing the parameters.Note also that the `sens_name_used` is
automatically computed by the engine and is accessible to the user (it’s
the name of the sensitivity analysis, e.g., “scenario 1”).

The indicator parameter in
[`pick_val_v()`](https://pexeasy.ipen.page/reference/pick_val_v.md) is
used to determine which parameters are left “as is” and which ones are
to be substituted with the sensitivity value. There are two ways to do
this, either by setting it in a binary way (1 or 0), or by using the
indicator as the number of the parameter values to be varied (useful
when several parameters are varied at the same time, or only specific
values of a vector are varied). This can be set by using
`indicator_sens_binary` argument.

Note that
[`pick_val_v()`](https://pexeasy.ipen.page/reference/pick_val_v.md) can
be directly loaded as parameters (in fact, a named list will be loaded
directly by R). A small tweak is needed if it’s the first item added, in
which the item list must be initiated by using
[`add_item()`](https://pexeasy.ipen.page/reference/add_item.md) (see
below). Note that one can use a list of lists in the case where the
base_value or any of the other parameters are vectors instead of
elements of length 1. In this case, we showcase a list but it could also
use a data.frame.

The model is executed as before, just adding the `sensitivity_inputs`,
`sensitivity_names`, `sensitivity_bool` and `n_sensitivity` arguments.
Note that the total number of sensitivity iterations is given not by
n_sensitivity, but by n_sensitivity \* length(sensitivity_names), so in
this case it will be 2 x n_sensitivity, or 2 x 7 = 14. For two scenario
analysis it would be 2 x 1 = 2, with the `indicators` variable defined
in the previous section taking value 1 for all the variables altered in
the scenario, and 0 otherwise.

``` r


#ALTERNATIVE, OLD APPROACH

sensitivity_inputs <-add_item(
            indicators = if(sensitivity_bool){ create_indicators(sens,n_sensitivity*length(sensitivity_names),rep(1,length(list_par[[1]])))}else{
                                rep(1,length(list_par[[1]]))} #vector of indicators, value 0 everywhere except at sens, where it takes value 1 (for dsa_min and dsa_max, if not sensitivity analysis, then we activate all of them, i.e., in a PSA)
                              )

common_all_inputs <- add_item(
            pick_val_v(base        = list_par[["base_value"]],
                       psa         = pick_psa(list_par[["PSA_dist"]],rep(1,length(list_par[["PSA_dist"]])),list_par[["a"]],list_par[["b"]]),
                       sens        = list_par[[sens_name_used]],
                       psa_ind     = psa_bool,
                       sens_ind    = sensitivity_bool,
                       indicator   = indicators,
                       names_out   = list_par[["parameter_name"]]
                       )
            ) |>
  add_item(random_seed_sicker_i = sample(1:1000,1000,replace = FALSE),
           random_seed_death_i <- runif(npats))
results <- run_sim(
  npats=100,                               # number of patients to be simulated
  n_sim=1,                                  # number of simulations to run
  psa_bool = FALSE,                         # use PSA or not. If n_sim > 1 and psa_bool = FALSE, then difference in outcomes is due to sampling (number of pats simulated)
  arm_list = c("int", "noint"),             # intervention list
  common_all_inputs = common_all_inputs,    # inputs common that do not change within a simulation
  common_pt_inputs = common_pt_inputs,      # inputs that change within a simulation but are not affected by the intervention
  unique_pt_inputs = unique_pt_inputs,      # inputs that change within a simulation between interventions
  init_event_list = init_event_list,        # initial event list
  evt_react_list = evt_react_list,          # reaction of events
  util_ongoing_list = util_ongoing,
  cost_ongoing_list = cost_ongoing,
  sensitivity_inputs = sensitivity_inputs,
  sensitivity_names = c("DSA_min","DSA_max"),
  sensitivity_bool = TRUE,
  n_sensitivity = length(list_par[[1]]),
  input_out = unlist(list_par[["parameter_name"]])
)
```

### Check results

We briefly check below that indeed the engine has been changing the
corresponding parameter value.

``` r


data_sensitivity <- bind_rows(map_depth(results,2, "merged_df"))

#Check mean value across iterations as PSA is off
data_sensitivity |> group_by(sensitivity) |> summarise_at(c("util.sick","util.sicker","cost.sick","cost.sicker","cost.int","coef_noint","coef_death","HR_int"),mean)
#> # A tibble: 16 × 9
#>    sensitivity util.sick util.sicker cost.sick cost.sicker cost.int coef_noint
#>          <int>     <dbl>       <dbl>     <dbl>       <dbl>    <dbl>      <dbl>
#>  1           1       0.6         0.5      3000        7000     1000     -1.61 
#>  2           2       0.8         0.3      3000        7000     1000     -1.61 
#>  3           3       0.8         0.5      1000        7000     1000     -1.61 
#>  4           4       0.8         0.5      3000        5000     1000     -1.61 
#>  5           5       0.8         0.5      3000        7000      800     -1.61 
#>  6           6       0.8         0.5      3000        7000     1000     -2.30 
#>  7           7       0.8         0.5      3000        7000     1000     -1.61 
#>  8           8       0.8         0.5      3000        7000     1000     -1.61 
#>  9           9       0.9         0.5      3000        7000     1000     -1.61 
#> 10          10       0.8         0.7      3000        7000     1000     -1.61 
#> 11          11       0.8         0.5      5000        7000     1000     -1.61 
#> 12          12       0.8         0.5      3000        9000     1000     -1.61 
#> 13          13       0.8         0.5      3000        7000     2000     -1.61 
#> 14          14       0.8         0.5      3000        7000     1000     -0.916
#> 15          15       0.8         0.5      3000        7000     1000     -1.61 
#> 16          16       0.8         0.5      3000        7000     1000     -1.61 
#> # ℹ 2 more variables: coef_death <dbl>, HR_int <dbl>
```

### Model Execution, probabilistic DSA

The model is executed as before, just activating the psa_bool option

``` r

results <- run_sim(  
  npats=100,                               
  n_sim=6,                                  
  psa_bool = TRUE,                         
  arm_list = c("int", "noint"),             
  common_all_inputs = common_all_inputs,    
  common_pt_inputs = common_pt_inputs,      
  unique_pt_inputs = unique_pt_inputs,      
  init_event_list = init_event_list,        
  evt_react_list = evt_react_list,          
  util_ongoing_list = util_ongoing,
  cost_ongoing_list = cost_ongoing,
  sensitivity_bool = TRUE,
  sensitivity_names = c("DSA_min","DSA_max"),
  input_out = unlist(list_par[["parameter_name"]])
)
#> n_sensitivity auto-detected as 8 from input_block metadata
#> Analysis number: 1
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.1s
#> Simulation number: 4
#> Time to run simulation 4: 0.1s
#> Simulation number: 5
#> Time to run simulation 5: 0.1s
#> Simulation number: 6
#> Time to run simulation 6: 0.1s
#> Time to run analysis 1: 0.61s
#> Analysis number: 2
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.1s
#> Simulation number: 3
#> Time to run simulation 3: 0.1s
#> Simulation number: 4
#> Time to run simulation 4: 0.09s
#> Simulation number: 5
#> Time to run simulation 5: 0.1s
#> Simulation number: 6
#> Time to run simulation 6: 0.1s
#> Time to run analysis 2: 0.6s
#> Analysis number: 3
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.1s
#> Simulation number: 3
#> Time to run simulation 3: 0.1s
#> Simulation number: 4
#> Time to run simulation 4: 0.16s
#> Simulation number: 5
#> Time to run simulation 5: 0.1s
#> Simulation number: 6
#> Time to run simulation 6: 0.35s
#> Time to run analysis 3: 0.91s
#> Analysis number: 4
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.1s
#> Simulation number: 4
#> Time to run simulation 4: 0.09s
#> Simulation number: 5
#> Time to run simulation 5: 0.1s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 4: 0.56s
#> Analysis number: 5
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.1s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.1s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 5: 0.55s
#> Analysis number: 6
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.1s
#> Simulation number: 4
#> Time to run simulation 4: 0.09s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.1s
#> Time to run analysis 6: 0.56s
#> Analysis number: 7
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.1s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.09s
#> Simulation number: 5
#> Time to run simulation 5: 0.1s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 7: 0.55s
#> Analysis number: 8
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.1s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.11s
#> Time to run analysis 8: 0.57s
#> Analysis number: 9
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.1s
#> Simulation number: 4
#> Time to run simulation 4: 0.09s
#> Simulation number: 5
#> Time to run simulation 5: 0.1s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 9: 0.55s
#> Analysis number: 10
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.1s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.1s
#> Simulation number: 5
#> Time to run simulation 5: 0.1s
#> Simulation number: 6
#> Time to run simulation 6: 0.1s
#> Time to run analysis 10: 0.57s
#> Analysis number: 11
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.09s
#> Simulation number: 5
#> Time to run simulation 5: 0.1s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 11: 0.56s
#> Analysis number: 12
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.14s
#> Simulation number: 4
#> Time to run simulation 4: 0.1s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.11s
#> Time to run analysis 12: 0.62s
#> Analysis number: 13
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.1s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.09s
#> Simulation number: 5
#> Time to run simulation 5: 0.11s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 13: 0.59s
#> Analysis number: 14
#> Simulation number: 1
#> Time to run simulation 1: 0.11s
#> Simulation number: 2
#> Time to run simulation 2: 0.1s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.11s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.11s
#> Time to run analysis 14: 0.6s
#> Analysis number: 15
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.11s
#> Simulation number: 4
#> Time to run simulation 4: 0.09s
#> Simulation number: 5
#> Time to run simulation 5: 0.1s
#> Simulation number: 6
#> Time to run simulation 6: 0.1s
#> Time to run analysis 15: 0.59s
#> Analysis number: 16
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Simulation number: 2
#> Time to run simulation 2: 0.1s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.11s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.11s
#> Time to run analysis 16: 0.6s
#> Total time to run: 9.61s
#> Simulation finalized;
```

### Check results

We briefly check below that indeed the engine has been changing the
corresponding parameter value.

``` r


data_sensitivity <- bind_rows(map_depth(results,2, "merged_df"))

#Check mean value across iterations as PSA is off
data_sensitivity |> group_by(sensitivity) |> summarise_at(c("util.sick","util.sicker","cost.sick","cost.sicker","cost.int","coef_noint","coef_death","HR_int"),mean)
#> # A tibble: 16 × 9
#>    sensitivity util.sick util.sicker cost.sick cost.sicker cost.int coef_noint
#>          <int>     <dbl>       <dbl>     <dbl>       <dbl>    <dbl>      <dbl>
#>  1           1     0.6         0.512     2834.       6998.     992.     -1.69 
#>  2           2     0.890       0.3       2834.       6998.     992.     -1.69 
#>  3           3     0.890       0.512     1000        6998.     992.     -1.69 
#>  4           4     0.890       0.512     2834.       5000      992.     -1.69 
#>  5           5     0.890       0.512     2834.       6998.     800      -1.69 
#>  6           6     0.891       0.510     2845.       6974.     983.     -2.30 
#>  7           7     0.893       0.514     2842.       6997.     991.     -1.69 
#>  8           8     0.890       0.511     2835.       6995.     991.     -1.69 
#>  9           9     0.9         0.512     2834.       6998.     992.     -1.69 
#> 10          10     0.890       0.7       2834.       6998.     992.     -1.69 
#> 11          11     0.890       0.512     5000        6998.     992.     -1.69 
#> 12          12     0.890       0.512     2834.       9000      992.     -1.69 
#> 13          13     0.890       0.512     2834.       6998.    2000      -1.69 
#> 14          14     0.891       0.511     2848.       6983.     985.     -0.916
#> 15          15     0.892       0.514     2844.       6991.     988.     -1.69 
#> 16          16     0.890       0.512     2835.       6999.     992.     -1.69 
#> # ℹ 2 more variables: coef_death <dbl>, HR_int <dbl>
```

### Model Execution, Simple PSA

The model is executed as before, just activating the psa_bool option and
deactivating the sensitivity_bool and removing sensitivity_names

``` r

results <- run_sim(  
  npats=100,                               
  n_sim=10,                                  
  psa_bool = TRUE,                         
  arm_list = c("int", "noint"),             
  common_all_inputs = common_all_inputs,    
  common_pt_inputs = common_pt_inputs,      
  unique_pt_inputs = unique_pt_inputs,      
  init_event_list = init_event_list,        
  evt_react_list = evt_react_list,          
  util_ongoing_list = util_ongoing,
  cost_ongoing_list = cost_ongoing,
  sensitivity_bool = FALSE,
  input_out = unlist(list_par[["parameter_name"]])
)
#> Analysis number: 1
#> Simulation number: 1
#> Time to run simulation 1: 0.11s
#> Simulation number: 2
#> Time to run simulation 2: 0.11s
#> Simulation number: 3
#> Time to run simulation 3: 0.1s
#> Simulation number: 4
#> Time to run simulation 4: 0.13s
#> Simulation number: 5
#> Time to run simulation 5: 0.11s
#> Simulation number: 6
#> Time to run simulation 6: 0.1s
#> Simulation number: 7
#> Time to run simulation 7: 0.11s
#> Simulation number: 8
#> Time to run simulation 8: 0.1s
#> Simulation number: 9
#> Time to run simulation 9: 0.34s
#> Simulation number: 10
#> Time to run simulation 10: 0.1s
#> Time to run analysis 1: 1.31s
#> Total time to run: 1.31s
#> Simulation finalized;
```

### Check results

We briefly check below that indeed the engine has been changing the
corresponding parameter values.

``` r


data_simulation <- bind_rows(map_depth(results,2, "merged_df"))

#Check mean value across iterations as PSA is off
data_simulation |> group_by(simulation) |> summarise_at(c("util.sick","util.sicker","cost.sick","cost.sicker","cost.int","coef_noint","coef_death","HR_int"),mean)
#> # A tibble: 10 × 9
#>    simulation util.sick util.sicker cost.sick cost.sicker cost.int coef_noint
#>         <int>     <dbl>       <dbl>     <dbl>       <dbl>    <dbl>      <dbl>
#>  1          1     1.02        0.571     2497.       8817.    1597.      -1.08
#>  2          2     1.21        0.305     3249.       6031.     845.      -1.83
#>  3          3     0.998       0.633     3529.       6358.     725.      -2.12
#>  4          4     0.719       0.517     2216.       6439.     846.      -1.59
#>  5          5     0.740       0.426     3242.       7230.     833.      -2.07
#>  6          6     0.673       0.625     2406.       7013.    1056.      -1.51
#>  7          7     0.471       0.548     2601.       8025.    1518.      -1.37
#>  8          8     0.939       0.538     5140.       5650.    1062.      -1.65
#>  9          9     0.703       0.543     2493.       7983.    1130.      -1.78
#> 10         10     0.929       0.447     2230.       4857.     777.      -1.51
#> # ℹ 2 more variables: coef_death <dbl>, HR_int <dbl>
```
