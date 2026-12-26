# Build a model of treatment sequences

Builds a Markov model in which each strategy is a sequence of
treatments, given one after another: people start on the first treatment
of the sequence (*Line 1*) and move to the next line when they stop it,
until no treatment is left (*No further treatment*); they can die on any
line or after the last. The transitions are yearly rates, so that
stopping and dying compete within each cycle: a treatment is stopped at
the rate `log(2) / time_on_treatment`, as if the time on it were
exponential with that median, and people die at the rate
`-log(1 - death)`. Each line has its treatment's yearly cost and
utility. A treatment's one-off cost at its start counts at the start for
the first line and, for each later line, as people stop the line before:
the rate of stopping it times the cost, a yearly cost of the line
before, which counts every start, also of those who go through a line
within one cycle.

## Usage

``` r
pex_sequence_model(
  treatments,
  sequences,
  death = 0.02,
  death_after = death,
  cost_after = 0,
  utility_after = NULL,
  name = "Treatment sequences",
  settings = pex_settings(cycle_length = 0.25, n_cycles = 80L, cycle_unit = "months")
)

pex_all_sequences(treatments, lines = length(treatments))
```

## Arguments

- treatments:

  A data frame with one row per treatment: `treatment` (its name),
  `time_on_treatment` (the median years on it, above 0), `cost` (its
  yearly cost, from 0 up), `utility` (the utility of the people on it,
  at most 1) and, optionally, `start_cost` (a one-off cost when it
  starts, such as a loading dose; 0 if missing).

- sequences:

  The sequences to compare, the first one the comparator: a list of
  character vectors of treatment names, in the order they are given
  (named by the strategies' names, or "A \> B \> C" if unnamed), or
  texts such as `"A > B > C"`.

- death, death_after:

  The yearly probabilities of death on treatment and after the last
  line.

- cost_after, utility_after:

  The yearly cost of care and the utility after the last line; the
  utility by default the lowest on treatment.

- name:

  The model's name.

- settings:

  The model's settings from
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md):
  cycles of 3 months for 20 years by default. Transitions are always
  yearly rates, and the comparator, if not set, is the first sequence.

- lines:

  The number of lines in each sequence.

## Value

A `pex_model`.

## Details

Each number is a parameter that the model's formulas name, with a
beta-PERT distribution and a DSA range of 20% either way (within the
limits of probabilities and utilities), to be replaced with the
evidence's: the median years on each treatment (`tot_`), its yearly cost
(`c_`), utility (`u_`) and cost at the start (`sc_`), and the yearly
probabilities of death on treatment and after the last line, the yearly
cost of care and the utility after the last line. The model can then be
changed as any other, for instance to make the time on a treatment
depend on its line, or to hold the risk of death at least at the general
population's
([`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)'s
`mortality_table` and `start_age`).

`pex_all_sequences()` gives every order of `lines` different treatments,
to compare all the sequences that can be made of them.

## See also

[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md),
[`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)

## Examples

``` r
tx <- data.frame(treatment = c("A", "B", "C"),
                 time_on_treatment = c(2, 1.5, 1),
                 cost = c(12000, 8000, 5000), utility = c(0.75, 0.72, 0.7))
m <- pex_sequence_model(tx, c("A > B > C", "B > A > C"), death = 0.02,
                        death_after = 0.1, cost_after = 3000,
                        utility_after = 0.6)
pex_run(m)
#> PExEasy base case: Treatment sequences 
#> 
#>  Strategy  Cost   QALYs Life years
#>  A > B > C 61,647 6.413 9.555     
#>  B > A > C 60,564 6.405 9.555     
#> 
#> 2 warning(s); see $checks.
#> 
#> Use summary() for incremental results.
pex_all_sequences(c("A", "B", "C"), lines = 2)
#> $`A > B`
#> [1] "A" "B"
#> 
#> $`A > C`
#> [1] "A" "C"
#> 
#> $`B > A`
#> [1] "B" "A"
#> 
#> $`B > C`
#> [1] "B" "C"
#> 
#> $`C > A`
#> [1] "C" "A"
#> 
#> $`C > B`
#> [1] "C" "B"
#> 
```
