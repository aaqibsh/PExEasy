# Follow one simulated patient step by step

The events of one patient of a patient-level simulation's base case, in
time order: each event's time, the time of the patient's next event,
each outcome's discounted value from the event to the next (an outcome
counted at events included), and the patient's discounted costs, QALYs
and life years so far. A model whose outcomes accumulate backward counts
each row's values from the previous event to the event, and gives the
previous event's time (`from`) in place of the next one's. It shows how
the simulation treats a patient, to check the model or to explain it.
The base case keeps the first 50 patients of each strategy.

## Usage

``` r
pex_patient_history(results, strategy = NULL, patient = 1L)
```

## Arguments

- results:

  The results of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) for a
  patient-level simulation.

- strategy:

  A strategy's name; by default the first.

- patient:

  The patient's number, from 1 to 50.

## Value

A data frame with `event`, `time`, `until` (the time of the next event;
`from`, the previous event's, when outcomes accumulate backward),
`life_years` (discounted, over the row's time), one column per outcome,
and `cost_so_far`, `qaly_so_far` and `ly_so_far` (costs as the model's
perspective counts them); the attribute `backward` says which way.

## Examples

``` r
# \donttest{
r <- pex_run(pex_example("ssd_sim"))
pex_patient_history(r, patient = 3)
#>    event     time    until life_years q_default c_default cost_so_far
#> 1   sick 0.000000 4.315260  4.0102361 3.2081889 16040.944    16040.94
#> 2 sicker 4.315260 4.741184  0.3644872 0.1822436  2915.898    18956.84
#> 3  death 4.741184 4.741184  0.0000000 0.0000000     0.000    18956.84
#>   qaly_so_far ly_so_far
#> 1    3.208189  4.010236
#> 2    3.390432  4.374723
#> 3    3.390432  4.374723
# }
```
