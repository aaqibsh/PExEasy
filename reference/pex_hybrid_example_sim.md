# A small simulation to follow a cohort model

The simulation of
[`pex_hybrid()`](https://pexeasy.ipen.page/reference/pex_hybrid.md)'s
example: the Sick-Sicker model's patients after their years in the
cohort model, starting healthy, sick or sicker (item `start`: 0, 1 or
2), with yearly rates of moving on and of death, costs and utilities by
state. Its strategies are those of `pex_example("sick_sicker")`.

## Usage

``` r
pex_hybrid_example_sim()
```

## Value

A `pex_model` of type `"des"`.
