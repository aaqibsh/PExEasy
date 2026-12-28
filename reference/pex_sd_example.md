# Example system dynamics models

`"waiting_list"`: people join a waiting list for surgery, are treated at
a rate the theatre capacity limits, and some leave the list; a strategy
adds capacity. People waiting have a lower quality of life; treatment
costs money. `"chronic"`: a chronic disease by sex, with people moving
from undiagnosed to diagnosed to treated, a screening programme raising
the diagnosis rate after a delay, and treatment rising with a smoothed
demand.

## Usage

``` r
pex_sd_example(name = c("waiting_list", "chronic"))
```

## Arguments

- name:

  The example's name.

## Value

A model from
[`pex_sd_model()`](https://pexeasy.ipen.page/reference/pex_sd_model.md).

## Examples

``` r
pex_sd_example("chronic")
#> $name
#> [1] "Chronic disease by sex"
#> 
#> $stocks
#>          name     initial dims description
#> 1 undiagnosed pop * prev0  sex            
#> 2   diagnosed           0  sex            
#> 3     treated           0  sex            
#> 
#> $flows
#>              name        from          to
#> 1           onset             undiagnosed
#> 2       diagnosis undiagnosed   diagnosed
#> 3 start_treatment   diagnosed     treated
#> 4        deaths_u undiagnosed            
#> 5        deaths_t     treated            
#>                                                rate dims
#> 1                                   incidence * pop  sex
#> 2 undiagnosed * (dx_rate + delay1(screen_boost, 2))  sex
#> 3                     diagnosed * smooth(uptake, 1)  sex
#> 4                                undiagnosed * mort  sex
#> 5                              treated * mort * 0.6  sex
#> 
#> $variables
#>           name         formula dims
#> 1 screen_boost step(screen, 1)     
#> 
#> $parameters
#>         name   value           at  dist    se description
#> 1        pop 5.0e+05 sex = female          NA            
#> 2        pop 4.8e+05   sex = male          NA            
#> 3      prev0 4.0e-02               beta 5e-03            
#> 4  incidence 4.0e-03 sex = female gamma 4e-04            
#> 5  incidence 5.0e-03   sex = male gamma 5e-04            
#> 6    dx_rate 1.5e-01               beta 2e-02            
#> 7     screen 0.0e+00                       NA            
#> 8     uptake 5.0e-01               beta 5e-02            
#> 9       mort 3.0e-02               beta 3e-03            
#> 10   c_treat 9.0e+02              gamma 9e+01            
#> 11       u_u 7.0e-01               beta 5e-02            
#> 12       u_t 8.5e-01               beta 3e-02            
#> 
#> $tables
#> [1] name x    y   
#> <0 rows> (or 0-length row.names)
#> 
#> $dimensions
#>   name       levels
#> 1  sex female, male
#> 
#> $outcomes
#>    name   kind
#> 1  cost   cost
#> 2 qalys effect
#>                                                                       rate
#> 1              c_treat * total(treated) + 40 * screen * total(undiagnosed)
#> 2 u_u * total(undiagnosed) + u_u * total(diagnosed) + u_t * total(treated)
#> 
#> $strategies
#>       strategy parameter value
#> 1 No screening    screen   0.0
#> 2    Screening    screen   0.3
#> 
#> $levels
#> $levels$sex
#> [1] "female" "male"  
#> 
#> 
#> $dims
#> $dims$undiagnosed
#> [1] "sex"
#> 
#> $dims$diagnosed
#> [1] "sex"
#> 
#> $dims$treated
#> [1] "sex"
#> 
#> $dims$onset
#> [1] "sex"
#> 
#> $dims$diagnosis
#> [1] "sex"
#> 
#> $dims$start_treatment
#> [1] "sex"
#> 
#> $dims$deaths_u
#> [1] "sex"
#> 
#> $dims$deaths_t
#> [1] "sex"
#> 
#> $dims$screen_boost
#> character(0)
#> 
#> $dims$cost
#> character(0)
#> 
#> $dims$qalys
#> character(0)
#> 
#> $dims$pop
#> [1] "sex"
#> 
#> $dims$prev0
#> character(0)
#> 
#> $dims$incidence
#> [1] "sex"
#> 
#> $dims$dx_rate
#> character(0)
#> 
#> $dims$screen
#> character(0)
#> 
#> $dims$uptake
#> character(0)
#> 
#> $dims$mort
#> character(0)
#> 
#> $dims$c_treat
#> character(0)
#> 
#> $dims$u_u
#> character(0)
#> 
#> $dims$u_t
#> character(0)
#> 
#> 
#> $par_values
#> $par_values$pop
#> [1] 500000 480000
#> 
#> $par_values$prev0
#> [1] 0.04
#> 
#> $par_values$incidence
#> [1] 0.004 0.005
#> 
#> $par_values$dx_rate
#> [1] 0.15
#> 
#> $par_values$screen
#> [1] 0
#> 
#> $par_values$uptake
#> [1] 0.5
#> 
#> $par_values$mort
#> [1] 0.03
#> 
#> $par_values$c_treat
#> [1] 900
#> 
#> $par_values$u_u
#> [1] 0.7
#> 
#> $par_values$u_t
#> [1] 0.85
#> 
#> 
#> $tables_obj
#> list()
#> 
#> $horizon
#> [1] 15
#> 
#> $dt
#> [1] 0.125
#> 
#> $method
#> [1] "rk4"
#> 
#> $discount
#> [1] 0.035
#> 
#> $compiled
#> $compiled$init
#> $compiled$init$undiagnosed
#> pop * prev0
#> 
#> $compiled$init$diagnosed
#> [1] 0
#> 
#> $compiled$init$treated
#> [1] 0
#> 
#> 
#> $compiled$rate
#> $compiled$rate$onset
#> incidence * pop
#> 
#> $compiled$rate$diagnosis
#> undiagnosed * (dx_rate + .sd1_1/((2)/1L))
#> 
#> $compiled$rate$start_treatment
#> diagnosed * .sd2_1
#> 
#> $compiled$rate$deaths_u
#> undiagnosed * mort
#> 
#> $compiled$rate$deaths_t
#> treated * mort * 0.6
#> 
#> 
#> $compiled$form
#> $compiled$form$screen_boost
#> ifelse(time >= 1, screen, 0)
#> 
#> 
#> $compiled$out
#> $compiled$out$cost
#> c_treat * .total.treated + 40 * screen * .total.undiagnosed
#> 
#> $compiled$out$qalys
#> u_u * .total.undiagnosed + u_u * .total.diagnosed + u_t * .total.treated
#> 
#> 
#> $compiled$out_dims
#> $compiled$out_dims$cost
#> character(0)
#> 
#> $compiled$out_dims$qalys
#> character(0)
#> 
#> 
#> $compiled$hidden
#> $compiled$hidden[[1]]
#> $compiled$hidden[[1]]$kind
#> [1] "delay"
#> 
#> $compiled$hidden[[1]]$ids
#> [1] ".sd1_1"
#> 
#> $compiled$hidden[[1]]$input
#> screen_boost
#> 
#> $compiled$hidden[[1]]$time
#> [1] 2
#> 
#> $compiled$hidden[[1]]$dims
#> [1] "sex"
#> 
#> $compiled$hidden[[1]]$where
#> [1] "Flow 'diagnosis'"
#> 
#> 
#> $compiled$hidden[[2]]
#> $compiled$hidden[[2]]$kind
#> [1] "smooth"
#> 
#> $compiled$hidden[[2]]$ids
#> [1] ".sd2_1"
#> 
#> $compiled$hidden[[2]]$input
#> uptake
#> 
#> $compiled$hidden[[2]]$time
#> [1] 1
#> 
#> $compiled$hidden[[2]]$dims
#> [1] "sex"
#> 
#> $compiled$hidden[[2]]$where
#> [1] "Flow 'start_treatment'"
#> 
#> 
#> 
#> $compiled$totals
#> [1] "treated"     "undiagnosed" "diagnosed"  
#> 
#> $compiled$order
#> [1] "screen_boost"    "onset"           "diagnosis"       "start_treatment"
#> [5] "deaths_u"        "deaths_t"       
#> 
#> $compiled$breaks
#> $compiled$breaks[[1]]
#> [1] 1
#> 
#> 
#> 
#> attr(,"class")
#> [1] "pex_sd_model"
```
