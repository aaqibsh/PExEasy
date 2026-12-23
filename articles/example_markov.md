# Example for a Markov Model

> This article comes from the
> [WARDEN](https://CRAN.R-project.org/package=WARDEN) package, whose
> code PExEasy includes (see
> [`?PExEasy`](https://pexeasy.ipen.page/reference/PExEasy-package.md)).
> Its functions work as in WARDEN, loaded with
> [`library(PExEasy)`](https://github.com/aaqibsh/PExEasy), except that
> each simulated patient draws random numbers of its own (see
> [`?run_sim`](https://pexeasy.ipen.page/reference/run_sim.md)), so the
> simulations’ results differ from those of WARDEN’s article.
>
> Changed by PEx Easy on 22 December 2026: the model runs with
> `accum_backwards = TRUE` (see *Model Execution*). Each `cycle` event
> sets the costs and QALYs of the cycle that has just ended, which
> WARDEN’s article counts forward, from the event to the next one, so
> its totals count the starting cohort twice and leave out the last
> cycle (4.90 instead of 4.00 undiscounted QALYs without the
> intervention).

## Introduction

This document runs a discrete event simulation model in the context of a
simple cohort Markov model with 4 states. Note that this same exercise
could be done from a patient simulation approach (microsimulation)
rather than the cohort one.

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

#Show all numbers, no scientific notation
options(scipen = 999)
```

### Model Concept

The model is a simple Markov model with 4 states whose transition matrix
can be found below. In order to run a pure Markov model within these
functions, we will define each event as each cycle. We will generate an
initial trace and at each event (cycle) we will update the trace by
multiplying it by the transition matrix. Costs and QALYs can be computed
in a similar fashion by multiplying the trace times the cost and the
utility.

### Load Data

The dummy data is generated below. The data structure should be as
defined below, otherwise it will give problems.

``` r

#Utilities
util.data <- data.frame( name = c("util1" ,"util2" ,"util3" ,"util4"),
                         value = c(0.9,0.75,0.6,0),
                         se=rep(0.02,4),
                         stringsAsFactors = FALSE
)


#Costs
cost.data <- data.frame( name = c("cost1" ,"cost2" ,"cost3" ,"cost4","cost_int"),
                         value = c(1000,3000,6000,0,1000),
                         stringsAsFactors = FALSE
) |>
  mutate(se= value/5)
```

## General inputs with delayed execution

Initial inputs and flags that will be used in the model can be defined
below. We can define inputs that are common to all patients
(`common_all_inputs`) within a simulation, inputs that are unique to a
patient independently of the treatment (e.g. natural death, defined in
`common_pt_inputs`), and inputs that are unique to that patient and that
treatment (`unique_pt_inputs`). Items can be included through the
`add_item` function, and can be used in subsequent items. All these
inputs are generated before the events and the reaction to events are
executed. Furthermore, the program first executes `common_all_inputs`,
then `common_pt_inputs` and then `unique_pt_inputs`. So one could use
the items generated in `common_all_inputs` in `unique_pt_inputs`.

We also define here the specific utilities and costs that will be used
in the model. It is strongly recommended to assign unnamed objects if
they are going to be processed in the model. In this case, we’re only
using `util_v` and `cost_v` as an intermediate input and these objects
will not be processed (we just use them to make the code more readable),
so it’s fine if we name them.

We define here our initial trace, the number of cycles to be simulated,
the transition matrices and the initial cycle time (i.e. 0).

It is important to note that the QALYs and Costs used are of length 1.
If they were of length \> 1, the model would expand the data, so instead
of having each event as a row, the event would have 4 rows (1 per
state). This means more processing of the results data would be needed
in order for it to provide the correct results.

``` r

#Put objects here that do not change on any patient or intervention loop, for example costs and utilities
common_all_inputs <-
  add_item(max_n_cycles = 30) |>
  input_block(base            = util.data$value,
              psa             = pick_psa(rep("rbeta_mse", nrow(util.data)), rep(1, nrow(util.data)),
                                         util.data$value, util.data$se),
              sens            = NULL,
              names_out       = util.data[, "name"],
              sens_indicators = rep(0L, nrow(util.data)),
              indicator_sens_binary = TRUE) |>
  input_block(base            = cost.data$value,
              psa             = pick_psa(rep("rgamma_mse", nrow(cost.data)), rep(1, nrow(cost.data)),
                                         cost.data$value, cost.data$se),
              sens            = NULL,
              names_out       = cost.data[, "name"],
              sens_indicators = rep(0L, nrow(cost.data)),
              indicator_sens_binary = TRUE)


#Put objects here that change as we loop through treatments for each patient (e.g. events can affect fl.tx, but events do not affect nat.os.s)
#common across arm but changes per pt could be implemented here (if (arm==)... )
unique_pt_inputs <- add_item(
                            trace = c(1,0,0,0), #initialize trace, everyone at state 1
                            transition = if( arm=="noint"){ 
                                            matrix(c(0.4,0.3,0.2,0.1,
                                            0.1,0.4,0.3,0.2,
                                            0.1,0.1,0.5,0.3,
                                            0,0,0,1),nrow=4,byrow=T)
                                         } else{
                                            matrix(c(0.5,0.3,0.1,0.1,
                                                     0.2,0.4,0.3,0.1,
                                                     0.1,0.2,0.5,0.2,
                                                     0,0,0,1),nrow=4,byrow=T)
                                              }, # In this case we have two different matrices, note this could also be a single matrix using symbolic RRs or similar
                            
                            #Alternative approach
                            # rr = ifelse(arm=="noint",1,0.9),
                            # transition_2 = matrix(c(0.4,0.3,0.2,0.1,
                            #                 0.1,0.4,0.3,0.2,
                            #                 0.1,0.1,0.5,0.3,
                            #                 0,0,0,1),nrow=4,byrow=T) * rr,
                            # transition_2 = cbind(1-rowSums(transition_2[,-1]),transition_2[,-1]) ,
                            cycle_time = 0,
                            q_default =  trace %*% c(util1,util2,util3,util4), #utilities weighted by state to get QALY
                            c_default = if(arm=="noint"){
                               trace %*% c(cost1+ cost_int,cost2+ cost_int,cost3+ cost_int,cost4)
                             } else{
                               trace %*% c(cost1,cost2,cost3,cost4)
                             }
)
```

## Events

### Add Initial Events

In our model, the events are `start and cycle`.

``` r

init_event_list <- 
  add_tte(arm=c("noint","int"),evts=c("start","cycle"),input={ #intervention
    start <- 0
    cycle <- 1
    
  }) 
```

### Add Reaction to Those Events

The explanation on how these part works can be seen in any of the other
models.

In this Markov model case, in the event `start` we generate as many
cycles as we need. At each `cycle` event we update the time of the cycle
to keep track of it when we produce the output of the model and we
update the trace. Finally, when all the events are over, we finish the
simulation by setting `curtime` to infinity.

Alternatively, we could just use the start event and iterate over each
cycle, saving everything into an array. That alternative option is not
described here as it would involve some tweaking after running the model
(as we would not be using the time dimension, so e.g., the discounting
would be assuming previous time of 0 and current time of 0 instead of a
vector of times, so the results would require post-processing to be
adequate).

``` r


evt_react_list <-
  add_reactevt(name_evt = "start",
               input = {
                   new_event(list("cycle" = curtime + 1))
               }) |>
  add_reactevt(name_evt = "cycle",
               input = {

                 q_default <- trace %*% c(util1,util2,util3,util4)
                 c_default <- if(arm=="noint"){
                                 trace %*% c(cost1+ cost_int,cost2+ cost_int,cost3+ cost_int,cost4)
                               } else{
                                 trace %*% c(cost1,cost2,cost3,cost4)
                               }
                   cycle_time <- cycle_time + 1
                   trace <- trace %*% transition #or transition_2
                   
                 
                 if (max_n_cycles == cycle_time) {
                   curtime <- Inf #Indicate end of simulation for patient
                 } else{
                   new_event(list("cycle" = curtime + 1))
                 }
               }) 
```

## Costs and Utilities

Costs and utilities are introduced below. However, it’s worth noting
that the model is able to run without costs or utilities.

#### Utilities

``` r



util_ongoing <- "q_default"
  
```

#### Costs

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
time of the model. Since we are taking a cohort approach, we just need
to indicate `npats = 1`.

Each `cycle` event sets the costs and QALYs of the cycle that has just
ended, from the trace before it moves on, so `accum_backwards = TRUE`
makes [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md)
count them from the previous event to this one. By default, it counts
the values set at an event from that event to the next one.

``` r

#Logic is: per patient, per intervention, per event, react to that event.
results <- run_sim(  
  npats=1,                               # number of patients, recommended to set to 1000 if using PSA as it takes quite a while
  n_sim=1,                                  # if >1, then PSA, otherwise deterministic
  psa_bool = FALSE,
  arm_list = c("int", "noint"),             # intervention list
  common_all_inputs = common_all_inputs,    # inputs common that do not change within a simulation
  unique_pt_inputs = unique_pt_inputs,      # inputs that change within a simulation between interventions
  init_event_list = init_event_list,        # initial event list
  evt_react_list = evt_react_list,          # reaction of events
  util_ongoing_list = util_ongoing,
  cost_ongoing_list = cost_ongoing,
  accum_backwards = TRUE,                   # count each cycle's rewards back to the previous event
  input_out = c(                            # list of additional outputs (Flags, etc) that the user wants to export for each patient and event
    "trace",
    "cycle_time"
  )
)
#> Analysis number: 1
#> Simulation number: 1
#> Time to run simulation 1: 0.26s
#> Time to run analysis 1: 0.27s
#> Total time to run: 0.27s
#> Simulation finalized;
```

## Post-processing of Model Outputs

### Summary of Results

Once the model has been run, we can use the results and summarize them
using the `summary_results_det` to print the results of the last
simulation (if nsim=1, it’s the deterministic case), and
`summary_results_sim` to show the PSA results (with the confidence
intervals). We can also use the individual patient data generated by the
simulation, which we collect here in the `psa_ipd` object. Note that the
data for life years is wrong, as the model assumes we are running a
patient simulation data and therefore it’s adding the 4 states together,
inflating the total life years. We can manually adjust this to get the
correct life years. Note that the trace data is exported separately as
it’s of length \> 1.

``` r


summary_results_det(results[[1]][[1]]) #will print the last simulation!
#>                        int     noint
#> costs             18534.53  18935.84
#> dcosts                0.00   -401.31
#> lys                  19.89     19.89
#> dlys                  0.00      0.00
#> qalys                 5.07      3.59
#> dqalys                0.00      1.49
#> ICER                    NA      -Inf
#> ICUR                    NA   -270.21
#> INMB                    NA  74659.10
#> costs_undisc      22891.52  21681.18
#> dcosts_undisc         0.00   1210.34
#> lys_undisc           30.00     30.00
#> dlys_undisc           0.00      0.00
#> qalys_undisc          6.03      4.00
#> dqalys_undisc         0.00      2.03
#> ICER_undisc             NA       Inf
#> ICUR_undisc             NA    596.17
#> INMB_undisc             NA 100298.75
#> c_default         18534.53  18935.84
#> dc_default            0.00   -401.31
#> c_default_undisc  22891.52  21681.18
#> dc_default_undisc     0.00   1210.34
#> cycle_time           30.00     30.00
#> dcycle_time           0.00      0.00
#> q_default             5.07      3.59
#> dq_default            0.00      1.49
#> q_default_undisc      6.03      4.00
#> dq_default_undisc     0.00      2.03

psa_ipd <- bind_rows(map(results[[1]], "merged_df"))

traces <- data.table::rbindlist(results[[1]][[1]]$extradata_raw)

trace_t <- cbind(traces, 
psa_ipd[rep(seq(1, nrow(psa_ipd)), each = 4)]) |>
  mutate(state = rep(seq(1:4),62))

trace_t[1:10,] |>
  kable() |>
  kable_styling(bootstrap_options = c("striped", "hover", "condensed", "responsive"))
```

| trace | evtname | evttime | prevtime | pat_id | arm | total_lys | total_qalys | total_costs | total_costs_undisc | total_qalys_undisc | total_lys_undisc | lys | qalys | costs | lys_undisc | qalys_undisc | costs_undisc | cycle_time | c_default | q_default | c_default_undisc | q_default_undisc | simulation | sensitivity | state |
|---:|:---|---:|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1.00 | start | 0 | 0 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.0000000 | 0.0000000 | 0.0000 | 0 | 0.000 | 0 | 0 | 0.0000 | 0.0000000 | 0 | 0.000 | 1 | 1 | 1 |
| 0.00 | start | 0 | 0 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.0000000 | 0.0000000 | 0.0000 | 0 | 0.000 | 0 | 0 | 0.0000 | 0.0000000 | 0 | 0.000 | 1 | 1 | 2 |
| 0.00 | start | 0 | 0 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.0000000 | 0.0000000 | 0.0000 | 0 | 0.000 | 0 | 0 | 0.0000 | 0.0000000 | 0 | 0.000 | 1 | 1 | 3 |
| 0.00 | start | 0 | 0 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.0000000 | 0.0000000 | 0.0000 | 0 | 0.000 | 0 | 0 | 0.0000 | 0.0000000 | 0 | 0.000 | 1 | 1 | 4 |
| 0.50 | cycle | 1 | 0 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.9853651 | 0.8868286 | 985.3651 | 1 | 0.900 | 1000 | 1 | 985.3651 | 0.8868286 | 1000 | 0.900 | 1 | 1 | 1 |
| 0.30 | cycle | 1 | 0 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.9853651 | 0.8868286 | 985.3651 | 1 | 0.900 | 1000 | 1 | 985.3651 | 0.8868286 | 1000 | 0.900 | 1 | 1 | 2 |
| 0.10 | cycle | 1 | 0 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.9853651 | 0.8868286 | 985.3651 | 1 | 0.900 | 1000 | 1 | 985.3651 | 0.8868286 | 1000 | 0.900 | 1 | 1 | 3 |
| 0.10 | cycle | 1 | 0 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.9853651 | 0.8868286 | 985.3651 | 1 | 0.900 | 1000 | 1 | 985.3651 | 0.8868286 | 1000 | 0.900 | 1 | 1 | 4 |
| 0.32 | cycle | 2 | 1 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.9566652 | 0.7031489 | 1913.3304 | 1 | 0.735 | 2000 | 2 | 1913.3304 | 0.7031489 | 2000 | 0.735 | 1 | 1 | 1 |
| 0.29 | cycle | 2 | 1 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.9566652 | 0.7031489 | 1913.3304 | 1 | 0.735 | 2000 | 2 | 1913.3304 | 0.7031489 | 2000 | 0.735 | 1 | 1 | 2 |

``` r


life_years <-  trace_t  |> 
  group_by(arm) |>
  filter(state!=4) |> #erase death state for LY computation
  mutate(ly_final = lys*lag(trace,3L)) |> #multiply by previous trace
summarise(ly_final = sum(ly_final,na.rm = TRUE)) #get final discounted life years

life_years |>
  kable() |>
  kable_styling(bootstrap_options = c("striped", "hover", "condensed", "responsive"))
```

| arm   | ly_final |
|:------|---------:|
| int   | 6.503353 |
| noint | 4.667071 |

``` r


results[[1]][[1]][["total_lys"]][["int"]] <- life_years$ly_final[life_years$arm=="int"]
results[[1]][[1]][["total_lys"]][["noint"]] <- life_years$ly_final[life_years$arm=="noint"]

summary_results_det(results[[1]][[1]]) 
#>                        int     noint
#> costs             18534.53  18935.84
#> dcosts                0.00   -401.31
#> lys                   6.50      4.67
#> dlys                  0.00      1.84
#> qalys                 5.07      3.59
#> dqalys                0.00      1.49
#> ICER                    NA   -218.55
#> ICUR                    NA   -270.21
#> INMB                    NA  74659.10
#> costs_undisc      22891.52  21681.18
#> dcosts_undisc         0.00   1210.34
#> lys_undisc           30.00     30.00
#> dlys_undisc           0.00      0.00
#> qalys_undisc          6.03      4.00
#> dqalys_undisc         0.00      2.03
#> ICER_undisc             NA       Inf
#> ICUR_undisc             NA    596.17
#> INMB_undisc             NA 100298.75
#> c_default         18534.53  18935.84
#> dc_default            0.00   -401.31
#> c_default_undisc  22891.52  21681.18
#> dc_default_undisc     0.00   1210.34
#> cycle_time           30.00     30.00
#> dcycle_time           0.00      0.00
#> q_default             5.07      3.59
#> dq_default            0.00      1.49
#> q_default_undisc      6.03      4.00
#> dq_default_undisc     0.00      2.03
```

We can also check each of the cycles

| evtname | evttime | prevtime | pat_id | arm | total_lys | total_qalys | total_costs | total_costs_undisc | total_qalys_undisc | total_lys_undisc | lys | qalys | costs | lys_undisc | qalys_undisc | costs_undisc | cycle_time | c_default | q_default | c_default_undisc | q_default_undisc | simulation | sensitivity |
|:---|---:|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| start | 0 | 0 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.0000000 | 0.0000000 | 0.000000 | 0 | 0.0000000 | 0.000000 | 0 | 0.000000 | 0.0000000 | 0.000000 | 0.0000000 | 1 | 1 |
| cycle | 1 | 0 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.9853651 | 0.8868286 | 985.365150 | 1 | 0.9000000 | 1000.000000 | 1 | 985.365150 | 0.8868286 | 1000.000000 | 0.9000000 | 1 | 1 |
| cycle | 2 | 1 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.9566652 | 0.7031489 | 1913.330387 | 1 | 0.7350000 | 2000.000000 | 2 | 1913.330387 | 0.7031489 | 2000.000000 | 0.7350000 | 1 | 1 |
| cycle | 3 | 2 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.9288012 | 0.5753923 | 2164.106700 | 1 | 0.6195000 | 2330.000000 | 3 | 2164.106700 | 0.5753923 | 2330.000000 | 0.6195000 | 1 | 1 |
| cycle | 4 | 3 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.9017487 | 0.4772054 | 2047.871293 | 1 | 0.5292000 | 2271.000000 | 4 | 2047.871293 | 0.4772054 | 2271.000000 | 0.5292000 | 1 | 1 |
| cycle | 5 | 4 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.8754842 | 0.3981308 | 1808.575204 | 1 | 0.4547550 | 2065.800000 | 5 | 1808.575204 | 0.3981308 | 2065.800000 | 0.4547550 | 1 | 1 |
| cycle | 6 | 5 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.8499846 | 0.3330482 | 1551.536451 | 1 | 0.3918285 | 1825.370000 | 6 | 1551.536451 | 0.3330482 | 1825.370000 | 0.3918285 | 1 | 1 |
| cycle | 7 | 6 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.8252278 | 0.2789419 | 1314.242115 | 1 | 0.3380181 | 1592.581000 | 7 | 1314.242115 | 0.2789419 | 1592.581000 | 0.3380181 | 1 | 1 |
| cycle | 8 | 7 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.8011920 | 0.2337538 | 1106.963135 | 1 | 0.2917575 | 1381.645200 | 8 | 1106.963135 | 0.2337538 | 1381.645200 | 0.2917575 | 1 | 1 |
| cycle | 9 | 8 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.7778563 | 0.1959348 | 930.008387 | 1 | 0.2518907 | 1195.604290 | 9 | 930.008387 | 0.1959348 | 1195.604290 | 0.2518907 | 1 | 1 |
| cycle | 10 | 9 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.7552003 | 0.1642530 | 780.444398 | 1 | 0.2174960 | 1033.426971 | 10 | 780.444398 | 0.1642530 | 1033.426971 | 0.2174960 | 1 | 1 |
| cycle | 11 | 10 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.7332042 | 0.1377011 | 654.593094 | 1 | 0.1878073 | 892.784143 | 11 | 654.593094 | 0.1377011 | 892.784143 | 0.1878073 | 1 | 1 |
| cycle | 12 | 11 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.7118487 | 0.1154440 | 548.906845 | 1 | 0.1621750 | 771.100386 | 12 | 548.906845 | 0.1154440 | 771.100386 | 0.1621750 | 1 | 1 |
| cycle | 13 | 12 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.6911153 | 0.0967855 | 460.234894 | 1 | 0.1400425 | 665.930708 | 13 | 460.234894 | 0.0967855 | 665.930708 | 0.1400425 | 1 | 1 |
| cycle | 14 | 13 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.6709857 | 0.0811430 | 385.868597 | 1 | 0.1209310 | 575.077213 | 14 | 385.868597 | 0.0811430 | 575.077213 | 0.1209310 | 1 | 1 |
| cycle | 15 | 14 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.6514424 | 0.0680288 | 323.511562 | 1 | 0.1044279 | 496.608049 | 15 | 323.511562 | 0.0680288 | 496.608049 | 0.1044279 | 1 | 1 |
| cycle | 16 | 15 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.6324684 | 0.0570341 | 271.228835 | 1 | 0.0901770 | 428.841723 | 16 | 271.228835 | 0.0570341 | 428.841723 | 0.0901770 | 1 | 1 |
| cycle | 17 | 16 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.6140470 | 0.0478164 | 227.394499 | 1 | 0.0778710 | 370.321010 | 17 | 227.394499 | 0.0478164 | 370.321010 | 0.0778710 | 1 | 1 |
| cycle | 18 | 17 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.5961621 | 0.0400885 | 190.644009 | 1 | 0.0672442 | 319.785512 | 18 | 190.644009 | 0.0400885 | 319.785512 | 0.0672442 | 1 | 1 |
| cycle | 19 | 18 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.5787982 | 0.0336095 | 159.832822 | 1 | 0.0580677 | 276.146036 | 19 | 159.832822 | 0.0336095 | 276.146036 | 0.0580677 | 1 | 1 |
| cycle | 20 | 19 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.5619400 | 0.0281776 | 134.001170 | 1 | 0.0501435 | 238.461714 | 20 | 134.001170 | 0.0281776 | 238.461714 | 0.0501435 | 1 | 1 |
| cycle | 21 | 20 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.5455728 | 0.0236236 | 112.344323 | 1 | 0.0433006 | 205.919951 | 21 | 112.344323 | 0.0236236 | 205.919951 | 0.0433006 | 1 | 1 |
| cycle | 22 | 21 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.5296823 | 0.0198057 | 94.187579 | 1 | 0.0373916 | 177.818996 | 22 | 94.187579 | 0.0198057 | 177.818996 | 0.0373916 | 1 | 1 |
| cycle | 23 | 22 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.5142547 | 0.0166047 | 78.965269 | 1 | 0.0322889 | 153.552843 | 23 | 78.965269 | 0.0166047 | 153.552843 | 0.0322889 | 1 | 1 |
| cycle | 24 | 23 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.4992764 | 0.0139211 | 66.203141 | 1 | 0.0278826 | 132.598181 | 24 | 66.203141 | 0.0139211 | 132.598181 | 0.0278826 | 1 | 1 |
| cycle | 25 | 24 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.4847344 | 0.0116712 | 55.503589 | 1 | 0.0240776 | 114.503105 | 25 | 55.503589 | 0.0116712 | 114.503105 | 0.0240776 | 1 | 1 |
| cycle | 26 | 25 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.4706159 | 0.0097850 | 46.533267 | 1 | 0.0207918 | 98.877383 | 26 | 46.533267 | 0.0097850 | 98.877383 | 0.0207918 | 1 | 1 |
| cycle | 27 | 26 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.4569086 | 0.0082035 | 39.012701 | 1 | 0.0179545 | 85.384032 | 27 | 39.012701 | 0.0082035 | 85.384032 | 0.0179545 | 1 | 1 |
| cycle | 28 | 27 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.4436006 | 0.0068777 | 32.707586 | 1 | 0.0155043 | 73.732058 | 28 | 32.707586 | 0.0068777 | 73.732058 | 0.0155043 | 1 | 1 |
| cycle | 29 | 28 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.4306802 | 0.0057662 | 27.421484 | 1 | 0.0133885 | 63.670176 | 29 | 27.421484 | 0.0057662 | 63.670176 | 0.0133885 | 1 | 1 |
| cycle | 30 | 29 | 1 | int | 19.893 | 5.073559 | 18534.53 | 22891.52 | 6.032475 | 30 | 0.4181361 | 0.0048342 | 22.989707 | 1 | 0.0115614 | 54.981394 | 30 | 22.989707 | 0.0048342 | 54.981394 | 0.0115614 | 1 | 1 |
| start | 0 | 0 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.0000000 | 0.0000000 | 0.000000 | 0 | 0.0000000 | 0.000000 | 0 | 0.000000 | 0.0000000 | 0.000000 | 0.0000000 | 1 | 1 |
| cycle | 1 | 0 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.9853651 | 0.8868286 | 1970.730299 | 1 | 0.9000000 | 2000.000000 | 1 | 1970.730299 | 0.8868286 | 2000.000000 | 0.9000000 | 1 | 1 |
| cycle | 2 | 1 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.9566652 | 0.6744490 | 3252.661659 | 1 | 0.7050000 | 3400.000000 | 2 | 3252.661659 | 0.6744490 | 3400.000000 | 0.7050000 | 1 | 1 |
| cycle | 3 | 2 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.9288012 | 0.5071254 | 3111.483883 | 1 | 0.5460000 | 3350.000000 | 3 | 3111.483883 | 0.5071254 | 3350.000000 | 0.5460000 | 1 | 1 |
| cycle | 4 | 3 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.9017487 | 0.3803576 | 2556.457559 | 1 | 0.4218000 | 2835.000000 | 4 | 2556.457559 | 0.3803576 | 2835.000000 | 0.4218000 | 1 | 1 |
| cycle | 5 | 4 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.8754842 | 0.2851802 | 1985.510556 | 1 | 0.3257400 | 2267.900000 | 5 | 1985.510556 | 0.2851802 | 2267.900000 | 0.3257400 | 1 | 1 |
| cycle | 6 | 5 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.8499846 | 0.2138340 | 1508.782224 | 1 | 0.2515740 | 1775.070000 | 6 | 1508.782224 | 0.2138340 | 1775.070000 | 0.2515740 | 1 | 1 |
| cycle | 7 | 6 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.8252278 | 0.1603515 | 1136.965028 | 1 | 0.1943118 | 1377.759000 | 7 | 1136.965028 | 0.1603515 | 1377.759000 | 0.1943118 | 1 | 1 |
| cycle | 8 | 7 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.8011920 | 0.1202519 | 854.115179 | 1 | 0.1500913 | 1066.055500 | 8 | 854.115179 | 0.1202519 | 1066.055500 | 0.1500913 | 1 | 1 |
| cycle | 9 | 8 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.7778563 | 0.0901824 | 640.916099 | 1 | 0.1159371 | 823.951750 | 9 | 640.916099 | 0.0901824 | 823.951750 | 0.1159371 | 1 | 1 |
| cycle | 10 | 9 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.7552003 | 0.0676327 | 480.749312 | 1 | 0.0895559 | 636.585139 | 10 | 480.749312 | 0.0676327 | 636.585139 | 0.0895559 | 1 | 1 |
| cycle | 11 | 10 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.7332042 | 0.0507216 | 360.562665 | 1 | 0.0691780 | 491.762949 | 11 | 360.562665 | 0.0507216 | 491.762949 | 0.0691780 | 1 | 1 |
| cycle | 12 | 11 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.7118487 | 0.0380391 | 270.411596 | 1 | 0.0534370 | 379.872265 | 12 | 270.411596 | 0.0380391 | 379.872265 | 0.0534370 | 1 | 1 |
| cycle | 13 | 12 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.6911153 | 0.0285277 | 202.798450 | 1 | 0.0412778 | 293.436496 | 13 | 202.798450 | 0.0285277 | 293.436496 | 0.0412778 | 1 | 1 |
| cycle | 14 | 13 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.6709857 | 0.0213946 | 152.090644 | 1 | 0.0318854 | 226.667483 | 14 | 152.090644 | 0.0213946 | 226.667483 | 0.0318854 | 1 | 1 |
| cycle | 15 | 14 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.6514424 | 0.0160451 | 114.061746 | 1 | 0.0246301 | 175.091057 | 15 | 114.061746 | 0.0160451 | 175.091057 | 0.0246301 | 1 | 1 |
| cycle | 16 | 15 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.6324684 | 0.0120332 | 85.541620 | 1 | 0.0190257 | 135.250426 | 16 | 85.541620 | 0.0120332 | 135.250426 | 0.0190257 | 1 | 1 |
| cycle | 17 | 16 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.6140470 | 0.0090244 | 64.152697 | 1 | 0.0146966 | 104.475225 | 17 | 64.152697 | 0.0090244 | 104.475225 | 0.0146966 | 1 | 1 |
| cycle | 18 | 17 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.5961621 | 0.0067679 | 48.111885 | 1 | 0.0113525 | 80.702688 | 18 | 48.111885 | 0.0067679 | 80.702688 | 0.0113525 | 1 | 1 |
| cycle | 19 | 18 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.5787982 | 0.0050757 | 36.081937 | 1 | 0.0087693 | 62.339410 | 19 | 36.081937 | 0.0050757 | 62.339410 | 0.0087693 | 1 | 1 |
| cycle | 20 | 19 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.5619400 | 0.0038065 | 27.059970 | 1 | 0.0067739 | 48.154555 | 20 | 27.059970 | 0.0038065 | 48.154555 | 0.0067739 | 1 | 1 |
| cycle | 21 | 20 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.5455728 | 0.0028547 | 20.293865 | 1 | 0.0052326 | 37.197356 | 21 | 20.293865 | 0.0028547 | 37.197356 | 0.0052326 | 1 | 1 |
| cycle | 22 | 21 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.5296823 | 0.0021409 | 15.219565 | 1 | 0.0040419 | 28.733383 | 22 | 15.219565 | 0.0021409 | 28.733383 | 0.0040419 | 1 | 1 |
| cycle | 23 | 22 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.5142547 | 0.0016056 | 11.414048 | 1 | 0.0031222 | 22.195322 | 23 | 11.414048 | 0.0016056 | 22.195322 | 0.0031222 | 1 | 1 |
| cycle | 24 | 23 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.4992764 | 0.0012041 | 8.560067 | 1 | 0.0024118 | 17.144947 | 24 | 8.560067 | 0.0012041 | 17.144947 | 0.0024118 | 1 | 1 |
| cycle | 25 | 24 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.4847344 | 0.0009031 | 6.419699 | 1 | 0.0018630 | 13.243746 | 25 | 6.419699 | 0.0009031 | 13.243746 | 0.0018630 | 1 | 1 |
| cycle | 26 | 25 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.4706159 | 0.0006773 | 4.814510 | 1 | 0.0014391 | 10.230233 | 26 | 4.814510 | 0.0006773 | 10.230233 | 0.0014391 | 1 | 1 |
| cycle | 27 | 26 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.4569086 | 0.0005079 | 3.610685 | 1 | 0.0011116 | 7.902422 | 27 | 3.610685 | 0.0005079 | 7.902422 | 0.0011116 | 1 | 1 |
| cycle | 28 | 27 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.4436006 | 0.0003809 | 2.707865 | 1 | 0.0008587 | 6.104286 | 28 | 2.707865 | 0.0003809 | 6.104286 | 0.0008587 | 1 | 1 |
| cycle | 29 | 28 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.4306802 | 0.0002857 | 2.030788 | 1 | 0.0006633 | 4.715303 | 29 | 2.030788 | 0.0002857 | 4.715303 | 0.0006633 | 1 | 1 |
| cycle | 30 | 29 | 1 | noint | 19.893 | 3.588404 | 18935.84 | 21681.18 | 4.002293 | 30 | 0.4181361 | 0.0002142 | 1.523007 | 1 | 0.0005124 | 3.642372 | 30 | 1.523007 | 0.0002142 | 3.642372 | 0.0005124 | 1 | 1 |

### Plots

We now use the data to plot the traces.

``` r


ggplot(trace_t,aes(x=evttime,y = trace,col=arm)) + geom_line() + facet_wrap(~state)
```

![](example_markov_files/figure-html/post-processing_plots1-1.png)
