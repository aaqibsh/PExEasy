# Example for a Sick-Sicker-Dead model, Quasi-Random Sobol Sequence vs. Purely Random

> This article comes from the
> [WARDEN](https://CRAN.R-project.org/package=WARDEN) package, whose
> code PExEasy includes (see
> [`?PExEasy`](https://pexeasy.ipen.page/reference/PExEasy-package.md)).
> Its functions work as in WARDEN, loaded with
> [`library(PExEasy)`](https://github.com/aaqibsh/PExEasy), except that
> each simulated patient draws random numbers of its own (see
> [`?run_sim`](https://pexeasy.ipen.page/reference/run_sim.md)), so the
> simulations’ results differ from those of WARDEN’s article.

## Main options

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
if(!require(randtoolbox)){
    install.packages("randtoolbox")
    library(randtoolbox)
}
#> Loading required package: randtoolbox
#> Warning in library(package, lib.loc = lib.loc, character.only = TRUE,
#> logical.return = TRUE, : there is no package called 'randtoolbox'
#> Installing package into '/home/runner/work/_temp/Library'
#> (as 'lib' is unspecified)
#> also installing the dependency 'rngWELL'
#> Loading required package: rngWELL
#> This is randtoolbox. For an overview, type 'help("randtoolbox")'.
```

``` r

options(scipen = 999)
options(digits=3)
options(tibble.print_max = 50)
```

## Introduction

This document runs a discrete event simulation model in the context of a
late oncology model to show how using quasi-random numbers can radically
change convergence speed by using quasi-random sobol sequences instead
of purely random numbers.

Sobol sequences are a deterministic way of generating numbers (between 0
and 1) in a way that fills the space very evenly. Several methods can be
used to randomize the generation of these sequences, and to create
multiple dimensions when we want to have multiple variables using these
sequences. Sobol sequences can fill out the space more evenly than a
random uniform distribution, so they can make a model converge faster.
There are some references that mention that as the number of random
number streams increases, the sobol sequences may lose their advantage
to drawing from standard random uniform distributions. However, this
vignette showcases how for models which do not have a lot of random
variables it can still converge much faster.

This vignette explores how one can use sobol sequences to accelerate
convergence and reduce the number of profiles needed.

``` r


n_points <- 500

sobol_seq <- randtoolbox::sobol(n = n_points, dim = 2)
random_points <- matrix(runif(n_points * 2), ncol = 2)

sobol_df <- data.frame(x = sobol_seq[, 1], y = sobol_seq[, 2], Type = "Sobol")
random_df <- data.frame(x = random_points[, 1], y = random_points[, 2], Type = "Random Uniform")

combined_df <- rbind(sobol_df, random_df)

ggplot(combined_df, aes(x = x, y = y, color = Type)) +
  geom_point(alpha = 0.7, size = 1) +
  facet_wrap(~Type) +
  theme_bw() + 
  labs(
    title = "Comparison of Sobol Sequence vs Random Uniform Sampling"
  ) +
  theme(legend.position = "none")
```

![](example_ssd_sobol_files/figure-html/sobol_vs_random-1.png)

When running a DES, it’s important to consider speed. Simulation based
models can be computationally expensive, which means that using
efficient coding can have a substantial impact on performance.

## General inputs with delayed execution

When we generate inputs, we create two versions, one with random numbers
generated from a uniform variable, and another generated from a sobol
sequence.

``` r

randtoolbox::sobol(1,2, init = TRUE) #initialize
#>      [,1] [,2]
#> [1,]  0.5  0.5
N <- 500
sims <- 5
common_all_inputs <-add_item(
                      util.sick = 0.8,
                      util.sicker = 0.5,
                      cost.sick = 3000,
                      cost.sicker = 7000,
                      cost.int = 1000,
                      coef_noint = log(0.2),
                      HR_int = 0.8,
                      drc = 0.035, 
                      drq = 0.035
                      )

common_all_inputs_unif <- common_all_inputs |>
  add_item(random_n = runif(N),
           random_n_death = runif(N)) #we draw N random uniform samples

common_all_inputs_sobol <- common_all_inputs |>
  add_item(random_sobol = (randtoolbox::sobol(N,2, init = TRUE) + matrix(rep(runif(2), each = N), nrow = N, byrow = TRUE)) %% 1,
           random_n = random_sobol[,1],
           random_n_death = random_sobol[,2])  #we draw n sobol sequences, we need to do a small trick as scrambling and seeds are temporarely deactivated within the randtoolbox package

common_pt_inputs <- add_item(death= max(0.0000001,qnorm(random_n_death[i], mean=12, sd=3)))  #use random number for death to draw from a normal distribution

unique_pt_inputs <- add_item(fl.sick = 1,
                             q_default = util.sick,
                             c_default = cost.sick + if(arm=="int"){cost.int}else{0}) 
```

## Events

### Add Initial Events

Time to event for the exponential is drawn using the random number

``` r

init_event_list <- 
  add_tte(arm=c("noint","int"), evts = c("sick","sicker","death") ,input={
    sick <- 0
    sicker <- qexp(random_n[i], rate = exp(coef_noint + log(ifelse(arm=="int",HR_int,1)))) #draw the TTE using the random number we created
    
  })
```

### Add Reaction to Those Events

``` r

evt_react_list <-
  add_reactevt(name_evt = "sick",
               input = {}) |>
  add_reactevt(name_evt = "sicker",
               input = {
                 q_default <- util.sicker
                 c_default <- cost.sicker + if(arm=="int"){cost.int}else{0}
                 fl.sick <- 0
               }) |>
  add_reactevt(name_evt = "death",
               input = {
                 q_default <- 0
                 c_default <- 0 
                 curtime <- Inf 
               }) 
```

## Costs and Utilities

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

We run both versions of the model for a few simulations to showcase the
different speed of convergence.

``` r

results_unif <- run_sim(  
  npats=N,                               
  n_sim=sims,                                  
  psa_bool = FALSE,                         
  arm_list = c("int", "noint"),             
  common_all_inputs = common_all_inputs_unif,    
  common_pt_inputs = common_pt_inputs,       
  unique_pt_inputs = unique_pt_inputs,       
  init_event_list = init_event_list,        
  evt_react_list = evt_react_list,          
  util_ongoing_list = util_ongoing,
  cost_ongoing_list = cost_ongoing,
  ipd = 2,
  seed = 1
)
#> Analysis number: 1
#> Simulation number: 1
#> Patient-arm data aggregated across events by selecting the last value for input_out items.
#> Time to run simulation 1: 0.25s
#> Simulation number: 2
#> Time to run simulation 2: 0.49s
#> Simulation number: 3
#> Time to run simulation 3: 0.23s
#> Simulation number: 4
#> Time to run simulation 4: 0.23s
#> Simulation number: 5
#> Time to run simulation 5: 0.23s
#> Time to run analysis 1: 1.43s
#> Total time to run: 1.44s
#> Simulation finalized;

results_sobol <- run_sim(  
  npats=N,                               
  n_sim=sims,                                  
  psa_bool = FALSE,                         
  arm_list = c("int", "noint"),             
  common_all_inputs = common_all_inputs_sobol,    
  common_pt_inputs = common_pt_inputs,       
  unique_pt_inputs = unique_pt_inputs,       
  init_event_list = init_event_list,        
  evt_react_list = evt_react_list,          
  util_ongoing_list = util_ongoing,
  cost_ongoing_list = cost_ongoing,
  ipd = 2,
  seed = 1
)
#> Analysis number: 1
#> Simulation number: 1
#> Patient-arm data aggregated across events by selecting the last value for input_out items.
#> Time to run simulation 1: 0.22s
#> Simulation number: 2
#> Time to run simulation 2: 0.23s
#> Simulation number: 3
#> Time to run simulation 3: 0.23s
#> Simulation number: 4
#> Time to run simulation 4: 0.23s
#> Simulation number: 5
#> Time to run simulation 5: 0.23s
#> Time to run analysis 1: 1.15s
#> Total time to run: 1.15s
#> Simulation finalized;
```

## Post-processing of Model Outputs

### Summary of Results

Once the models have been run, we merge the data and generate the
cumulative ICER to see how fast they converge to the final estimated
value.

It can clearly be seen that the random uniform approach makes the model
converge much more slowly than the sobol sequences.

``` r



summary_results_sim(results_unif[[1]]) 
#>                                       int                                 noint
#> costs             59,378 (59,165; 59,695)               52,097 (51,956; 52,440)
#> dcosts                           0 (0; 0)                  7,281 (7,175; 7,357)
#> lys                      9.73 (9.59; 9.8)                      9.73 (9.59; 9.8)
#> dlys                             0 (0; 0)                              0 (0; 0)
#> qalys                   6.25 (6.11; 6.32)                     6.06 (5.93; 6.13)
#> dqalys                           0 (0; 0)                  0.183 (0.178; 0.188)
#> ICER                         NaN (NA; NA) Inf (-4,124,034,500,818,518,016; Inf)
#> ICUR                         NaN (NA; NA)               39,721 (38,780; 41,376)
#> INMB                         NaN (NA; NA)                  1,888 (1,533; 2,107)
#> costs_undisc      74,769 (74,225; 75,202)               65,822 (65,422; 66,290)
#> dcosts_undisc                    0 (0; 0)                  8,947 (8,803; 9,043)
#> lys_undisc                12 (11.8; 12.1)                       12 (11.8; 12.1)
#> dlys_undisc                      0 (0; 0)                              0 (0; 0)
#> qalys_undisc              7.59 (7.4; 7.7)                     7.36 (7.17; 7.46)
#> dqalys_undisc                    0 (0; 0)                  0.229 (0.222; 0.236)
#> ICER_undisc                  NaN (NA; NA)                        Inf (Inf; Inf)
#> ICUR_undisc                  NaN (NA; NA)               39,153 (38,078; 40,782)
#> INMB_undisc                  NaN (NA; NA)                  2,485 (2,044; 2,800)
#> c_default         59,378 (59,165; 59,695)               52,097 (51,956; 52,440)
#> dc_default                       0 (0; 0)                  7,281 (7,175; 7,357)
#> c_default_undisc  74,769 (74,225; 75,202)               65,822 (65,422; 66,290)
#> dc_default_undisc                0 (0; 0)                  8,947 (8,803; 9,043)
#> q_default               6.25 (6.11; 6.32)                     6.06 (5.93; 6.13)
#> dq_default                       0 (0; 0)                  0.183 (0.178; 0.188)
#> q_default_undisc          7.59 (7.4; 7.7)                     7.36 (7.17; 7.46)
#> dq_default_undisc                0 (0; 0)                  0.229 (0.222; 0.236)
summary_results_sim(results_sobol[[1]]) 
#>                                       int                                 noint
#> costs             59,496 (59,403; 59,613)               52,230 (52,146; 52,331)
#> dcosts                           0 (0; 0)                  7,266 (7,236; 7,282)
#> lys                      9.71 (9.7; 9.72)                      9.71 (9.7; 9.72)
#> dlys                             0 (0; 0)                              0 (0; 0)
#> qalys                   6.22 (6.21; 6.24)                     6.04 (6.03; 6.05)
#> dqalys                           0 (0; 0)                  0.184 (0.182; 0.186)
#> ICER                         NaN (NA; NA) Inf (-4,091,221,320,417,144,832; Inf)
#> ICUR                         NaN (NA; NA)               39,581 (38,969; 40,018)
#> INMB                         NaN (NA; NA)                  1,913 (1,816; 2,048)
#> costs_undisc      74,916 (74,766; 75,089)               65,984 (65,878; 66,126)
#> dcosts_undisc                    0 (0; 0)                  8,932 (8,884; 8,963)
#> lys_undisc                    12 (12; 12)                           12 (12; 12)
#> dlys_undisc                      0 (0; 0)                              0 (0; 0)
#> qalys_undisc            7.56 (7.54; 7.57)                     7.33 (7.32; 7.35)
#> dqalys_undisc                    0 (0; 0)                  0.228 (0.226; 0.232)
#> ICER_undisc                  NaN (NA; NA)                        Inf (Inf; Inf)
#> ICUR_undisc                  NaN (NA; NA)               39,106 (38,371; 39,599)
#> INMB_undisc                  NaN (NA; NA)                  2,489 (2,354; 2,692)
#> c_default         59,496 (59,403; 59,613)               52,230 (52,146; 52,331)
#> dc_default                       0 (0; 0)                  7,266 (7,236; 7,282)
#> c_default_undisc  74,916 (74,766; 75,089)               65,984 (65,878; 66,126)
#> dc_default_undisc                0 (0; 0)                  8,932 (8,884; 8,963)
#> q_default               6.22 (6.21; 6.24)                     6.04 (6.03; 6.05)
#> dq_default                       0 (0; 0)                  0.184 (0.182; 0.186)
#> q_default_undisc        7.56 (7.54; 7.57)                     7.33 (7.32; 7.35)
#> dq_default_undisc                0 (0; 0)                  0.228 (0.226; 0.232)


det_ipd_unif <- bind_rows(map(results_unif[[1]], "merged_df")) |> mutate(type = "unif")
det_ipd_sobol <- bind_rows(map(results_sobol[[1]], "merged_df")) |> mutate(type = "sobol")

merged_ipd <- rbind(det_ipd_unif,det_ipd_sobol) |>
  group_by(arm, type, simulation) |>
  mutate(cumul_total_qalys = cumsum(total_qalys)/pat_id,
         cumul_total_costs = cumsum(total_costs)/pat_id) |>
  transmute(type, pat_id, arm, simulation, cumul_total_qalys, cumul_total_costs) |>
  tidyr::pivot_wider(names_from = arm, values_from = c(cumul_total_qalys,cumul_total_costs)) |>
  mutate(inc_costs = cumul_total_costs_int - cumul_total_costs_noint,
         inc_qalys = cumul_total_qalys_int - cumul_total_qalys_noint,
         ICER = inc_costs/ inc_qalys) 
  

ggplot(merged_ipd, aes(x=pat_id,y=ICER, colour = type, fill = as.factor(simulation)))+
  geom_line() +
  theme_bw() +
  ylim(30000,45000)
#> Warning: Removed 14 rows containing missing values or values outside the scale range
#> (`geom_line()`).
```

![](example_ssd_sobol_files/figure-html/post-processing_summary-1.png)

## Model with PSA

### Model Execution

``` r

#Load some data
list_par <- list(parameter_name = list("util.sick","util.sicker","cost.sick","cost.sicker","cost.int","coef_noint","HR_int"),
                              base_value = list(0.8,0.5,3000,7000,1000,log(0.2),0.8),
                              DSA_min = list(0.6,0.3,1000,5000,800,log(0.1),0.5),
                              DSA_max = list(0.9,0.7,5000,9000,2000,log(0.4),0.9),
                              PSA_dist = list("qnorm","qbeta_mse","qgamma_mse","qgamma_mse","qgamma_mse","qnorm","qlnorm"),
                              a=list(0.8,0.5,3000,7000,1000,log(0.2),log(0.8)),
                              b=lapply(list(0.8,0.5,3000,7000,1000,log(0.2),log(0.8)), function(x) abs(x/10)),
                              scenario_1=list(0.6,0.3,1000,5000,800,log(0.1),0.5),
                              scenario_2=list(0.9,0.7,5000,9000,2000,log(0.4),0.9)
                              )

common_all_inputs <-
  add_item(
    random_sobol_psa = (randtoolbox::sobol(1, 7, init = TRUE) + matrix(rep(runif(7), each = 1), nrow = 1, byrow = TRUE)) %% 1
  ) |>
  input_block(base      = list_par[["base_value"]],
              psa       = pick_psa(list_par[["PSA_dist"]], random_sobol_psa, list_par[["a"]], list_par[["b"]]),
              sens      = list_par,
              names_out = list_par[["parameter_name"]],
              dsa_names = c("DSA_min", "DSA_max"))

common_all_inputs_unif <- common_all_inputs |>
  add_item(random_n = runif(N),
           random_n_death = runif(N)) #we draw N random uniform samples

common_all_inputs_sobol <- common_all_inputs |>
  add_item(random_sobol = (randtoolbox::sobol(N,2, init = TRUE) + matrix(rep(runif(2), each = N), nrow = N, byrow = TRUE)) %% 1,
           random_n = random_sobol[,1],
           random_n_death = random_sobol[,2])  #we draw n sobol sequences, we need to do a small trick as scrambling and seeds are temporarely deactivated within the randtoolbox package



results_unif_psa <- run_sim(
  npats=N,
  n_sim=sims,
  psa_bool = TRUE,
  arm_list = c("int", "noint"),
  common_all_inputs = common_all_inputs_unif,
  common_pt_inputs = common_pt_inputs,
  unique_pt_inputs = unique_pt_inputs,
  init_event_list = init_event_list,
  evt_react_list = evt_react_list,
  util_ongoing_list = util_ongoing,
  cost_ongoing_list = cost_ongoing,
  ipd = 2,
  seed = 1
)
#> Analysis number: 1
#> Simulation number: 1
#> Patient-arm data aggregated across events by selecting the last value for input_out items.
#> Time to run simulation 1: 0.23s
#> Simulation number: 2
#> Time to run simulation 2: 0.23s
#> Simulation number: 3
#> Time to run simulation 3: 0.23s
#> Simulation number: 4
#> Time to run simulation 4: 0.23s
#> Simulation number: 5
#> Time to run simulation 5: 0.24s
#> Time to run analysis 1: 1.17s
#> Total time to run: 1.17s
#> Simulation finalized;

results_sobol_psa <- run_sim(
  npats=N,
  n_sim=sims,
  psa_bool = TRUE,
  arm_list = c("int", "noint"),
  common_all_inputs = common_all_inputs_sobol,
  common_pt_inputs = common_pt_inputs,
  unique_pt_inputs = unique_pt_inputs,
  init_event_list = init_event_list,
  evt_react_list = evt_react_list,
  util_ongoing_list = util_ongoing,
  cost_ongoing_list = cost_ongoing,
  ipd = 2,
  seed = 1
)
#> Analysis number: 1
#> Simulation number: 1
#> Patient-arm data aggregated across events by selecting the last value for input_out items.
#> Time to run simulation 1: 0.3s
#> Simulation number: 2
#> Time to run simulation 2: 0.27s
#> Simulation number: 3
#> Time to run simulation 3: 0.26s
#> Simulation number: 4
#> Time to run simulation 4: 0.27s
#> Simulation number: 5
#> Time to run simulation 5: 0.26s
#> Time to run analysis 1: 1.36s
#> Total time to run: 1.36s
#> Simulation finalized;
```

## Post-processing of PSA Outputs

### Summary of Results

Once the models have been run, we merge the data and generate the
cumulative ICER to see how fast they converge to the final estimated
value.

It can clearly be seen that the random uniform approach makes the model
converge much more slowly than the sobol sequences.

``` r



summary_results_sim(results_unif_psa[[1]]) 
#>                                       int                                 noint
#> costs             59,403 (52,652; 67,793)               52,253 (44,876; 61,412)
#> dcosts                           0 (0; 0)                  7,150 (6,382; 7,776)
#> lys                       10 (9.87; 10.1)                       10 (9.87; 10.1)
#> dlys                             0 (0; 0)                              0 (0; 0)
#> qalys                   6.56 (6.37; 6.82)                     6.36 (6.08; 6.59)
#> dqalys                           0 (0; 0)                  0.193 (0.138; 0.292)
#> ICER                         NaN (NA; NA) Inf (-4,377,548,682,216,308,736; Inf)
#> ICUR                         NaN (NA; NA)               39,866 (26,646; 53,166)
#> INMB                         NaN (NA; NA)                   2,509 (-437; 6,816)
#> costs_undisc      72,466 (64,053; 82,892)               63,915 (54,806; 75,248)
#> dcosts_undisc                    0 (0; 0)                  8,551 (7,644; 9,247)
#> lys_undisc                12 (11.8; 12.1)                       12 (11.8; 12.1)
#> dlys_undisc                      0 (0; 0)                              0 (0; 0)
#> qalys_undisc            7.76 (7.49; 8.06)                     7.53 (7.13; 7.79)
#> dqalys_undisc                    0 (0; 0)                  0.233 (0.169; 0.355)
#> ICER_undisc                  NaN (NA; NA)                        Inf (Inf; Inf)
#> ICUR_undisc                  NaN (NA; NA)               39,490 (26,020; 51,949)
#> INMB_undisc                  NaN (NA; NA)                   3,108 (-329; 8,522)
#> c_default         59,403 (52,652; 67,793)               52,253 (44,876; 61,412)
#> dc_default                       0 (0; 0)                  7,150 (6,382; 7,776)
#> c_default_undisc  72,466 (64,053; 82,892)               63,915 (54,806; 75,248)
#> dc_default_undisc                0 (0; 0)                  8,551 (7,644; 9,247)
#> q_default               6.56 (6.37; 6.82)                     6.36 (6.08; 6.59)
#> dq_default                       0 (0; 0)                  0.193 (0.138; 0.292)
#> q_default_undisc        7.76 (7.49; 8.06)                     7.53 (7.13; 7.79)
#> dq_default_undisc                0 (0; 0)                  0.233 (0.169; 0.355)
summary_results_sim(results_sobol_psa[[1]]) 
#>                                       int                                noint
#> costs             59,676 (53,126; 67,857)              52,495 (45,185; 61,394)
#> dcosts                           0 (0; 0)                 7,181 (6,463; 7,941)
#> lys                         10 (10; 10.1)                        10 (10; 10.1)
#> dlys                             0 (0; 0)                             0 (0; 0)
#> qalys                   6.56 (6.32; 6.82)                    6.37 (6.17; 6.58)
#> dqalys                           0 (0; 0)                  0.194 (0.136; 0.29)
#> ICER                         NaN (NA; NA) Inf (4,117,677,619,565,662,208; Inf)
#> ICUR                         NaN (NA; NA)              40,251 (27,395; 53,644)
#> INMB                         NaN (NA; NA)                  2,507 (-497; 6,552)
#> costs_undisc      72,845 (64,854; 82,992)              64,248 (55,377; 75,225)
#> dcosts_undisc                    0 (0; 0)                 8,597 (7,767; 9,476)
#> lys_undisc                  12 (12; 12.1)                        12 (12; 12.1)
#> dlys_undisc                      0 (0; 0)                             0 (0; 0)
#> qalys_undisc            7.76 (7.49; 8.06)                     7.53 (7.3; 7.77)
#> dqalys_undisc                    0 (0; 0)                 0.234 (0.167; 0.353)
#> ICER_undisc                  NaN (NA; NA) Inf (2,352,004,527,034,880,000; Inf)
#> ICUR_undisc                  NaN (NA; NA)              39,961 (26,818; 52,308)
#> INMB_undisc                  NaN (NA; NA)                  3,093 (-385; 8,191)
#> c_default         59,676 (53,126; 67,857)              52,495 (45,185; 61,394)
#> dc_default                       0 (0; 0)                 7,181 (6,463; 7,941)
#> c_default_undisc  72,845 (64,854; 82,992)              64,248 (55,377; 75,225)
#> dc_default_undisc                0 (0; 0)                 8,597 (7,767; 9,476)
#> q_default               6.56 (6.32; 6.82)                    6.37 (6.17; 6.58)
#> dq_default                       0 (0; 0)                  0.194 (0.136; 0.29)
#> q_default_undisc        7.76 (7.49; 8.06)                     7.53 (7.3; 7.77)
#> dq_default_undisc                0 (0; 0)                 0.234 (0.167; 0.353)


psa_ipd_unif <- bind_rows(map(results_unif_psa[[1]], "merged_df")) |> mutate(type = "unif")
psa_ipd_sobol <- bind_rows(map(results_sobol_psa[[1]], "merged_df")) |> mutate(type = "sobol")

merged_ipd_psa <- rbind(psa_ipd_unif,psa_ipd_sobol) |>
  group_by(arm, type, simulation) |>
  mutate(cumul_total_qalys = cumsum(total_qalys)/pat_id,
         cumul_total_costs = cumsum(total_costs)/pat_id) |>
  transmute(type, pat_id, arm, simulation, cumul_total_qalys, cumul_total_costs) |>
  tidyr::pivot_wider(names_from = arm, values_from = c(cumul_total_qalys,cumul_total_costs)) |>
  mutate(inc_costs = cumul_total_costs_int - cumul_total_costs_noint,
         inc_qalys = cumul_total_qalys_int - cumul_total_qalys_noint,
         ICER = inc_costs/ inc_qalys) 
  

ggplot(merged_ipd_psa, aes(x=pat_id,y=ICER, colour = type, fill = as.factor(simulation)))+
  geom_line() +
  theme_bw() + 
  ylim(20000,80000)
#> Warning: Removed 21 rows containing missing values or values outside the scale range
#> (`geom_line()`).
```

![](example_ssd_sobol_files/figure-html/post-processing_summary_psa-1.png)
