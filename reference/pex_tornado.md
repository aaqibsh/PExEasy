# Tornado diagram data from a DSA

Summarizes a
[`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)
result for one intervention against a comparator, sorted by how much
each parameter moves the outcome.

## Usage

``` r
pex_tornado(
  dsa,
  intervention,
  comparator = NULL,
  outcome = c("inmb", "icer", "inc_cost", "inc_qaly", "inc_outcome", "cost_per_outcome"),
  wtp = NULL,
  natural = NULL
)
```

## Arguments

- dsa:

  A `pex_dsa` object.

- intervention:

  Strategy of interest.

- comparator:

  Comparator strategy; defaults to the model setting.

- outcome:

  `"inmb"` (incremental net monetary benefit, the default), `"icer"`,
  `"inc_cost"` or `"inc_qaly"`; with `natural`, `"inc_outcome"`, the
  difference in that outcome, or `"cost_per_outcome"`, the incremental
  cost per outcome avoided (when fewer are better) or gained (L34).
  ICERs and costs per outcome are `NA` when the difference in the effect
  is 0, and can mislead when it changes sign.

- wtp:

  Threshold for the INMB; defaults to the model setting.

- natural:

  The name of an outcome counted in its own units, for the outcomes
  `"inc_outcome"` and `"cost_per_outcome"`.

## Value

A data frame with `parameter`, `description`, `low_value`, `high_value`,
`low_result`, `high_result`, `base_result` and `range`, sorted by
decreasing `range`.

## Examples

``` r
dsa <- pex_run_dsa(pex_example("sick_sicker"))
pex_tornado(dsa, intervention = "B", outcome = "inmb", wtp = 100000)
#>       parameter                                      description    low_value
#> 1        c_trtB                       Annual cost of treatment B 1.040152e+04
#> 2  hr_S1S2_trtB Hazard ratio of becoming Sicker with treatment B 5.769354e-01
#> 3          u_S2                              Utility when Sicker 4.412461e-01
#> 4         r_S1H                       Rate of recovery when Sick 3.816376e-01
#> 5         r_HS1               Rate of becoming Sick when Healthy 1.011822e-01
#> 6          c_S2                          Annual cost when Sicker 1.310392e+04
#> 7        r_S1S2                Rate of becoming Sicker when Sick 8.367601e-02
#> 8          u_S1                                Utility when Sick 7.098158e-01
#> 9         hr_S2 Hazard ratio of death when Sicker versus Healthy 9.615591e+00
#> 10          c_H                         Annual cost when Healthy 1.627280e+03
#> 11         r_HD            Rate of death when Healthy (per year) 1.961182e-03
#> 12         c_S1                            Annual cost when Sick 3.433603e+03
#> 13        hr_S1   Hazard ratio of death when Sick versus Healthy 2.941774e+00
#> 14       c_trtA                       Annual cost of treatment A 9.413868e+03
#> 15       u_trtA             Utility when Sick and treated with A 9.041850e-01
#>      high_value low_result high_result base_result      range
#> 1  1.588385e+04   66540.82    10910.40    40173.44 55630.4199
#> 2  6.239866e-01   53382.97    26768.61    40173.44 26614.3587
#> 3  5.587539e-01   51776.87    28570.00    40173.44 23206.8720
#> 4  6.341050e-01   29114.67    47478.63    40173.44 18363.9669
#> 5  2.082759e-01   45091.08    30011.05    40173.44 15080.0285
#> 6  1.702232e+04   36428.83    44167.37    40173.44  7738.5403
#> 7  1.287078e-01   34643.57    41367.52    40173.44  6723.9455
#> 8  7.881594e-01   36809.19    43368.17    40173.44  6558.9865
#> 9  1.039978e+01   38447.50    41928.34    40173.44  3480.8450
#> 10 2.410579e+03   40864.75    39411.90    40173.44  1452.8436
#> 11 2.039586e-03   39597.33    40750.52    40173.44  1153.1810
#> 12 4.609002e+03   40647.63    39663.58    40173.44   984.0526
#> 13 3.059379e+00   40337.99    40005.92    40173.44   332.0676
#> 14 1.489523e+04   40173.44    40173.44    40173.44     0.0000
#> 15 9.814932e-01   40173.44    40173.44    40173.44     0.0000
```
