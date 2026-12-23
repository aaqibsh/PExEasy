# How to Avoid Using Cycles to Speed Up Model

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

This document shows how one can substantially reduce running time in
models where cycle events are used by utilizing three features of
WARDEN: 1) per cycle costs and qalys, 2) time to event predictions which
take into account time-varying covariates through
[`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) and 3)
adjustment of ongoing outputs to be corrected by cycle-type of
adjustments (e.g., utility adjustment by age) through
[`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md).

Note as well that this approach to avoid cycles could smoothly handle
treatment waning, changes in covariates (like weight, BMI, etc), etc.

### Main options

``` r

library(PExEasy)
library(flexsurv)
#> Loading required package: survival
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
library(tidyr)
```

``` r

options(scipen = 999)
options(digits=3)
options(tibble.print_max = 50)
```

## Model using cycles

This is a very simple model, where we just have a time to death given by
an exponential, but the underlying risk changes every year given by a
patient-specific time covariate. This means that in the traditional
approach, we would create yearly cycles to make the adjustments to the
time to event.

Additionally, we have a multiplicative utility age adjustment factor, so
at every yearly cycle we also adjust for that factor.

Treatment costs are yearly as well, so we add them as an instantaneous
cost at every cycle, including time 0.

### Inputs

``` r


common_all_inputs <-add_item(input = {
  u_bs <- 0.8
  u_age <- 1 - seq(from = 0, to = 0.5, by = 0.005)
  bs_rate <- 0.07
  trt_eff <- 0.02
})  

common_pt_inputs <- add_item(input={
    bs_age <- rnorm(1,40,5)
    time_cov <- runif(1)/500
    luck <- runif(1)
}) 


unique_pt_inputs <- add_item(input = {
    cost_trt_ins <- ifelse(arm=="int",1000,500)
    bs_rate <- bs_rate - ifelse(arm=="int",trt_eff,0)
    bs_rate_f <- function(.time){bs_rate + (time_cov * floor(.time))}

})


init_event_list <- 
  add_tte(arm=c("int","noint"), evts = c("start","cycle","death") ,input={
    start <- 0
    cycle <- 1
    death <- qcond_exp(luck, rate = bs_rate)
  })



evt_react_list <-
  add_reactevt(name_evt = "start",
               input = {
                 new_rate <- bs_rate
                 q_default <- u_bs * u_age[min(100,floor(curtime + bs_age))]
                 cost_trt <- cost_trt_ins
               }) |>
  add_reactevt(name_evt = "cycle",
               input = {
                 # if(curtime >= 100 - bs_age){
                 #   curtime <- Inf
                 # }
              
              new_event(c(cycle = curtime + 1))
                 
              q_default <- u_bs * u_age[min(100,floor(curtime + bs_age))]
              if(curtime<5){
              cost_trt <- cost_trt_ins
              }
              
              old_rate <- new_rate
              new_rate <- bs_rate_f(curtime)
              prev_surv <- 1 - pexp(curtime - 1, old_rate)
              cur_surv <- 1 - pexp(curtime, old_rate)
              
              luck <- luck_adj(prevsurv = prev_surv, cursurv = cur_surv, luck = luck, condq = TRUE)
              ttdeath <- qcond_exp(luck, rate = new_rate) + curtime
              modify_event(c(death = max(curtime, ttdeath)))

               })|>
  add_reactevt(name_evt = "death",
               input = {
                 curtime <- Inf
               }) 

util_ongoing <- "q_default"

cost_instant <- "cost_trt"

results <- run_sim(  
  npats=5000,                               
  n_sim=1,                                  
  psa_bool = FALSE,                         
  arm_list = c("int", "noint"),             
  common_all_inputs = common_all_inputs,   
  common_pt_inputs = common_pt_inputs,      
  unique_pt_inputs = unique_pt_inputs,
  init_event_list = init_event_list,        
  evt_react_list = evt_react_list,          
  util_ongoing_list = util_ongoing,
  cost_instant_list = cost_instant,
  ipd = 2, input_out = c("luck","time_cov")
)
#> Analysis number: 1
#> Simulation number: 1
#> Patient-arm data aggregated across events by selecting the last value for input_out items.
#> Time to run simulation 1: 11.94s
#> Time to run analysis 1: 11.94s
#> Total time to run: 12.03s
#> Simulation finalized;
```

### Summary of Results

    #>                       int    noint
    #> costs             4274.26  2062.38
    #> dcosts               0.00  2211.89
    #> lys                 11.37     9.40
    #> dlys                 0.00     1.97
    #> qalys                6.89     5.76
    #> dqalys               0.00     1.13
    #> ICER                   NA  1123.56
    #> ICUR                   NA  1957.10
    #> INMB                   NA 54297.43
    #> costs_undisc      4516.80  2177.00
    #> dcosts_undisc        0.00  2339.80
    #> lys_undisc          16.38    12.68
    #> dlys_undisc          0.00     3.70
    #> qalys_undisc         9.67     7.63
    #> dqalys_undisc        0.00     2.04
    #> ICER_undisc            NA   632.65
    #> ICUR_undisc            NA  1147.45
    #> INMB_undisc            NA 99616.28
    #> cost_trt          4274.26  2062.38
    #> dcost_trt            0.00  2211.89
    #> cost_trt_undisc   4516.80  2177.00
    #> dcost_trt_undisc     0.00  2339.80
    #> luck                 0.03     0.04
    #> dluck                0.00    -0.01
    #> q_default            6.89     5.76
    #> dq_default           0.00     1.13
    #> q_default_undisc     9.67     7.63
    #> dq_default_undisc    0.00     2.04
    #> time_cov             0.00     0.00
    #> dtime_cov            0.00     0.00

| pat_id | arm | total_lys | total_qalys | total_costs | total_lys_undisc | total_qalys_undisc | total_costs_undisc | cost_trt | q_default | q_default_undisc | cost_trt_undisc | nexttime | number_events | luck | time_cov | simulation | sensitivity |
|---:|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | int | 1.78 | 1.168 | 1971 | 1.83 | 1.200 | 2000 | 1971 | 1.168 | 1.200 | 2000 | 4.67 | 3 | 0.041 | 0.001 | 1 | 1 |
| 1 | noint | 1.29 | 0.844 | 985 | 1.31 | 0.861 | 1000 | 985 | 0.844 | 0.861 | 1000 | 3.63 | 3 | 0.022 | 0.001 | 1 | 1 |
| 2 | int | 4.47 | 3.024 | 4717 | 4.79 | 3.243 | 5000 | 4717 | 3.024 | 3.243 | 5000 | 19.59 | 6 | 0.039 | 0.000 | 1 | 1 |
| 2 | noint | 3.26 | 2.215 | 1914 | 3.43 | 2.329 | 2000 | 1914 | 2.215 | 2.329 | 2000 | 12.86 | 5 | 0.030 | 0.000 | 1 | 1 |
| 3 | int | 2.83 | 1.758 | 2913 | 2.96 | 1.835 | 3000 | 2913 | 1.758 | 1.835 | 3000 | 8.92 | 4 | 0.050 | 0.002 | 1 | 1 |
| 3 | noint | 2.09 | 1.299 | 1457 | 2.16 | 1.341 | 1500 | 1457 | 1.299 | 1.341 | 1500 | 7.31 | 4 | 0.012 | 0.002 | 1 | 1 |
| 4 | int | 2.30 | 1.436 | 2913 | 2.38 | 1.487 | 3000 | 2913 | 1.436 | 1.487 | 3000 | 7.76 | 4 | 0.020 | 0.002 | 1 | 1 |
| 4 | noint | 1.68 | 1.054 | 985 | 1.73 | 1.081 | 1000 | 985 | 1.054 | 1.081 | 1000 | 4.45 | 3 | 0.051 | 0.002 | 1 | 1 |
| 5 | int | 7.67 | 4.951 | 4717 | 8.70 | 5.608 | 5000 | 4717 | 4.951 | 5.608 | 5000 | 53.40 | 10 | 0.036 | 0.000 | 1 | 1 |
| 5 | noint | 5.72 | 3.718 | 2359 | 6.27 | 4.071 | 2500 | 2359 | 3.718 | 4.071 | 2500 | 33.54 | 8 | 0.019 | 0.000 | 1 | 1 |

## Model avoiding cycles

We now avoid to use cycles.

To fix the time to death with time varying covariates, we use `timecov`
with yearly updates (`dt = 1`) and passing the parameter as a function
of time, so the function automatically iterates over each year to obtain
the relevant time to event. This means we can obtain the final time to
event in one go at start. While still iterative, it’s less time
consuming than having events created at every year. Note that if we had
a continuous time changing covariate, we could still approximate it
quite well by using `dt = 0.01` (every 3.5 days updates).

The multiplicative utility age adjustment factor is implemented by
[`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md), a
function that given an expression that changes with time, reweighs the
evaluated values by the ongoing discounting factor that would apply so
that even if a single value is returned, the discounted outcome will
still be the same as in the traditional cycle approach. Note however
that undiscounted outcomes will not be correct (in this case we do not
care about it, but we could just create another value like
`other_q_default` where the
[`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) is used
with 0 discounting, and that value will be correct undiscounted). The
very small difference INMB comes from rounding effects.

Treatment costs are yearly, so we just use the per cycle approach
instead of instantaneous costs at every year.

### Inputs

``` r


common_all_inputs <-add_item(input = {
  u_bs <- 0.8
  u_age <- 1 - seq(from = 0, to = 0.5, by = 0.005)
  bs_rate <- 0.07
  trt_eff <- 0.02
  
  #set costs as cycle
  cost_trt_cycle_l <- 1
  cost_trt_cycle_starttime <- 0
  cost_trt_max_cycles <- 5
})  

common_pt_inputs <- add_item(input={
    bs_age <- rnorm(1,40,5)
    time_cov <- runif(1)/500
    luck <- runif(1)
}) 


unique_pt_inputs <- add_item(input = {
    cost_trt <- ifelse(arm=="int",1000,500)
    bs_rate <- bs_rate - ifelse(arm=="int",trt_eff,0)
    #rate is a function of time, with yearly changes
    bs_rate_f <- function(.time){bs_rate + (time_cov * floor(.time))}
   
})


init_event_list <- 
  add_tte(arm=c("int","noint"), evts = c("start","death") ,input={
    start <- 0
    #we can immediately know what the final TTE will be even with time changing covariates
    death <- qtimecov(luck = luck,a_fun = bs_rate_f,dist = "exp", dt = 1)$tte
  })



evt_react_list <-
  add_reactevt(name_evt = "start",
               input = {
                 new_rate <- bs_rate
                 #this is the way to obtain utility adjustment by age as a single value, it reweighs the u_age by their discounting value so final discounted outcomes are correct
                 adj_factor <- adj_val(
                   curtime,
                   next_event()$time,
                   by = 1,
                   u_age[min(100,floor(.time + bs_age))],
                   discount = drq
                   )
                 q_default <- u_bs * adj_factor
               }) |>
  add_reactevt(name_evt = "death",
               input = {
                 curtime <- Inf
               }) 

util_ongoing <- "q_default"

cost_cycle <- "cost_trt"

results2 <- run_sim(  
  npats=5000,                               
  n_sim=1,                                  
  psa_bool = FALSE,                         
  arm_list = c("int", "noint"),             
  common_all_inputs = common_all_inputs,   
  common_pt_inputs = common_pt_inputs,      
  unique_pt_inputs = unique_pt_inputs,
  init_event_list = init_event_list,        
  evt_react_list = evt_react_list,          
  util_ongoing_list = util_ongoing,
  cost_cycle_list = cost_cycle,
  ipd = 2, input_out = c("luck","time_cov")
)
#> Analysis number: 1
#> Simulation number: 1
#> Patient-arm data aggregated across events by selecting the last value for input_out items.
#> Time to run simulation 1: 3.13s
#> Time to run analysis 1: 3.13s
#> Total time to run: 3.13s
#> Simulation finalized;
```

### Summary of Results

    #>                               int     noint
    #> costs                     4274.26   2062.38
    #> dcosts                       0.00   2211.89
    #> lys                         11.37      9.40
    #> dlys                         0.00      1.97
    #> qalys                        6.89      5.76
    #> dqalys                       0.00      1.13
    #> ICER                           NA   1123.62
    #> ICUR                           NA   1957.18
    #> INMB                           NA  54295.10
    #> costs_undisc              4516.80   2177.00
    #> dcosts_undisc                0.00   2339.80
    #> lys_undisc                  16.38     12.68
    #> dlys_undisc                  0.00      3.70
    #> qalys_undisc                 9.84      7.72
    #> dqalys_undisc                0.00      2.12
    #> ICER_undisc                    NA    633.11
    #> ICUR_undisc                    NA   1102.43
    #> INMB_undisc                    NA 103780.33
    #> cost_trt                  4274.26   2062.38
    #> dcost_trt                    0.00   2211.89
    #> cost_trt_cycle_l             2.00      2.00
    #> dcost_trt_cycle_l            0.00      0.00
    #> cost_trt_cycle_starttime     0.00      0.00
    #> dcost_trt_cycle_starttime    0.00      0.00
    #> cost_trt_max_cycles         10.00     10.00
    #> dcost_trt_max_cycles         0.00      0.00
    #> cost_trt_undisc           4516.80   2177.00
    #> dcost_trt_undisc             0.00   2339.80
    #> luck                         0.50      0.50
    #> dluck                        0.00      0.00
    #> q_default                    6.89      5.76
    #> dq_default                   0.00      1.13
    #> q_default_undisc             9.84      7.72
    #> dq_default_undisc            0.00      2.12
    #> time_cov                     0.00      0.00
    #> dtime_cov                    0.00      0.00

| pat_id | arm | total_lys | total_qalys | total_costs | total_lys_undisc | total_qalys_undisc | total_costs_undisc | cost_trt | cost_trt_cycle_l | cost_trt_cycle_starttime | cost_trt_max_cycles | q_default | q_default_undisc | cost_trt_undisc | nexttime | number_events | luck | time_cov | simulation | sensitivity |
|---:|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | int | 1.78 | 1.168 | 1971 | 1.83 | 1.200 | 2000 | 1971 | 2 | 0 | 10 | 1.168 | 1.200 | 2000 | 3.67 | 2 | 0.088 | 0.001 | 1 | 1 |
| 1 | noint | 1.29 | 0.844 | 985 | 1.31 | 0.861 | 1000 | 985 | 2 | 0 | 10 | 0.844 | 0.861 | 1000 | 2.63 | 2 | 0.088 | 0.001 | 1 | 1 |
| 2 | int | 4.47 | 3.024 | 4717 | 4.79 | 3.244 | 5000 | 4717 | 2 | 0 | 10 | 3.024 | 3.244 | 5000 | 9.59 | 2 | 0.214 | 0.000 | 1 | 1 |
| 2 | noint | 3.26 | 2.215 | 1914 | 3.43 | 2.329 | 2000 | 1914 | 2 | 0 | 10 | 2.215 | 2.329 | 2000 | 6.86 | 2 | 0.214 | 0.000 | 1 | 1 |
| 3 | int | 2.83 | 1.758 | 2913 | 2.96 | 1.836 | 3000 | 2913 | 2 | 0 | 10 | 1.758 | 1.836 | 3000 | 5.92 | 2 | 0.142 | 0.002 | 1 | 1 |
| 3 | noint | 2.09 | 1.299 | 1457 | 2.16 | 1.341 | 1500 | 1457 | 2 | 0 | 10 | 1.299 | 1.341 | 1500 | 4.31 | 2 | 0.142 | 0.002 | 1 | 1 |
| 4 | int | 2.30 | 1.436 | 2913 | 2.38 | 1.487 | 3000 | 2913 | 2 | 0 | 10 | 1.436 | 1.487 | 3000 | 4.76 | 2 | 0.115 | 0.002 | 1 | 1 |
| 4 | noint | 1.68 | 1.054 | 985 | 1.73 | 1.081 | 1000 | 985 | 2 | 0 | 10 | 1.054 | 1.081 | 1000 | 3.45 | 2 | 0.115 | 0.002 | 1 | 1 |
| 5 | int | 7.67 | 4.951 | 4717 | 8.70 | 5.615 | 5000 | 4717 | 2 | 0 | 10 | 4.951 | 5.615 | 5000 | 17.40 | 2 | 0.358 | 0.000 | 1 | 1 |
| 5 | noint | 5.72 | 3.718 | 2359 | 6.27 | 4.074 | 2500 | 2359 | 2 | 0 | 10 | 3.718 | 4.074 | 2500 | 12.54 | 2 | 0.358 | 0.000 | 1 | 1 |
