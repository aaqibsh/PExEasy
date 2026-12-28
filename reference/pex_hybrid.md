# Run a cohort model, then a simulation of those still alive

A hybrid of a cohort and a patient-level simulation (item 247): the
Markov or partitioned survival model `cohort` runs until `at` years, and
each strategy's survivors then go on in the simulation `simulation`,
each simulated patient starting in a state drawn from the cohort's
shares in the living states at `at`. The simulation reads its patient's
starting state from the item `start_item`, which this function sets for
each strategy to a draw of the codes in `states` with the cohort's
shares, so the simulation must use that item to start its patients where
they are (in its reactions at the start, say).

## Usage

``` r
pex_hybrid(cohort, simulation, at, start_item, states)
```

## Arguments

- cohort:

  A `pex_model` of type `"markov"` or `"psm"`.

- simulation:

  A `pex_model` of type `"des"` with the same strategies.

- at:

  The years of the cohort before the simulation, a whole number of the
  cohort's cycles.

- start_item:

  The name of the simulation's item that holds the patient's starting
  state, as a number.

- states:

  The codes of the cohort's living states in the simulation: a named
  numeric vector, such as `c(Sick = 1, Sicker = 2)`. A living state with
  patients at `at` must have a code.

## Value

A `pex_hybrid` object: `summary` (each strategy's `cost`, `qaly`, `ly`
and their undiscounted values, with the cohort's and the simulation's
parts and `alive`, the share alive at `at`), `shares` (each strategy's
shares among the living states at `at`), `at`, and the runs: `cohort`
and `simulation`.

## Details

Each strategy's results add the cohort's until `at` and the simulation's
mean per patient times the share alive at `at`, discounted by (1 +
r)^-at for the years before the simulation starts (the simulation
discounts from its own start, continuously, so the shift is exact).
Undiscounted results add without the factor. Both models must have the
same strategies and discount rates, and `at` must end a cycle of the
cohort. The simulation runs once: each patient's starting state is drawn
from one uniform number (the new item `u_handover`), the same in every
strategy, so the strategies' patients differ only by their shares.

## Examples

``` r
# \donttest{
s <- pex_example("sick_sicker")
d <- pex_hybrid_example_sim()
h <- pex_hybrid(s, d, at = 10, start_item = "start",
                states = c(Healthy = 0, Sick = 1, Sicker = 2))
h
#> A cohort model for 10 years, then a simulation of those alive:
#>  Strategy Alive at the handover    Cost  QALYs Life years
#>       SoC                   96% 131,348 15.535     19.935
#>         A                   96% 157,467 15.851     19.935
#>         B                   97% 149,153 16.607     20.898
#>        AB                   97% 174,142 16.947     20.898
#> 
#> Against SoC:
#>  Strategy Extra cost Extra QALYs   ICER
#>         A     26,119       0.317 82,463
#>         B     17,805       1.072 16,608
#>        AB     42,794       1.412 30,306
# }
```
