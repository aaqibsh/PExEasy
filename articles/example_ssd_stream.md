# Example for a Sick-Sicker-Dead model - Random Number Streams & Luck Adjustment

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
late oncology model to show how the random stream functions can be used
to generate a model using random numbers in quick steps.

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

We generate random stream of numbers using the
[`random_stream()`](https://pexeasy.ipen.page/reference/random_stream.md)
function, which generates a stream of (in this case) 100 random numbers
to be used for specific objects, so as to ensure clarity and to make
sure each object follows its own random stream of numbers.

``` r

#We don't need to use sensitivity_inputs here, so we don't add that object

#Put objects here that do not change on any patient or intervention loop
common_all_inputs <-add_item(
                      util.sick = 0.8,
                      util.sicker = 0.5,
                      cost.sick = 3000,
                      cost.sicker = 7000,
                      cost.int = 1000,
                      coef_noint = log(0.2),
                      HR_int = 0.8,
                      drc = 0.035, #different values than what's assumed by default
                      drq = 0.035) #different values than what's assumed by default


#Put objects here that do not change as we loop through treatments for a patient
common_pt_inputs <- add_item(input = {
  rnd_stream_a <- random_stream(100) #arbitrary amount of random numbers to be used, should be >= max number of calls that use that random number (e.g., if item/event A requires 5 random numbers due to repeated calls, then at least 5 numbers should be generated )
  rnd_stream_b <- random_stream(100)
  common_luck <- runif(1)
  fl.sick  <- 1
  q_default  <- util.sick
  })

#Put objects here that change as we loop through treatments for each patient (e.g. events can affect fl.tx, but events do not affect nat.os.s)
unique_pt_inputs <- add_item(c_default = cost.sick + if(arm=="int"){cost.int}else{0}) 
```

## Events

### Add Initial Events

We pull a value from the random stream using `draw_n()` function from
the random stream object `rnd_stream_a` in a similar way to what we
would do with R6 objects. This will automatically pull a value and
remove it from the pending list of random numbers, so the next time we
call that function it will provide a new number, saving a few lines of
code in which we would need to assign the value (e.g.,
`rnd_used_a <- vector_of_random_values[1]; vector_of_random_values <- vector_of_random_values[-1]`)
reducing the risk of human mistakes + making the code clearer.

``` r

init_event_list <- 
  add_tte(arm=c("noint","int"), evts = c("sick","sicker","death") ,input={ 
    sick <- 0
    sicker <- qexp(rnd_stream_a$draw_n(),exp(coef_noint + ifelse(arm=="int",log(HR_int),0))) #use draw_n to automatically use the random number and update it in rnd_stream_a
    death <-  max(0.0000001,qnorm(rnd_stream_b$draw_n(), mean=12, sd=3))
  })
```

### Add Reaction to Those Events

We use in this case a luck adjustment as we update the death time to
event using the
[`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md)
function. The parameters go from mean 12 to 10, and sd from 3 to 2, so
we update the currently used random number (obtained through `random_n`
and then we redraw the time to event.

``` r

evt_react_list <-
  add_reactevt(name_evt = "sick",
               input = {}) |>
  add_reactevt(name_evt = "sicker",
               input = {
                 q_default <- util.sicker
                 c_default <- cost.sicker + if(arm=="int"){cost.int}else{0}
                 fl.sick <- 0 
                 
                 #We perform a luck adjustment randomly but being slightly more likely in the "noint" arm
                 if((common_luck + ifelse(arm=="noint", 0.1,0) ) >0.7){
                    rnd_stream_b$random_n <- luck_adj(prevsurv = 1 - pnorm(q=curtime,12,3),
                                                      cursurv = 1 - pnorm(q=curtime,8,2),
                                                      luck = rnd_stream_b$random_n,
                                                      condq = FALSE)
                    modify_event(c(
                      death = max(curtime,qnorm(rnd_stream_b$random_n, mean=8, sd=2))
                    ))
                    }
                 
                 
               }) |>
  add_reactevt(name_evt = "death",
               input = {
                 q_default <- 0
                 c_default <- 0
                 curtime <- Inf
               }) 
```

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
#> Time to run simulation 1: 0.75s
#> Time to run analysis 1: 0.75s
#> Total time to run: 0.76s
#> Simulation finalized;
```

## Post-processing of Model Outputs

### Summary of Results

``` r



summary_results_det(results[[1]][[1]]) #print first simulation
#>                        int    noint
#> costs             54920.37 46558.68
#> dcosts                0.00  8361.68
#> lys                   9.11     8.92
#> dlys                  0.00     0.19
#> qalys                 5.90     5.65
#> dqalys                0.00     0.25
#> ICER                    NA 44756.78
#> ICUR                    NA 33763.64
#> INMB                    NA  4020.99
#> costs_undisc      68321.44 57821.84
#> dcosts_undisc         0.00 10499.60
#> lys_undisc           11.11    10.84
#> dlys_undisc           0.00     0.27
#> qalys_undisc          7.09     6.77
#> dqalys_undisc         0.00     0.32
#> ICER_undisc             NA 39093.63
#> ICUR_undisc             NA 32738.23
#> INMB_undisc             NA  5536.08
#> c_default         54920.37 46558.68
#> dc_default            0.00  8361.68
#> c_default_undisc  68321.44 57821.84
#> dc_default_undisc     0.00 10499.60
#> q_default             5.90     5.65
#> dq_default            0.00     0.25
#> q_default_undisc      7.09     6.77
#> dq_default_undisc     0.00     0.32

summary_results_sim(results[[1]])
#>                                       int                   noint
#> costs             54,920 (54,920; 54,920) 46,559 (46,559; 46,559)
#> dcosts                           0 (0; 0)    8,362 (8,362; 8,362)
#> lys                     9.11 (9.11; 9.11)       8.92 (8.92; 8.92)
#> dlys                             0 (0; 0)    0.187 (0.187; 0.187)
#> qalys                      5.9 (5.9; 5.9)       5.65 (5.65; 5.65)
#> dqalys                           0 (0; 0)    0.248 (0.248; 0.248)
#> ICER                         NaN (NA; NA) 44,757 (44,757; 44,757)
#> ICUR                         NaN (NA; NA) 33,764 (33,764; 33,764)
#> INMB                         NaN (NA; NA)    4,021 (4,021; 4,021)
#> costs_undisc      68,321 (68,321; 68,321) 57,822 (57,822; 57,822)
#> dcosts_undisc                    0 (0; 0) 10,500 (10,500; 10,500)
#> lys_undisc              11.1 (11.1; 11.1)       10.8 (10.8; 10.8)
#> dlys_undisc                      0 (0; 0)    0.269 (0.269; 0.269)
#> qalys_undisc            7.09 (7.09; 7.09)       6.77 (6.77; 6.77)
#> dqalys_undisc                    0 (0; 0)    0.321 (0.321; 0.321)
#> ICER_undisc                  NaN (NA; NA) 39,094 (39,094; 39,094)
#> ICUR_undisc                  NaN (NA; NA) 32,738 (32,738; 32,738)
#> INMB_undisc                  NaN (NA; NA)    5,536 (5,536; 5,536)
#> c_default         54,920 (54,920; 54,920) 46,559 (46,559; 46,559)
#> dc_default                       0 (0; 0)    8,362 (8,362; 8,362)
#> c_default_undisc  68,321 (68,321; 68,321) 57,822 (57,822; 57,822)
#> dc_default_undisc                0 (0; 0) 10,500 (10,500; 10,500)
#> q_default                  5.9 (5.9; 5.9)       5.65 (5.65; 5.65)
#> dq_default                       0 (0; 0)    0.248 (0.248; 0.248)
#> q_default_undisc        7.09 (7.09; 7.09)       6.77 (6.77; 6.77)
#> dq_default_undisc                0 (0; 0)    0.321 (0.321; 0.321)

summary_results_sens(results)
#>        arm analysis analysis_name          variable                   value
#>     <char>    <int>        <char>            <fctr>                  <char>
#>  1:    int        1                           costs 54,920 (54,920; 54,920)
#>  2:  noint        1                           costs 46,559 (46,559; 46,559)
#>  3:    int        1                          dcosts                0 (0; 0)
#>  4:  noint        1                          dcosts    8,362 (8,362; 8,362)
#>  5:    int        1                             lys       9.11 (9.11; 9.11)
#>  6:  noint        1                             lys       8.92 (8.92; 8.92)
#>  7:    int        1                            dlys                0 (0; 0)
#>  8:  noint        1                            dlys    0.187 (0.187; 0.187)
#>  9:    int        1                           qalys          5.9 (5.9; 5.9)
#> 10:  noint        1                           qalys       5.65 (5.65; 5.65)
#> 11:    int        1                          dqalys                0 (0; 0)
#> 12:  noint        1                          dqalys    0.248 (0.248; 0.248)
#> 13:    int        1                            ICER            NaN (NA; NA)
#> 14:  noint        1                            ICER 44,757 (44,757; 44,757)
#> 15:    int        1                            ICUR            NaN (NA; NA)
#> 16:  noint        1                            ICUR 33,764 (33,764; 33,764)
#> 17:    int        1                            INMB            NaN (NA; NA)
#> 18:  noint        1                            INMB    4,021 (4,021; 4,021)
#> 19:    int        1                    costs_undisc 68,321 (68,321; 68,321)
#> 20:  noint        1                    costs_undisc 57,822 (57,822; 57,822)
#> 21:    int        1                   dcosts_undisc                0 (0; 0)
#> 22:  noint        1                   dcosts_undisc 10,500 (10,500; 10,500)
#> 23:    int        1                      lys_undisc       11.1 (11.1; 11.1)
#> 24:  noint        1                      lys_undisc       10.8 (10.8; 10.8)
#> 25:    int        1                     dlys_undisc                0 (0; 0)
#> 26:  noint        1                     dlys_undisc    0.269 (0.269; 0.269)
#> 27:    int        1                    qalys_undisc       7.09 (7.09; 7.09)
#> 28:  noint        1                    qalys_undisc       6.77 (6.77; 6.77)
#> 29:    int        1                   dqalys_undisc                0 (0; 0)
#> 30:  noint        1                   dqalys_undisc    0.321 (0.321; 0.321)
#> 31:    int        1                     ICER_undisc            NaN (NA; NA)
#> 32:  noint        1                     ICER_undisc 39,094 (39,094; 39,094)
#> 33:    int        1                     ICUR_undisc            NaN (NA; NA)
#> 34:  noint        1                     ICUR_undisc 32,738 (32,738; 32,738)
#> 35:    int        1                     INMB_undisc            NaN (NA; NA)
#> 36:  noint        1                     INMB_undisc    5,536 (5,536; 5,536)
#> 37:    int        1                       c_default 54,920 (54,920; 54,920)
#> 38:  noint        1                       c_default 46,559 (46,559; 46,559)
#> 39:    int        1                      dc_default                0 (0; 0)
#> 40:  noint        1                      dc_default    8,362 (8,362; 8,362)
#> 41:    int        1                c_default_undisc 68,321 (68,321; 68,321)
#> 42:  noint        1                c_default_undisc 57,822 (57,822; 57,822)
#> 43:    int        1               dc_default_undisc                0 (0; 0)
#> 44:  noint        1               dc_default_undisc 10,500 (10,500; 10,500)
#> 45:    int        1                       q_default          5.9 (5.9; 5.9)
#> 46:  noint        1                       q_default       5.65 (5.65; 5.65)
#> 47:    int        1                      dq_default                0 (0; 0)
#> 48:  noint        1                      dq_default    0.248 (0.248; 0.248)
#> 49:    int        1                q_default_undisc       7.09 (7.09; 7.09)
#> 50:  noint        1                q_default_undisc       6.77 (6.77; 6.77)
#> 51:    int        1               dq_default_undisc                0 (0; 0)
#> 52:  noint        1               dq_default_undisc    0.321 (0.321; 0.321)
#>        arm analysis analysis_name          variable                   value
#>     <char>    <int>        <char>            <fctr>                  <char>

psa_ipd <- bind_rows(map(results[[1]], "merged_df")) 

psa_ipd[1:10,] |>
  kable() |>
  kable_styling(bootstrap_options = c("striped", "hover", "condensed", "responsive"))
```

| evtname | evttime | prevtime | pat_id | arm | total_lys | total_qalys | total_costs | total_costs_undisc | total_qalys_undisc | total_lys_undisc | lys | qalys | costs | lys_undisc | qalys_undisc | costs_undisc | c_default | q_default | c_default_undisc | q_default_undisc | nexttime | simulation | sensitivity |
|:---|---:|---:|---:|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| sick | 0.00 | 0.00 | 1 | int | 10.16 | 5.76 | 72217 | 90559 | 6.95 | 12.50 | 2.260 | 1.808 | 9040 | 2.353 | 1.882 | 9411 | 9040 | 1.808 | 9411 | 1.882 | 2.35 | 1 | 1 |
| sicker | 2.35 | 0.00 | 1 | int | 10.16 | 5.76 | 72217 | 90559 | 6.95 | 12.50 | 7.897 | 3.949 | 63176 | 10.144 | 5.072 | 81148 | 63176 | 3.949 | 81148 | 5.072 | 12.50 | 1 | 1 |
| death | 12.50 | 2.35 | 1 | int | 10.16 | 5.76 | 72217 | 90559 | 6.95 | 12.50 | 0.000 | 0.000 | 0 | 0.000 | 0.000 | 0 | 0 | 0.000 | 0 | 0.000 | 12.50 | 1 | 1 |
| sick | 0.00 | 0.00 | 2 | int | 8.38 | 4.25 | 66231 | 78267 | 5.00 | 9.88 | 0.199 | 0.159 | 797 | 0.200 | 0.160 | 800 | 797 | 0.159 | 800 | 0.160 | 0.20 | 1 | 1 |
| sicker | 0.20 | 0.00 | 2 | int | 8.38 | 4.25 | 66231 | 78267 | 5.00 | 9.88 | 8.179 | 4.090 | 65434 | 9.683 | 4.842 | 77468 | 65434 | 4.090 | 77468 | 4.842 | 9.88 | 1 | 1 |
| death | 9.88 | 0.20 | 2 | int | 8.38 | 4.25 | 66231 | 78267 | 5.00 | 9.88 | 0.000 | 0.000 | 0 | 0.000 | 0.000 | 0 | 0 | 0.000 | 0 | 0.000 | 9.88 | 1 | 1 |
| sick | 0.00 | 0.00 | 3 | int | 6.62 | 5.29 | 26467 | 30032 | 6.01 | 7.51 | 6.617 | 5.293 | 26467 | 7.508 | 6.006 | 30032 | 26467 | 5.293 | 30032 | 6.006 | 7.51 | 1 | 1 |
| death | 7.51 | 0.00 | 3 | int | 6.62 | 5.29 | 26467 | 30032 | 6.01 | 7.51 | 0.000 | 0.000 | 0 | 0.000 | 0.000 | 0 | 0 | 0.000 | 0 | 0.000 | 7.51 | 1 | 1 |
| sick | 0.00 | 0.00 | 4 | int | 10.03 | 7.83 | 42596 | 52924 | 9.55 | 12.29 | 9.403 | 7.522 | 37611 | 11.359 | 9.087 | 45437 | 37611 | 7.522 | 45437 | 9.087 | 11.36 | 1 | 1 |
| sicker | 11.36 | 0.00 | 4 | int | 10.03 | 7.83 | 42596 | 52924 | 9.55 | 12.29 | 0.623 | 0.312 | 4985 | 0.936 | 0.468 | 7487 | 4985 | 0.312 | 7487 | 0.468 | 12.29 | 1 | 1 |

We can check what has been the absolute number of events per strategy.

| arm   | evtname |    n |
|:------|:--------|-----:|
| int   | death   | 1000 |
| int   | sick    | 1000 |
| int   | sicker  |  846 |
| noint | death   | 1000 |
| noint | sick    | 1000 |
| noint | sicker  |  885 |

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

![](example_ssd_stream_files/figure-html/post-processing_plots1-1.png)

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

![](example_ssd_stream_files/figure-html/post-processing_plots-1.png)

## Sensitivity Analysis

### Inputs

We leave `common_pt_inputs` untouched, as those should not change per
sensitivity analysis to ensure results are fully comparable across
simulations and analyses.

``` r

#Load some data
df_par <- list(parameter_name = c("util.sick","util.sicker","cost.sick","cost.sicker","cost.int","coef_noint","HR_int"),
                              base_value = c(0.8,0.5,3000,7000,1000,log(0.2),0.8),
                              DSA_min = c(0.6,0.3,1000,5000,800,log(0.1),0.5),
                              DSA_max = c(0.9,0.7,5000,9000,2000,log(0.4),0.9),
                              PSA_dist = c("rnorm","rbeta_mse","rgamma_mse","rgamma_mse","rgamma_mse","rnorm","rlnorm"),
                              a = list(0.8,0.5,3000,7000,1000,log(0.2),log(0.8)),
                              b = lapply(list(0.8,0.5,3000,7000,1000,log(0.2),log(0.8)), function(x) abs(x/10)),
                              scenario_1=c(0.6,0.3,1000,5000,800,log(0.1),0.5),
                              scenario_2=c(0.9,0.7,5000,9000,2000,log(0.4),0.9)
                              )

common_all_inputs <-
  input_block(base      = df_par[["base_value"]],
              psa       = pick_psa(df_par[["PSA_dist"]], rep(1, length(df_par[["PSA_dist"]])),
                                   df_par[["a"]], df_par[["b"]]),
              sens      = df_par,
              names_out = df_par[["parameter_name"]],
              dsa_names = c("DSA_min", "DSA_max"))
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
  sensitivity_bool = TRUE,
  input_out = c(df_par[["parameter_name"]])
)
#> n_sensitivity auto-detected as 7 from input_block metadata
#> sensitivity_names auto-set to c("DSA_min", "DSA_max") from input_block metadata
#> Analysis number: 1
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 1: 0.09s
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
#> Time to run simulation 1: 0.1s
#> Time to run analysis 4: 0.1s
#> Analysis number: 5
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 5: 0.09s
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
#> Time to run simulation 1: 0.1s
#> Time to run analysis 9: 0.1s
#> Analysis number: 10
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 10: 0.09s
#> Analysis number: 11
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Time to run analysis 11: 0.1s
#> Analysis number: 12
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 12: 0.09s
#> Analysis number: 13
#> Simulation number: 1
#> Time to run simulation 1: 0.11s
#> Time to run analysis 13: 0.11s
#> Analysis number: 14
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Time to run analysis 14: 0.09s
#> Total time to run: 1.35s
#> Simulation finalized;
```

### Check results

We briefly check below that indeed the engine has been changing the
corresponding parameter value.

``` r


data_sensitivity <- bind_rows(map_depth(results,2, "merged_df"))

#Check mean value across iterations as PSA is off
data_sensitivity |> group_by(sensitivity) |> summarise_at(c("util.sick","util.sicker","cost.sick","cost.sicker","cost.int","coef_noint","HR_int"),mean)
#> # A tibble: 14 × 8
#>    sensitivity util.sick util.sicker cost.sick cost.sicker cost.int coef_noint
#>          <int>     <dbl>       <dbl>     <dbl>       <dbl>    <dbl>      <dbl>
#>  1           1       0.6         0.5      3000        7000     1000     -1.61 
#>  2           2       0.8         0.3      3000        7000     1000     -1.61 
#>  3           3       0.8         0.5      1000        7000     1000     -1.61 
#>  4           4       0.8         0.5      3000        5000     1000     -1.61 
#>  5           5       0.8         0.5      3000        7000      800     -1.61 
#>  6           6       0.8         0.5      3000        7000     1000     -2.30 
#>  7           7       0.8         0.5      3000        7000     1000     -1.61 
#>  8           8       0.9         0.5      3000        7000     1000     -1.61 
#>  9           9       0.8         0.7      3000        7000     1000     -1.61 
#> 10          10       0.8         0.5      5000        7000     1000     -1.61 
#> 11          11       0.8         0.5      3000        9000     1000     -1.61 
#> 12          12       0.8         0.5      3000        7000     2000     -1.61 
#> 13          13       0.8         0.5      3000        7000     1000     -0.916
#> 14          14       0.8         0.5      3000        7000     1000     -1.61 
#> # ℹ 1 more variable: HR_int <dbl>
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
  input_out = c(df_par[["parameter_name"]])
)
#> n_sensitivity auto-detected as 7 from input_block metadata
#> sensitivity_names auto-set to c("DSA_min", "DSA_max") from input_block metadata
#> Analysis number: 1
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
#> Time to run analysis 1: 0.58s
#> Analysis number: 2
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.1s
#> Simulation number: 3
#> Time to run simulation 3: 0.1s
#> Simulation number: 4
#> Time to run simulation 4: 0.1s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.1s
#> Time to run analysis 2: 0.59s
#> Analysis number: 3
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Simulation number: 2
#> Time to run simulation 2: 0.16s
#> Simulation number: 3
#> Time to run simulation 3: 0.1s
#> Simulation number: 4
#> Time to run simulation 4: 0.11s
#> Simulation number: 5
#> Time to run simulation 5: 0.1s
#> Simulation number: 6
#> Time to run simulation 6: 0.34s
#> Time to run analysis 3: 0.9s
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
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 4: 0.54s
#> Analysis number: 5
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.11s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 5: 0.55s
#> Analysis number: 6
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.09s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 6: 0.54s
#> Analysis number: 7
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.1s
#> Simulation number: 4
#> Time to run simulation 4: 0.09s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 7: 0.54s
#> Analysis number: 8
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.1s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 8: 0.54s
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
#> Time to run analysis 9: 0.56s
#> Analysis number: 10
#> Simulation number: 1
#> Time to run simulation 1: 0.09s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.1s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 10: 0.54s
#> Analysis number: 11
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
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
#> Time to run analysis 11: 0.56s
#> Analysis number: 12
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.09s
#> Simulation number: 4
#> Time to run simulation 4: 0.14s
#> Simulation number: 5
#> Time to run simulation 5: 0.09s
#> Simulation number: 6
#> Time to run simulation 6: 0.1s
#> Time to run analysis 12: 0.61s
#> Analysis number: 13
#> Simulation number: 1
#> Time to run simulation 1: 0.1s
#> Simulation number: 2
#> Time to run simulation 2: 0.09s
#> Simulation number: 3
#> Time to run simulation 3: 0.11s
#> Simulation number: 4
#> Time to run simulation 4: 0.1s
#> Simulation number: 5
#> Time to run simulation 5: 0.11s
#> Simulation number: 6
#> Time to run simulation 6: 0.09s
#> Time to run analysis 13: 0.61s
#> Analysis number: 14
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
#> Time to run analysis 14: 0.58s
#> Total time to run: 8.26s
#> Simulation finalized;
```

### Check results

We briefly check below that indeed the engine has been changing the
corresponding parameter value.

``` r


data_sensitivity <- bind_rows(map_depth(results,2, "merged_df"))

#Check mean value across iterations as PSA is off
data_sensitivity |> group_by(sensitivity) |> summarise_at(c("util.sick","util.sicker","cost.sick","cost.sicker","cost.int","coef_noint","HR_int"),mean)
#> # A tibble: 14 × 8
#>    sensitivity util.sick util.sicker cost.sick cost.sicker cost.int coef_noint
#>          <int>     <dbl>       <dbl>     <dbl>       <dbl>    <dbl>      <dbl>
#>  1           1     0.6         0.507     2934.       7022.     994.     -1.65 
#>  2           2     0.846       0.3       2934.       7022.     994.     -1.65 
#>  3           3     0.846       0.507     1000        7022.     994.     -1.65 
#>  4           4     0.846       0.507     2934.       5000      994.     -1.65 
#>  5           5     0.846       0.507     2934.       7022.     800      -1.65 
#>  6           6     0.846       0.506     2938.       7015.     991.     -2.30 
#>  7           7     0.846       0.506     2934.       7022.     994.     -1.65 
#>  8           8     0.9         0.507     2934.       7022.     994.     -1.65 
#>  9           9     0.846       0.7       2934.       7022.     994.     -1.65 
#> 10          10     0.846       0.507     5000        7022.     994.     -1.65 
#> 11          11     0.846       0.507     2934.       9000      994.     -1.65 
#> 12          12     0.846       0.507     2934.       7022.    2000      -1.65 
#> 13          13     0.846       0.506     2937.       7019.     992.     -0.916
#> 14          14     0.846       0.506     2934.       7022.     994.     -1.65 
#> # ℹ 1 more variable: HR_int <dbl>
```
