# Degeling et al. (2025) using WARDEN instead of simmer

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

This document makes use of the code provided by [Degeling et
al. (2025)](https://link.springer.com/article/10.1007/s40258-025-00983-8)
which use simmer in their original approach, to showcase how the same
model would be written with WARDEN instead of using simmer, reflecting
on the advantages and disadvantages of each approach.

Note that the model used is not resource constrained, so in WARDEN we
would use with the `constrained = FALSE` argument (which is FALSE by
default). We will then see an alternative approach that could have been
taken in the model design to simplify the code and reduce the number of
events defined.

In this document I have made a few modifications to ensure the random
numbers used are cloned for a patient across arms, that way we should be
able to reduce the number of simulations needed to achieve convergence.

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

rllogiscure <- function(n = 1, cure, shape, scale) ifelse(runif(n) < cure, Inf, flexsurv::rllogis(n = n, shape = shape, scale = scale))

qllogiscure <- function(q1=0.5,q2=0.5, cure, shape, scale) ifelse(q1 < cure, Inf, flexsurv::qllogis(q2, shape = shape, scale = scale))

#Load the data directly

df_survival_models <- data.frame(
  d_RF_R_1_low_dist = "llogis cure",
  d_RF_R_1_low_cure = 0.488186991523229,
  d_RF_R_1_low_shape = 1.77977114896326,
  d_RF_R_1_low_scale = 1.38283630454774,
  d_RF_R_1_high_dist = "llogis cure",
  d_RF_R_1_high_cure = 0.214810267441731,
  d_RF_R_1_high_shape = 1.77977114896326,
  d_RF_R_1_high_scale = 0.789492793640768,
  d_RF_R_2_low_dist = "llogis cure",
  d_RF_R_2_low_cure = 0.65641085001312,
  d_RF_R_2_low_shape = 1.77977114896326,
  d_RF_R_2_low_scale = 1.58521155099032,
  d_RF_R_2_high_dist = "llogis cure",
  d_RF_R_2_high_cure = 0.353984786085761,
  d_RF_R_2_high_shape = 1.77977114896326,
  d_RF_R_2_high_scale = 0.905033438728147,
  d_RF_D_dist = "gompertz",
  d_RF_D_shape = 0.100559042221505,
  d_RF_D_rate = 0.00665743407339234,
  d_R_D_1_dist = "llogis",
  d_R_D_1_shape = 1.485045044099,
  d_R_D_1_scale = 1.00935168932233,
  d_R_D_2_dist = "llogis",
  d_R_D_2_shape = 1.44829250447263,
  d_R_D_2_scale = 0.810984232666931
)

fit_RF_R <- list()

fit_RF_R$coefficients <- c(theta = -0.0472608287028634, shape = 0.576484788040251, scale = 0.324136683094238, 
`rxLev+5FU` = 0.694601105199585, node4 = -1.24890939590147, `scale(rxLev+5FU)` = 0.136581185984944, 
`scale(node4)` = -0.560501256173105)

fit_RF_R$cov <- structure(c(0.0196583147504792, 0.00156218752250396, -0.00257474768797604, 
-0.016302156542927, -0.0100195566305646, 0.00134971798565362, 
0.00170701620954217, 0.00156218752250396, 0.00365083117648361, 
-0.00128500487043069, -0.000244113496363589, 2.02965101911069e-05, 
-0.000143663350415706, 0.000680998903126475, -0.00257474768797604, 
-0.00128500487043069, 0.0092867442776243, 0.00151695259640943, 
0.00133526552969664, -0.00625680296067579, -0.00661478811857714, 
-0.016302156542927, -0.000244113496363589, 0.00151695259640943, 
0.0338463064763289, -0.0025154671522777, -0.00322763710020272, 
-9.12647224737586e-05, -0.0100195566305646, 2.02965101911069e-05, 
0.00133526552969664, -0.0025154671522777, 0.0454732545912484, 
0.00012107663391756, -0.00307943086438432, 0.00134971798565362, 
-0.000143663350415706, -0.00625680296067579, -0.00322763710020272, 
0.00012107663391756, 0.0148872736561986, 0.000478467611046574, 
0.00170701620954217, 0.000680998903126475, -0.00661478811857714, 
-9.12647224737586e-05, -0.00307943086438432, 0.000478467611046574, 
0.0149353581264385), dim = c(7L, 7L), dimnames = list(c("theta", 
"shape", "scale", "rxLev+5FU", "node4", "scale(rxLev+5FU)", "scale(node4)"
), c("theta", "shape", "scale", "rxLev+5FU", "node4", "scale(rxLev+5FU)", 
"scale(node4)")))

fit_R_D <- list()

fit_R_D$coefficients <-c(shape = 0.395445104521237, scale = 0.00930823299238263, `rxLev+5FU` = -0.218814899889124, 
`shape(rxLev+5FU)` = -0.0250598251068813)

fit_R_D$cov <- structure(c(0.00464605840970939, -0.000117142438483793, 0.000117142438483891, 
-0.00464605840970939, -0.000117142438483793, 0.00796369089713632, 
-0.00796369089713637, 0.000117142438483782, 0.000117142438483891, 
-0.00796369089713637, 0.0198528324519912, 0.000147891836828856, 
-0.00464605840970939, 0.000117142438483782, 0.000147891836828856, 
0.0112399289334457), dim = c(4L, 4L), dimnames = list(c("shape", 
"scale", "rxLev+5FU", "shape(rxLev+5FU)"), c("shape", "scale", 
"rxLev+5FU", "shape(rxLev+5FU)")))
```

``` r

options(scipen = 999)
options(digits=3)
options(tibble.print_max = 50)
```

## “One to one conversion”

The first way to create the model is by copying the approach taken in
the original paper. We will then reformulate this structure to get the
same outcomes but simplifying the model structure thanks to WARDEN per
cycle outcome recording.

### Inputs

As with any model, we need to load inputs, set initial TTE, event
reactions, utilities/costs, etc. We’ll first replicate the deterministic
analysis, and will then redo the inputs to use the probabilistic
analysis, showcasing as well how
[`input_block()`](https://pexeasy.ipen.page/reference/input_block.md)
function can be used to have everything done at once.

``` r


common_all_inputs <-add_item(input = {
                      drc         <- 0.04 
                      drq         <- 0.015
                      p_highrisk  <- 0.6
                      d_BS_shape <- df_survival_models$d_RF_D_shape
                      d_BS_rate  <- df_survival_models$d_RF_D_rate
                      d_TTR_cure_1_low  <- df_survival_models$d_RF_R_1_low_cure
                      
                      d_TTR_cure_1_high <- df_survival_models$d_RF_R_1_high_cure
                      d_TTR_cure_2_low  <- df_survival_models$d_RF_R_2_low_cure
                      d_TTR_cure_2_high <- df_survival_models$d_RF_R_2_high_cure
                      
                      d_TTR_shape_1_low  <- df_survival_models$d_RF_R_1_low_shape
                      d_TTR_shape_1_high <- df_survival_models$d_RF_R_1_high_shape
                      d_TTR_shape_2_low  <- df_survival_models$d_RF_R_2_low_shape
                      d_TTR_shape_2_high <- df_survival_models$d_RF_R_2_high_shape
                      
                      d_TTR_scale_1_low  <- df_survival_models$d_RF_R_1_low_scale
                      d_TTR_scale_1_high <- df_survival_models$d_RF_R_1_high_scale
                      d_TTR_scale_2_low  <- df_survival_models$d_RF_R_2_low_scale
                      d_TTR_scale_2_high <- df_survival_models$d_RF_R_2_high_scale
                      
                      # Adjuvant treatment costs
                      c_adjuvant_cycle_1 <- 5000
                      c_adjuvant_cycle_2 <- 15000
                      
                      # Utility during adjuvant treatment
                      u_adjuvant <- 0.70
                      
                      # Other adjuvant treatment parameters
                      t_adjuvant_cycle      <- 3/52 # in years
                      n_max_adjuvant_cycles <- 10
                      
                      # Probability of toxicities during a cycle
                      # - conditional on treatment arm
                      p_tox_1 <- 0.20
                      p_tox_2 <- 0.40
                      
                      # Costs of toxicities
                      c_tox <- 2000
                      
                      # Disutility of toxicities
                      u_dis_tox <- 0.10
                      
                      
                      ## DISEASE MONITORING
                      
                      # Cost of a monitoring cycle
                      c_monitor <- 1000
                      
                      # Utility while free of recurrence
                      u_diseasefree <- 0.80
                      
                      # Other disease monitoring parameters
                      t_monitor_cycle      <- 1 # in years
                      n_max_monitor_cycles <- 5
                      
                      
                      ## RECURRENCE OF DISEASE
                      
                      # Log-logistic distribution for the time-to-death due to cancer after recurrence                    (TTD)
                      # - conditional on treatment arm
                      d_TTD_shape_1 <- df_survival_models$d_R_D_1_shape
                      d_TTD_shape_2 <- df_survival_models$d_R_D_2_shape
                      
                      d_TTD_scale_1 <- df_survival_models$d_R_D_1_scale
                      d_TTD_scale_2 <- df_survival_models$d_R_D_2_scale
                      
                      # Cost of treatment for advanced disease
                      c_advanced <- 40000
                      
                      # Utility during advanced disease
                      u_advanced <- 0.60
                      
})  


#Put objects here that do not change as we loop through treatments for a patient
#We preload the random numbers to clone them across arms for a given patient
common_pt_inputs <- add_item(input={
    HighRisk <- as.integer(runif(1) < p_highrisk)
  
    random_adv <- runif(1)
    random_tox <- runif(10) #max of 10 instances
    random_cure1 <- runif(1)
    random_cure2 <- runif(1)
}) 

unique_pt_inputs <- add_item(input = {
    AdjuvantCycles <- 0
    MonitorCycles <- 0
    Toxicities <- 0
    n_tox <- 0
    q_total <- u_adjuvant
    p_toxicity <- if(arm == "one") {p_tox_1} else {p_tox_2}
    c_adjuvant_cycle <- if(arm == "one") {c_adjuvant_cycle_1} else {c_adjuvant_cycle_2}

})
```

### Events

#### Add Initial Events

We initialize the event times as in the original code. As we are only
interested in replicating the final results, we focus on the key events
and interactions. We have relabeled “TTR” as “advanced”.

``` r

init_event_list <- 
  add_tte(arm=c("one","two"), evts = c("trt_cycle","monitor_cycle","advanced","death") , other_inp ="fl_adv",input={
    trt_cycle <- 0
    monitor_cycle <- t_monitor_cycle
  # Sampling BS, we don't need to use the random number as the seed is reset before this chunk is executed automatically
  death <- rgompertz(n = 1, shape = d_BS_shape, rate = d_BS_rate)
  
  # Sampling TTR conditional on arm and HighRisk
  if(arm == "one" & HighRisk == 0) {
    advanced <- qllogiscure(q1 = random_cure1,
                            q2 = random_cure2,
                            cure   = d_TTR_cure_1_low, 
                            shape  = d_TTR_shape_1_low, 
                            scale  = d_TTR_scale_1_low)
  } else if(arm == "one" & HighRisk == 1) {
    advanced <- qllogiscure(q1 = random_cure1,
                            q2 = random_cure2,
                            cure   = d_TTR_cure_1_high, 
                            shape  = d_TTR_shape_1_high, 
                            scale  = d_TTR_scale_1_high)
  } else if(arm == "two" & HighRisk == 0) {
    advanced <- qllogiscure(q1 = random_cure1,
                            q2 = random_cure2,
                            cure   = d_TTR_cure_2_low, 
                            shape  = d_TTR_shape_2_low, 
                            scale  = d_TTR_scale_2_low)
  } else if(arm == "two" & HighRisk == 1) {
    advanced <- qllogiscure(q1 = random_cure1,
                            q2 = random_cure2,
                            cure   = d_TTR_cure_2_high, 
                            shape  = d_TTR_shape_2_high, 
                            scale  = d_TTR_scale_2_high)
  } else { 
    stop("This should not happen in selecting the advanced distribution!");
  }
  
    
  })
```

#### Add Reaction to Those Events

It’s interesting to note that while in the paper they mention Toxicities
accumulate (and that is true at the “global” level), the local value of
Toxicities when it’s executing the adjustment to QALYs and Costs stays
being 0 and 1 (i.e., as if the toxicity disutility lasts only during the
treatment cycle). For the sake of replication, we keep that
interpretation here.

``` r

evt_react_list <-
  add_reactevt(name_evt = "trt_cycle",
               input = {
                   AdjuvantCycles <- AdjuvantCycles + 1
                   
                   Toxicities <- if(random_tox[AdjuvantCycles] < p_toxicity){1} else{0}
                   n_tox <- n_tox + Toxicities
                   
                   
                   cost_adj <- c_adjuvant_cycle + Toxicities*c_tox
                   q_total <- u_adjuvant - Toxicities*u_dis_tox
  
                   #we create new treatment cycle if possible, if not we call monitoring at end of cycle
                   if(AdjuvantCycles<n_max_adjuvant_cycles){
                     new_event(c(trt_cycle = t_adjuvant_cycle + curtime))
                   } else{
                     modify_event(c(monitor_cycle = t_adjuvant_cycle + curtime))
                   }
                   
               }) |>
  add_reactevt(name_evt = "monitor_cycle",
               input = {
                 MonitorCycles <- MonitorCycles + 1
                 cost_monitor <- c_monitor
                 q_total <- u_diseasefree
                 
                 if(MonitorCycles<n_max_monitor_cycles){
                  new_event(c(monitor_cycle = curtime + t_monitor_cycle))
                 }
               }) |>
  add_reactevt(name_evt = "advanced",
               input = {
                 modify_event(c(trt_cycle = Inf, monitor_cycle = Inf)) #remove the trt_cycle and monitor_cycle event
                 
                 # Sample TTD based on arm
                if(arm == "one") {
                  TTD <- qllogis(random_adv,
                                 shape = d_TTD_shape_1,
                                 scale = d_TTD_scale_1)
                } else if(arm == "two") {
                  TTD <- qllogis(random_adv,
                                 shape = d_TTD_shape_2,
                                 scale = d_TTD_scale_2)
                } else { 
                  stop("This should not happen in selecting the TTD distribution!");
                }
                final_TTD <- TTD+curtime
                # Check whether TTD is lower than BS, if not correct to BS.
                 if(get_event("death") > final_TTD){
                   modify_event(c(death = final_TTD)) 
                 }
                q_total <- u_advanced
                cost_advanced <- c_advanced
                 
               })|>
  add_reactevt(name_evt = "death",
               input = {
                 curtime   <- Inf #exits simulation, no need to remove other evts
               }) 
```

### Costs and Utilities

``` r


util_ongoing <- "q_total"

cost_instant <- c("cost_adj","cost_monitor","cost_advanced")
```

### Model

#### Model Execution

For the sake of reducing running times of this vignette, we have pre-run
all results, so we leave a small run only to showcase results.

``` r

results <- run_sim(  
  npats=5000,                               # number of patients to be simulated
  n_sim=1,                                  # number of simulations to run
  psa_bool = FALSE,                         # use PSA or not. If n_sim > 1 and psa_bool = FALSE, then difference in outcomes is due to sampling (number of pats simulated)  
  arm_list = c("one", "two"),             # intervention list
  common_all_inputs = common_all_inputs,    # inputs common that do not change within a simulation
  common_pt_inputs = common_pt_inputs,      # inputs that change within a simulation but are not affected by the intervention
  unique_pt_inputs = unique_pt_inputs,
  init_event_list = init_event_list,        # initial event list
  evt_react_list = evt_react_list,          # reaction of events
  util_ongoing_list = util_ongoing,
  cost_instant_list = cost_instant,
  ipd = 2
)
#> Analysis number: 1
#> Simulation number: 1
#> Patient-arm data aggregated across events by selecting the last value for input_out items.
#> Time to run simulation 1: 9.46s
#> Time to run analysis 1: 9.46s
#> Total time to run: 9.46s
#> Simulation finalized;
```

### Post-processing of Model Outputs

#### Summary of Example Results

``` r



summary_results_det(results[[1]][[1]], arm ="two") #print first simulation
#>                            one       two
#> costs                 76584.37 170286.05
#> dcosts                93701.68      0.00
#> lys                       8.55     10.83
#> dlys                      2.28      0.00
#> qalys                     6.53      8.43
#> dqalys                    1.90      0.00
#> ICER                  41091.50        NA
#> ICUR                  49422.11        NA
#> INMB                   1095.65        NA
#> costs_undisc          78708.60 173255.80
#> dcosts_undisc         94547.20      0.00
#> lys_undisc               10.05     12.91
#> dlys_undisc               2.86      0.00
#> qalys_undisc              7.71     10.07
#> dqalys_undisc             2.36      0.00
#> ICER_undisc           33100.90        NA
#> ICUR_undisc           40005.32        NA
#> INMB_undisc           23621.07        NA
#> cost_adj              49209.28 147995.37
#> dcost_adj             98786.09      0.00
#> cost_adj_undisc       49689.80 149463.40
#> dcost_adj_undisc      99773.60      0.00
#> cost_advanced         25127.67  19493.34
#> dcost_advanced        -5634.32      0.00
#> cost_advanced_undisc  26576.00  20736.00
#> dcost_advanced_undisc -5840.00      0.00
#> cost_monitor           2247.43   2797.34
#> dcost_monitor           549.91      0.00
#> cost_monitor_undisc    2442.80   3056.40
#> dcost_monitor_undisc    613.60      0.00
#> q_total                   6.53      8.43
#> dq_total                  1.90      0.00
#> q_total_undisc            7.71     10.07
#> dq_total_undisc           2.36      0.00

psa_ipd <- bind_rows(map(results[[1]], "merged_df")) 

psa_ipd[1:10,] |>
  kable() |>
  kable_styling(bootstrap_options = c("striped", "hover", "condensed", "responsive"))
```

| pat_id | arm | total_lys | total_qalys | total_costs | total_lys_undisc | total_qalys_undisc | total_costs_undisc | cost_adj | cost_monitor | cost_advanced | q_total | cost_adj_undisc | cost_monitor_undisc | cost_advanced_undisc | nexttime | number_events | simulation | sensitivity |
|---:|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | one | 4.717 | 3.699 | 59980 | 4.890 | 3.837 | 61000 | 55454 | 4526 | 0 | 3.699 | 56000 | 5000 | 0 | 25.26 | 16 | 1 | 1 |
| 2 | one | 1.002 | 0.645 | 92622 | 1.009 | 0.650 | 94000 | 53485 | 0 | 39137 | 0.645 | 54000 | 0 | 40000 | 5.17 | 12 | 1 | 1 |
| 3 | one | 30.124 | 24.024 | 59994 | 39.971 | 31.902 | 61000 | 55467 | 4526 | 0 | 24.024 | 56000 | 5000 | 0 | 95.42 | 16 | 1 | 1 |
| 4 | one | 3.809 | 2.919 | 91869 | 3.922 | 3.005 | 98000 | 53454 | 3691 | 34724 | 2.919 | 54000 | 4000 | 40000 | 22.35 | 16 | 1 | 1 |
| 5 | one | 4.611 | 2.955 | 92458 | 4.777 | 3.057 | 95000 | 53468 | 978 | 38012 | 2.955 | 54000 | 1000 | 40000 | 14.03 | 13 | 1 | 1 |
| 6 | one | 29.411 | 23.460 | 57954 | 38.691 | 30.884 | 59000 | 53427 | 4526 | 0 | 23.460 | 54000 | 5000 | 0 | 92.86 | 16 | 1 | 1 |
| 7 | one | 6.285 | 4.588 | 88620 | 6.599 | 4.807 | 96000 | 51472 | 3691 | 33457 | 4.588 | 52000 | 4000 | 40000 | 28.66 | 16 | 1 | 1 |
| 8 | one | 0.979 | 0.628 | 94516 | 0.986 | 0.632 | 96000 | 55396 | 0 | 39120 | 0.628 | 56000 | 0 | 40000 | 5.13 | 12 | 1 | 1 |
| 9 | one | 17.855 | 14.210 | 59976 | 20.756 | 16.530 | 61000 | 55450 | 4526 | 0 | 14.210 | 56000 | 5000 | 0 | 56.99 | 16 | 1 | 1 |
| 10 | one | 2.098 | 1.348 | 95135 | 2.132 | 1.369 | 97000 | 55432 | 978 | 38726 | 1.348 | 56000 | 1000 | 40000 | 8.26 | 13 | 1 | 1 |

## Rethinking the Approach

We can rethink a bit the general approach. Thanks to WARDEN per cycle
discounting, the treatment cycles and the monitoring events could be
replaced for a simpler approach but with similar outcomes. This is a
suggested approach already mentioned in the original paper.

To do so, we just declare in the inputs the characteristics of the
cycles (i.e., the cycle length and maximum amount of cycles), and we
keep the events as needed (we just need the start event and the
monitoring starting event, no need to keep the cycles). For the
toxicities, we just calculate how many toxicities a patient would have,
and we use the proportion to calculate the average cost that would apply
through each of the cycles.

This simplifies the modelling, the number of events, and increases
running speed (roughly twice as fast) while providing the same model
structure.

``` r

unique_pt_inputs2 <- add_item(input = {
    n_tox <- 0
    q_total <- u_adjuvant
    p_toxicity <- if(arm == "one") {p_tox_1} else {p_tox_2}
    #this is for the rethinking approach
    cost_tox <- 0
    cost_monitor <- 0
    cost_adj <- 0
    
    cost_tox_cycle_l <- t_adjuvant_cycle
    cost_tox_cycle_starttime <- 0
    cost_tox_max_cycles <- n_max_adjuvant_cycles
    
    cost_adj_cycle_l <- t_adjuvant_cycle
    cost_adj_cycle_starttime <- 0
    cost_adj_max_cycles <- n_max_adjuvant_cycles
    
    cost_monitor_cycle_l <- t_monitor_cycle
    cost_monitor_cycle_starttime <- t_monitor_cycle
    cost_monitor_max_cycles <- n_max_monitor_cycles
    
    c_adjuvant_cycle <- if(arm == "one") {c_adjuvant_cycle_1} else {c_adjuvant_cycle_2}

})


init_event_list <- 
  add_tte(arm=c("one","two"), evts = c("start","monitoring","advanced","death") ,input={
    start <- 0
    
  # Sampling BS
  death <- rgompertz(n = 1, shape = d_BS_shape, rate = d_BS_rate)
  
  # Sampling TTR conditional on arm and HighRisk
  if(arm == "one" & HighRisk == 0) {
    advanced <- qllogiscure(q1 = random_cure1,
                            q2 = random_cure2,
                            cure   = d_TTR_cure_1_low, 
                            shape  = d_TTR_shape_1_low, 
                            scale  = d_TTR_scale_1_low)
  } else if(arm == "one" & HighRisk == 1) {
    advanced <- qllogiscure(q1 = random_cure1,
                            q2 = random_cure2,
                            cure   = d_TTR_cure_1_high, 
                            shape  = d_TTR_shape_1_high, 
                            scale  = d_TTR_scale_1_high)
  } else if(arm == "two" & HighRisk == 0) {
    advanced <- qllogiscure(q1 = random_cure1,
                            q2 = random_cure2,
                            cure   = d_TTR_cure_2_low, 
                            shape  = d_TTR_shape_2_low, 
                            scale  = d_TTR_scale_2_low)
  } else if(arm == "two" & HighRisk == 1) {
    advanced <- qllogiscure(q1 = random_cure1,
                            q2 = random_cure2,
                            cure   = d_TTR_cure_2_high, 
                            shape  = d_TTR_shape_2_high, 
                            scale  = d_TTR_scale_2_high)
  } else { 
    stop("This should not happen in selecting the TTR distribution!")
  }
  
  #we can already tell if monitoring event will occur or not
  monitoring <- if(t_adjuvant_cycle*(n_max_adjuvant_cycles + 1) > min(death,advanced)){Inf}else{t_adjuvant_cycle*(n_max_adjuvant_cycles + 1)}
  })



evt_react_list <-
  add_reactevt(name_evt = "start",
               input = {
                  #how many toxic events will we have?
                   n_cycles_tobedone <- min(10,next_event()$event_time %/% t_adjuvant_cycle)
                   n_tox <- ifelse(n_cycles_tobedone ==0, 0,sum(random_tox[1:n_cycles_tobedone] < p_toxicity))
                   #calculate the proportion out of maximum possible
                   prop_tox <- n_tox/(n_cycles_tobedone)
                   prop_tox <- if(is.na(prop_tox)){0}else{prop_tox}
                   
                   cost_tox <- prop_tox*c_tox
                   cost_adj <- c_adjuvant_cycle 
                   q_total <- u_adjuvant - prop_tox*u_dis_tox
  
                   
               }) |>
  add_reactevt(name_evt = "monitoring",
               input = {
                 cost_adj <- 0
                 cost_tox <- 0

                 cost_monitor <- c_monitor
                 cost_monitor_cycle_starttime <- curtime

                 q_total <- u_diseasefree
                 
               }) |>
  add_reactevt(name_evt = "advanced",
               input = {
                 
                 cost_adj <- 0
                 cost_tox <- 0
                 cost_monitor <- 0

                 # Sample TTD based on arm
                if(arm == "one") {
                  TTD <- flexsurv::qllogis(random_adv,
                                 shape = d_TTD_shape_1,
                                 scale = d_TTD_scale_1)
                } else if(arm == "two") {
                  TTD <- flexsurv::qllogis(random_adv,
                                 shape = d_TTD_shape_2,
                                 scale = d_TTD_scale_2)
                } else { 
                  stop("This should not happen in selecting the TTD distribution!")
                }
                final_TTD <- TTD+curtime
                # Check whether TTD is lower than BS, if not correct to BS.
                 if(get_event("death") > final_TTD){
                   modify_event(c(death = final_TTD)) 
                 }
                 
                 cost_advanced <- c_advanced
                 q_total <- u_advanced
               })|>
  add_reactevt(name_evt = "death",
               input = {
                 curtime <- Inf #exits simulation, no need to remove other evts
               }) 

util_ongoing <- "q_total"

cost_instant <- c("cost_advanced")

cost_cycle <- c("cost_tox","cost_adj","cost_monitor")

results2 <- run_sim(  
  npats=5000,                               # number of patients to be simulated
  n_sim=1,                                  # number of simulations to run
  psa_bool = FALSE,                         # use PSA or not. If n_sim > 1 and psa_bool = FALSE, then difference in outcomes is due to sampling (number of pats simulated)  
  arm_list = c("one", "two"),             # intervention list
  common_all_inputs = common_all_inputs,    # inputs common that do not change within a simulation
  common_pt_inputs = common_pt_inputs,      # inputs that change within a simulation but are not affected by the intervention
  unique_pt_inputs = unique_pt_inputs2,
  init_event_list = init_event_list,        # initial event list
  evt_react_list = evt_react_list,          # reaction of events
  util_ongoing_list = util_ongoing,
  cost_instant_list = cost_instant,
  cost_cycle_list = cost_cycle,
  ipd = 2,
  input_out = c("n_tox")
)
#> Analysis number: 1
#> Simulation number: 1
#> Patient-arm data aggregated across events by selecting the last value for input_out items.
#> Time to run simulation 1: 4.68s
#> Time to run analysis 1: 4.68s
#> Total time to run: 4.69s
#> Simulation finalized;
```

### Summary of Results

We can check speed of convergence. Note that making sure the random
numbers are “cloned” per patient across arms means that convergence
occurs faster than in the original paper, which can save computation
time, and ensures more stability of all the outcomes.

We have plotted the observations through the simulation run for simmer
with 3 different seeds (to display Monte Carlo error) and WARDEN
(original, reworked and reworked with two different seeds). It’s very
noticeable that stability of the ICER is achieved faster with WARDEN,
this is due to the use of cloning of the random numbers, which means
that ~30,000 simulations would suffice to achieve stability. While the
differences between simulations seem relatively large, in reality with
the cloning random numbers approach it can be seen that the ICER remains
within 2% of the final value already after 10,000 simulations.

The running times with the original WARDEN approach are comparable to
those of simmer shown by the paper, even if simmer uses a complex C++
implementation in the back-end. By using the reworked approach, WARDEN
is able to cut running time by half. In my computer simmer took between
220 and 300 seconds to run 100,000 simulations. With WARDEN, the “one to
one” approach took around 200 seconds. The reworked approach took 100
seconds.

    #>                                    one       two
    #> costs                         76542.56 170255.31
    #> dcosts                        93712.76      0.00
    #> lys                               8.55     10.83
    #> dlys                              2.28      0.00
    #> qalys                             6.53      8.42
    #> dqalys                            1.89      0.00
    #> ICER                          41096.36        NA
    #> ICUR                          49466.76        NA
    #> INMB                           1010.20        NA
    #> costs_undisc                  78669.92 173229.80
    #> dcosts_undisc                 94559.88      0.00
    #> lys_undisc                       10.05     12.91
    #> dlys_undisc                       2.86      0.00
    #> qalys_undisc                      7.70     10.07
    #> dqalys_undisc                     2.36      0.00
    #> ICER_undisc                   33105.34        NA
    #> ICUR_undisc                   40036.11        NA
    #> INMB_undisc                   23533.35        NA
    #> cost_adj                      45518.62 140485.58
    #> dcost_adj                     94966.96      0.00
    #> cost_adj_cycle_l                  0.20      0.19
    #> dcost_adj_cycle_l                 0.00      0.00
    #> cost_adj_cycle_starttime          0.00      0.00
    #> dcost_adj_cycle_starttime         0.00      0.00
    #> cost_adj_max_cycles              34.24     33.55
    #> dcost_adj_max_cycles             -0.69      0.00
    #> cost_adj_undisc               45963.00 141879.00
    #> dcost_adj_undisc              95916.00      0.00
    #> cost_advanced                 25127.67  19493.34
    #> dcost_advanced                -5634.32      0.00
    #> cost_advanced_undisc          26576.00  20736.00
    #> dcost_advanced_undisc         -5840.00      0.00
    #> cost_monitor                   2203.40   2761.35
    #> dcost_monitor                   557.95      0.00
    #> cost_monitor_cycle_l              3.42      3.36
    #> dcost_monitor_cycle_l            -0.07      0.00
    #> cost_monitor_cycle_starttime      2.71      2.61
    #> dcost_monitor_cycle_starttime    -0.10      0.00
    #> cost_monitor_max_cycles          17.12     16.78
    #> dcost_monitor_max_cycles         -0.34      0.00
    #> cost_monitor_undisc            2402.00   3025.20
    #> dcost_monitor_undisc            623.20      0.00
    #> cost_tox                       3692.87   7515.04
    #> dcost_tox                      3822.17      0.00
    #> cost_tox_cycle_l                  0.20      0.19
    #> dcost_tox_cycle_l                 0.00      0.00
    #> cost_tox_cycle_starttime          0.00      0.00
    #> dcost_tox_cycle_starttime         0.00      0.00
    #> cost_tox_max_cycles              34.24     33.55
    #> dcost_tox_max_cycles             -0.69      0.00
    #> cost_tox_undisc                3728.92   7589.60
    #> dcost_tox_undisc               3860.68      0.00
    #> n_tox                             2.03      4.01
    #> dn_tox                            1.98      0.00
    #> q_total                           6.53      8.42
    #> dq_total                          1.89      0.00
    #> q_total_undisc                    7.70     10.07
    #> dq_total_undisc                   2.36      0.00

| pat_id | arm | total_lys | total_qalys | total_costs | total_lys_undisc | total_qalys_undisc | total_costs_undisc | cost_advanced | cost_tox | cost_adj | cost_monitor | cost_tox_cycle_l | cost_adj_cycle_l | cost_monitor_cycle_l | cost_tox_cycle_starttime | cost_adj_cycle_starttime | cost_monitor_cycle_starttime | cost_tox_max_cycles | cost_adj_max_cycles | cost_monitor_max_cycles | q_total | cost_advanced_undisc | cost_tox_undisc | cost_adj_undisc | cost_monitor_undisc | nexttime | number_events | n_tox | simulation | sensitivity |
|---:|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | one | 4.717 | 3.691 | 59950 | 4.890 | 3.830 | 61000 | 0 | 5939 | 49495 | 4516 | 0.173 | 0.173 | 3 | 0 | 0 | 2.27 | 30 | 30 | 15 | 3.691 | 0 | 6000 | 50000 | 5000 | 10.41 | 3 | 3 | 1 | 1 |
| 1 | two | 4.717 | 3.679 | 162899 | 4.890 | 3.817 | 165000 | 0 | 9899 | 148484 | 4516 | 0.173 | 0.173 | 3 | 0 | 0 | 2.27 | 30 | 30 | 15 | 3.679 | 0 | 10000 | 150000 | 5000 | 10.41 | 3 | 5 | 1 | 1 |
| 2 | one | 1.002 | 0.645 | 92591 | 1.009 | 0.650 | 94000 | 39137 | 3960 | 49495 | 0 | 0.173 | 0.173 | 3 | 0 | 0 | 3.00 | 30 | 30 | 15 | 0.645 | 40000 | 4000 | 50000 | 0 | 2.57 | 3 | 2 | 1 | 1 |
| 2 | two | 0.987 | 0.618 | 200350 | 0.994 | 0.622 | 203000 | 39012 | 11879 | 148484 | 975 | 0.231 | 0.231 | 4 | 0 | 0 | 2.90 | 40 | 40 | 20 | 0.618 | 40000 | 12000 | 150000 | 1000 | 3.26 | 4 | 6 | 1 | 1 |
| 3 | one | 30.124 | 24.017 | 59950 | 39.971 | 31.895 | 61000 | 0 | 5939 | 49495 | 4516 | 0.173 | 0.173 | 3 | 0 | 0 | 2.27 | 30 | 30 | 15 | 24.017 | 0 | 6000 | 50000 | 5000 | 80.58 | 3 | 3 | 1 | 1 |
| 3 | two | 30.124 | 23.992 | 166858 | 39.971 | 31.869 | 169000 | 0 | 13858 | 148484 | 4516 | 0.173 | 0.173 | 3 | 0 | 0 | 2.27 | 30 | 30 | 15 | 23.992 | 0 | 14000 | 150000 | 5000 | 80.58 | 3 | 7 | 1 | 1 |
| 4 | one | 3.809 | 2.912 | 90993 | 3.922 | 2.998 | 97000 | 34724 | 3960 | 49495 | 2815 | 0.231 | 0.231 | 4 | 0 | 0 | 2.90 | 40 | 40 | 20 | 2.912 | 40000 | 4000 | 50000 | 3000 | 12.08 | 4 | 2 | 1 | 1 |
| 4 | two | 4.240 | 3.258 | 194097 | 4.380 | 3.366 | 202000 | 34012 | 7919 | 148484 | 3682 | 0.231 | 0.231 | 4 | 0 | 0 | 2.90 | 40 | 40 | 20 | 3.258 | 40000 | 8000 | 150000 | 4000 | 13.53 | 4 | 4 | 1 | 1 |
| 5 | one | 4.611 | 2.948 | 92442 | 4.777 | 3.050 | 95000 | 38012 | 3960 | 49495 | 975 | 0.231 | 0.231 | 4 | 0 | 0 | 2.90 | 40 | 40 | 20 | 2.948 | 40000 | 4000 | 50000 | 1000 | 11.49 | 4 | 2 | 1 | 1 |
| 5 | two | 4.234 | 2.746 | 195108 | 4.373 | 2.833 | 199000 | 37730 | 7919 | 148484 | 975 | 0.231 | 0.231 | 4 | 0 | 0 | 2.90 | 40 | 40 | 20 | 2.746 | 40000 | 8000 | 150000 | 1000 | 10.87 | 4 | 4 | 1 | 1 |

![](example_colon_degeling_files/figure-html/unnamed-chunk-2-1.png)![](example_colon_degeling_files/figure-html/unnamed-chunk-2-2.png)![](example_colon_degeling_files/figure-html/unnamed-chunk-2-3.png)

## Probabilistic Case

We will now use
the[`input_block()`](https://pexeasy.ipen.page/reference/input_block.md)
function. We just showcase this, and will not run it for the sake of
saving computation time.

``` r


thetaToProb <- function(x) unname(exp(x) / (1 + exp(x)))

#Uncertainty is only assumed on TTR, utility, toxicities, TTD and certain costs

l_inputs<- list(parameter_name = list("m_TTR",
                                      "u_adjuvant",
                                      "p_tox_1", 
                                      "p_tox_2",
                                      "c_tox",
                                      "u_dis_tox",
                                      "u_diseasefree",
                                      "m_TTD",
                                      "c_advanced",
                                      "u_advanced"),
                 base_value = list(
                   c(df_survival_models$d_RF_R_1_low_cure,
                    df_survival_models$d_RF_R_1_high_cure,
                    df_survival_models$d_RF_R_2_low_cure,
                    df_survival_models$d_RF_R_2_high_cure,
                    df_survival_models$d_RF_R_1_low_shape,
                    df_survival_models$d_RF_R_1_high_shape,
                    df_survival_models$d_RF_R_2_low_shape,
                    df_survival_models$d_RF_R_2_high_shape,
                    df_survival_models$d_RF_R_1_low_scale,
                    df_survival_models$d_RF_R_1_high_scale,
                    df_survival_models$d_RF_R_2_low_scale,
                    df_survival_models$d_RF_R_2_high_scale),
                    0.7,
                    0.2,
                    0.4,
                    2000,
                    0.1,
                    0.8,
                    c(df_survival_models$d_R_D_1_shape,
                    df_survival_models$d_R_D_2_shape,
                    df_survival_models$d_R_D_1_scale,
                    df_survival_models$d_R_D_2_scale),
                    40000,
                    0.6),
                 PSA_dist = list("mvrnorm",
                                 "rlnorm",
                                 "rbeta",
                                 "rbeta",
                                 "rgamma",
                                 "rlnorm",
                                 "rlnorm",
                                 "mvrnorm",
                                 "rgamma",
                                 "rlnorm"),
                 a=list(fit_RF_R$coefficients,
                        -0.35738872,
                        0.1*500,
                        0.2*500,10000,
                        -2.30756026,
                        -0.2237682,
                        fit_R_D$coefficients,
                        200000,
                        -0.51165826),
                 b=list(fit_RF_R$cov,
                        0.03778296,
                        (1-0.1)*500,
                        (1-0.2)*500,
                        5,
                        0.09975135,
                        0.0353443,
                        fit_R_D$cov,
                        5,0.04080783),
                 n=list(1,1,1,1,1,1,1,1,1,1),
                 psa_indicators = list(1,1,1,1,1,1,1,1,1,1)
                 )

common_all_inputs2 <-add_item(input = {
 
                      drc         <- 0.04 
                      drq         <- 0.015
                      p_highrisk  <- 0.6 }) |>
                     input_block(
                        base= l_inputs[["base_value"]],
                        psa = pick_psa(
                            l_inputs[["PSA_dist"]],
                            l_inputs[["n"]],
                            l_inputs[["a"]],
                            l_inputs[["b"]]),
                        sens = NULL,
                        names_out   = l_inputs[["parameter_name"]],
                        sens_indicators = rep(1,10), 
                        psa_indicators  = l_inputs[["psa_indicators"]],
                        indicator_sens_binary = TRUE
                      ) |>
                     add_item(input = {
                      d_BS_shape <- df_survival_models$d_RF_D_shape
                      d_BS_rate  <- df_survival_models$d_RF_D_rate
                      d_TTR_cure_1_low  <- thetaToProb(m_TTR["theta"])
                      d_TTR_cure_1_high <- thetaToProb(m_TTR["theta"]+ m_TTR["node4"])
                      d_TTR_cure_2_low  <- thetaToProb(m_TTR["theta"]+ m_TTR["rxLev+5FU"])
                      d_TTR_cure_2_high <- thetaToProb(m_TTR["theta"]+ m_TTR["rxLev+5FU"] + m_TTR["node4"])
                      d_TTR_shape_1_low  <- exp(m_TTR["shape"])
                      d_TTR_shape_1_high <- exp(m_TTR["shape"])
                      d_TTR_shape_2_low  <- exp(m_TTR["shape"])
                      d_TTR_shape_2_high <- exp(m_TTR["shape"])
                      d_TTR_scale_1_low  <- exp(m_TTR["scale"])
                      d_TTR_scale_1_high <- exp(m_TTR["scale"]+ m_TTR["scale(node4)"])
                      d_TTR_scale_2_low  <- exp(m_TTR["scale"]+ m_TTR["scale(rxLev+5FU)"])
                      d_TTR_scale_2_high <- exp(m_TTR["scale"]+ m_TTR["scale(rxLev+5FU)"] + m_TTR["scale(node4)"])

                      # Adjuvant treatment costs
                      c_adjuvant_cycle_1 <- 5000
                      c_adjuvant_cycle_2 <- 15000
                      
                      # Other adjuvant treatment parameters
                      t_adjuvant_cycle      <- 3/52 # in years
                      n_max_adjuvant_cycles <- 10
                      
                     
                      ## DISEASE MONITORING
                      
                      # Cost of a monitoring cycle
                      c_monitor <- 1000
                      
                      # Other disease monitoring parameters
                      t_monitor_cycle      <- 1 # in years
                      n_max_monitor_cycles <- 5
                      
                      
                      ## RECURRENCE OF DISEASE
                      
                      # Log-logistic distribution for the time-to-death due to cancer after recurrence                    (TTD)
                      # - conditional on treatment arm
                      d_TTD_shape_1 <- exp(m_TTD["shape"])
                      d_TTD_shape_2 <- exp(m_TTD["shape"] + m_TTD["shape(rxLev+5FU)"])
                      
                      d_TTD_scale_1 <- exp(m_TTD["scale"])
                      d_TTD_scale_2 <- exp(m_TTD["scale"] + m_TTD["rxLev+5FU"])
                     

})  

results_psa <- run_sim_parallel(  
  npats=1000,                               # number of patients to be simulated
  n_sim=5,                                  # number of simulations to run
  psa_bool = TRUE,                         # use PSA or not. If n_sim > 1 and psa_bool = FALSE, then difference in outcomes is due to sampling (number of pats simulated)  
  arm_list = c("one", "two"),             # intervention list
  common_all_inputs = common_all_inputs2,    # inputs common that do not change within a simulation
  common_pt_inputs = common_pt_inputs,      # inputs that change within a simulation but are not affected by the intervention
  unique_pt_inputs = unique_pt_inputs2,
  init_event_list = init_event_list,        # initial event list
  evt_react_list = evt_react_list,          # reaction of events
  util_ongoing_list = util_ongoing,
  cost_instant_list = cost_instant,
  cost_cycle_list = cost_cycle,
  ipd = 3,
  ncores = 1 #for github pages to work, could be set to min(future::availableCores(omit=1),4)
)
#> Analysis number: 1
#> Simulation number: 1
#> Data aggregated across events and patients by selecting the last value for input_out numeric items and then averaging across patients. Only last value of non-numeric and length > 1 items in simulation is displayed.
#> Time to run simulation 1: 1.28s
#> Simulation number: 2
#> Time to run simulation 2: 0.9s
#> Simulation number: 3
#> Time to run simulation 3: 0.9s
#> Simulation number: 4
#> Time to run simulation 4: 0.89s
#> Simulation number: 5
#> Time to run simulation 5: 0.88s
#> Time to run analysis 1: 5.92s
#> Total time to run: 5.92s
#> Simulation finalized;
  
summary_results_sim(results_psa[[1]], arm ="two") 
#>                                                     one
#> costs                           75,215 (73,121; 76,878)
#> dcosts                          90,665 (89,261; 91,749)
#> lys                                   8.12 (7.44; 8.87)
#> dlys                                   2.8 (1.23; 4.55)
#> qalys                                    6.25 (5.68; 7)
#> dqalys                               2.39 (0.966; 4.05)
#> ICER                            39,821 (19,625; 74,353)
#> ICUR                            47,881 (22,055; 94,231)
#> INMB                          28,620 (-42,741; 113,094)
#> costs_undisc                    77,427 (75,125; 79,128)
#> dcosts_undisc                   91,394 (89,921; 92,671)
#> lys_undisc                            9.51 (8.67; 10.5)
#> dlys_undisc                            3.5 (1.54; 5.68)
#> qalys_undisc                           7.36 (6.65; 8.3)
#> dqalys_undisc                         2.97 (1.21; 5.04)
#> ICER_undisc                     31,928 (15,826; 59,377)
#> ICUR_undisc                     38,602 (17,861; 75,496)
#> INMB_undisc                   57,106 (-30,953; 161,810)
#> cost_adj                        45,258 (44,781; 45,989)
#> dcost_adj                       94,733 (91,756; 96,468)
#> cost_adj_cycle_l                         0.2 (0.2; 0.2)
#> dcost_adj_cycle_l               -0.006 (-0.009; -0.003)
#> cost_adj_cycle_starttime                       0 (0; 0)
#> dcost_adj_cycle_starttime                      0 (0; 0)
#> cost_adj_max_cycles                   34.5 (33.9; 34.9)
#> dcost_adj_max_cycles              -0.978 (-1.56; -0.53)
#> cost_adj_undisc                 45,699 (45,215; 46,440)
#> dcost_adj_undisc                95,679 (92,655; 97,440)
#> cost_advanced                   26,108 (24,368; 27,698)
#> dcost_advanced                 -6,743 (-10,297; -3,081)
#> cost_advanced_undisc            27,673 (25,718; 29,314)
#> dcost_advanced_undisc          -7,055 (-10,747; -3,430)
#> cost_monitor                       2,138 (2,010; 2,208)
#> dcost_monitor                            632 (185; 971)
#> cost_monitor_cycle_l                  3.44 (3.39; 3.49)
#> dcost_monitor_cycle_l           -0.098 (-0.156; -0.053)
#> cost_monitor_cycle_starttime           2.73 (2.7; 2.76)
#> dcost_monitor_cycle_starttime   -0.119 (-0.181; -0.055)
#> cost_monitor_max_cycles               17.2 (16.9; 17.5)
#> dcost_monitor_max_cycles         -0.489 (-0.78; -0.265)
#> cost_monitor_undisc                2,328 (2,184; 2,410)
#> dcost_monitor_undisc                   708 (211; 1,088)
#> cost_tox                           1,711 (1,642; 1,772)
#> dcost_tox                          2,042 (1,403; 2,367)
#> cost_tox_cycle_l                         0.2 (0.2; 0.2)
#> dcost_tox_cycle_l               -0.006 (-0.009; -0.003)
#> cost_tox_cycle_starttime                       0 (0; 0)
#> dcost_tox_cycle_starttime                      0 (0; 0)
#> cost_tox_max_cycles                   34.5 (33.9; 34.9)
#> dcost_tox_max_cycles              -0.978 (-1.56; -0.53)
#> cost_tox_undisc                    1,727 (1,658; 1,789)
#> dcost_tox_undisc                   2,062 (1,418; 2,391)
#> q_total                                  6.25 (5.68; 7)
#> dq_total                             2.39 (0.966; 4.05)
#> q_total_undisc                         7.36 (6.65; 8.3)
#> dq_total_undisc                       2.97 (1.21; 5.04)
#>                                                      two
#> costs                         165,880 (164,824; 167,281)
#> dcosts                                          0 (0; 0)
#> lys                                      10.9 (9.29; 12)
#> dlys                                            0 (0; 0)
#> qalys                                    8.63 (6.94; 10)
#> dqalys                                          0 (0; 0)
#> ICER                                        NaN (NA; NA)
#> ICUR                                        NaN (NA; NA)
#> INMB                                        NaN (NA; NA)
#> costs_undisc                  168,821 (167,796; 170,282)
#> dcosts_undisc                                   0 (0; 0)
#> lys_undisc                                 13 (11; 14.3)
#> dlys_undisc                                     0 (0; 0)
#> qalys_undisc                           10.3 (8.21; 12.1)
#> dqalys_undisc                                   0 (0; 0)
#> ICER_undisc                                 NaN (NA; NA)
#> ICUR_undisc                                 NaN (NA; NA)
#> INMB_undisc                                 NaN (NA; NA)
#> cost_adj                      139,992 (137,745; 141,865)
#> dcost_adj                                       0 (0; 0)
#> cost_adj_cycle_l                        0.19 (0.19; 0.2)
#> dcost_adj_cycle_l                               0 (0; 0)
#> cost_adj_cycle_starttime                        0 (0; 0)
#> dcost_adj_cycle_starttime                       0 (0; 0)
#> cost_adj_max_cycles                    33.5 (33.2; 34.1)
#> dcost_adj_max_cycles                            0 (0; 0)
#> cost_adj_undisc               141,378 (139,095; 143,280)
#> dcost_adj_undisc                                0 (0; 0)
#> cost_advanced                    19,365 (17,401; 23,329)
#> dcost_advanced                                  0 (0; 0)
#> cost_advanced_undisc             20,618 (18,567; 24,726)
#> dcost_advanced_undisc                           0 (0; 0)
#> cost_monitor                        2,770 (2,368; 2,981)
#> dcost_monitor                                   0 (0; 0)
#> cost_monitor_cycle_l                   3.35 (3.32; 3.41)
#> dcost_monitor_cycle_l                           0 (0; 0)
#> cost_monitor_cycle_starttime           2.61 (2.58; 2.68)
#> dcost_monitor_cycle_starttime                   0 (0; 0)
#> cost_monitor_max_cycles                  16.7 (16.6; 17)
#> dcost_monitor_max_cycles                        0 (0; 0)
#> cost_monitor_undisc                 3,036 (2,585; 3,272)
#> dcost_monitor_undisc                            0 (0; 0)
#> cost_tox                            3,752 (3,167; 4,022)
#> dcost_tox                                       0 (0; 0)
#> cost_tox_cycle_l                        0.19 (0.19; 0.2)
#> dcost_tox_cycle_l                               0 (0; 0)
#> cost_tox_cycle_starttime                        0 (0; 0)
#> dcost_tox_cycle_starttime                       0 (0; 0)
#> cost_tox_max_cycles                    33.5 (33.2; 34.1)
#> dcost_tox_max_cycles                            0 (0; 0)
#> cost_tox_undisc                     3,790 (3,199; 4,062)
#> dcost_tox_undisc                                0 (0; 0)
#> q_total                                  8.63 (6.94; 10)
#> dq_total                                        0 (0; 0)
#> q_total_undisc                         10.3 (8.21; 12.1)
#> dq_total_undisc                                 0 (0; 0)
```
